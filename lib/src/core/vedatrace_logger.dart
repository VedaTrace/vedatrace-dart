import 'dart:async';

import '../batching/flush_scheduler.dart';
import '../batching/log_buffer.dart';
import '../log_entry.dart';
import '../log_level.dart';
import '../safe_run.dart';
import '../transports/console_transport.dart';
import '../transports/http_transport.dart';
import '../transports/vedatrace_transport.dart';
import '../vedatrace_config.dart';

/// Core logger API used by package consumers.
class VedatraceLogger {
  VedatraceLogger._({
    required _LoggerEngine engine,
    required Map<String, Object?> contextDefaults,
    required bool ownsEngine,
  }) : _engine = engine,
       _contextDefaults = Map<String, Object?>.unmodifiable(contextDefaults),
       _ownsEngine = ownsEngine;

  factory VedatraceLogger(VedatraceConfig config) {
    final engine = _LoggerEngine(
      config: config,
      transports: _resolveTransports(config),
    );

    return VedatraceLogger._(
      engine: engine,
      contextDefaults: const <String, Object?>{},
      ownsEngine: true,
    );
  }

  final _LoggerEngine _engine;
  final Map<String, Object?> _contextDefaults;
  final bool _ownsEngine;

  bool _disposed = false;

  /// Returns a child logger that shares the same runtime engine.
  ///
  /// Child loggers only add contextual metadata defaults. They do not create
  /// separate timers/transports/buffers.
  VedatraceLogger child(Map<String, Object?> defaults) {
    final mergedDefaults = <String, Object?>{..._contextDefaults, ...defaults};

    return VedatraceLogger._(
      engine: _engine,
      contextDefaults: mergedDefaults,
      ownsEngine: false,
    );
  }

  void debug(
    String message, {
    Map<String, Object?>? metadata,
    String? service,
  }) {
    safeRun<void>(
      () => _log(LogLevel.debug, message, metadata: metadata, service: service),
      onError: _engine.onError,
    );
  }

  void info(String message, {Map<String, Object?>? metadata, String? service}) {
    safeRun<void>(
      () => _log(LogLevel.info, message, metadata: metadata, service: service),
      onError: _engine.onError,
    );
  }

  void warn(String message, {Map<String, Object?>? metadata, String? service}) {
    safeRun<void>(
      () => _log(LogLevel.warn, message, metadata: metadata, service: service),
      onError: _engine.onError,
    );
  }

  void error(
    Object errorOrMessage, {
    Map<String, Object?>? metadata,
    String? service,
    StackTrace? stackTrace,
  }) {
    safeRun<void>(
      () => _log(
        LogLevel.error,
        _toSafeMessage(errorOrMessage),
        metadata: _mergeStackTrace(metadata, stackTrace),
        service: service,
      ),
      onError: _engine.onError,
    );
  }

  void fatal(
    Object errorOrMessage, {
    Map<String, Object?>? metadata,
    String? service,
    StackTrace? stackTrace,
  }) {
    safeRun<void>(
      () => _log(
        LogLevel.fatal,
        _toSafeMessage(errorOrMessage),
        metadata: _mergeStackTrace(metadata, stackTrace),
        service: service,
      ),
      onError: _engine.onError,
    );
  }

  Future<void> flush() async {
    if (_disposed) {
      return;
    }

    await _engine.flush();
  }

  void dispose() {
    safeRun<void>(() {
      if (_disposed) {
        return;
      }

      _disposed = true;

      // Child loggers are lightweight views. Only the owner should dispose the
      // shared engine resources.
      if (_ownsEngine) {
        _engine.dispose();
      }
    }, onError: _engine.onError);
  }

  void _log(
    LogLevel level,
    String message, {
    Map<String, Object?>? metadata,
    String? service,
  }) {
    if (_disposed) {
      return;
    }

    _engine.log(
      level: level,
      message: message,
      service: service,
      metadata: _mergeMetadata(metadata),
    );
  }

  Map<String, Object?>? _mergeMetadata(Map<String, Object?>? perCallMetadata) {
    if (_contextDefaults.isEmpty &&
        (perCallMetadata == null || perCallMetadata.isEmpty)) {
      return perCallMetadata;
    }

    return <String, Object?>{
      ..._contextDefaults,
      if (perCallMetadata != null) ...perCallMetadata,
    };
  }

  Map<String, Object?>? _mergeStackTrace(
    Map<String, Object?>? metadata,
    StackTrace? stackTrace,
  ) {
    if (stackTrace == null) {
      return metadata;
    }

    final merged = <String, Object?>{
      if (metadata != null) ...metadata,
      'stackTrace': stackTrace.toString(),
    };
    return merged;
  }

  String _toSafeMessage(Object errorOrMessage) {
    if (errorOrMessage is String) {
      return errorOrMessage;
    }

    try {
      return errorOrMessage.toString();
    } catch (_) {
      return '<unprintable error>';
    }
  }

  static List<VedaTraceTransport> _resolveTransports(VedatraceConfig config) {
    final custom = config.transports;
    if (custom != null) {
      return List<VedaTraceTransport>.unmodifiable(custom);
    }

    final resolved = <VedaTraceTransport>[];

    if (config.consoleEnabled) {
      resolved.add(
        VedaTraceConsoleTransport(enabled: true, onError: config.onError),
      );
    }

    final apiKey = config.apiKey?.trim();
    if (apiKey != null && apiKey.isNotEmpty) {
      resolved.add(
        VedaTraceHttpTransport(
          endpoint: config.endpoint,
          apiKey: apiKey,
          maxRetries: config.maxRetries,
          retryDelay: config.retryDelay,
          onError: config.onError,
        ),
      );
    }

    return List<VedaTraceTransport>.unmodifiable(resolved);
  }
}

class _LoggerEngine {
  _LoggerEngine({
    required VedatraceConfig config,
    required List<VedaTraceTransport> transports,
  }) : _config = config,
       _transports = transports {
    if (_config.batchingEnabled) {
      _scheduler.start(_config.flushInterval, flush);
    }
  }

  final VedatraceConfig _config;
  final List<VedaTraceTransport> _transports;
  final Set<Future<void>> _pendingSends = <Future<void>>{};
  final LogBuffer _buffer = LogBuffer();
  final FlushScheduler _scheduler = FlushScheduler();

  Future<void>? _activeFlush;
  bool _disposed = false;

  VedatraceOnError? get onError => _config.onError;

  void log({
    required LogLevel level,
    required String message,
    required Map<String, Object?>? metadata,
    required String? service,
  }) {
    if (_disposed) {
      return;
    }

    final entry = LogEntry(
      level: level,
      message: message,
      service: service ?? _config.service,
      metadata: _sanitizeMetadata(metadata),
    );

    if (_config.batchingEnabled) {
      _buffer.enqueue(entry);
      if (_buffer.size >= _effectiveBatchSize) {
        unawaited(flush());
      }
    } else {
      _dispatchBatch(<LogEntry>[entry]);
    }

    _config.onSuccess?.call();
  }

  Future<void> flush() async {
    if (_disposed) {
      return;
    }

    final inFlight = _activeFlush;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final flushFuture = safeRunAsync<void>(() async {
      if (_config.batchingEnabled) {
        await _sendBufferedLogs();
      }

      final pending = List<Future<void>>.from(_pendingSends);
      if (pending.isNotEmpty) {
        await Future.wait(pending);
      }

      for (final transport in _transports) {
        await safeRunAsync<void>(transport.flush, onError: _config.onError);
      }
    }, onError: _config.onError);

    _activeFlush = flushFuture;
    try {
      await flushFuture;
    } finally {
      _activeFlush = null;
    }
  }

  void dispose() {
    safeRun<void>(() {
      if (_disposed) {
        return;
      }

      _disposed = true;
      _scheduler.dispose();
      _buffer.clear();

      for (final transport in _transports) {
        safeRun<void>(transport.dispose, onError: _config.onError);
      }
    }, onError: _config.onError);
  }

  Future<void> _sendBufferedLogs() async {
    final logs = _buffer.drainAll();
    if (logs.isEmpty) {
      return;
    }

    // Phase 4/5 policy: once dispatch is attempted, logs are dropped.
    // Retain/requeue behavior can be introduced in a later phase.
    _dispatchBatch(logs);
  }

  void _dispatchBatch(List<LogEntry> logs) {
    if (logs.isEmpty || _disposed) {
      return;
    }

    final immutableLogs = List<LogEntry>.unmodifiable(logs);
    for (final transport in _transports) {
      final pending = safeRunAsync<void>(
        () => transport.send(immutableLogs),
        onError: _config.onError,
      ).then((_) {});

      _pendingSends.add(pending);
      unawaited(
        pending.whenComplete(() {
          _pendingSends.remove(pending);
        }),
      );
    }
  }

  int get _effectiveBatchSize => _config.batchSize <= 0 ? 1 : _config.batchSize;

  Map<String, Object?>? _sanitizeMetadata(Map<String, Object?>? metadata) {
    if (metadata == null || metadata.isEmpty) {
      return metadata;
    }

    final sanitized = <String, Object?>{};
    metadata.forEach((key, value) {
      sanitized[key] = _sanitizeValue(value);
    });
    return sanitized;
  }

  Object? _sanitizeValue(Object? value) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }

    if (value is DateTime) {
      return value.toUtc().toIso8601String();
    }

    if (value is List<Object?>) {
      return value.map(_sanitizeValue).toList(growable: false);
    }

    if (value is Map<String, Object?>) {
      final nested = <String, Object?>{};
      value.forEach((key, nestedValue) {
        nested[key] = _sanitizeValue(nestedValue);
      });
      return nested;
    }

    try {
      return value.toString();
    } catch (_) {
      return '<unprintable>';
    }
  }
}
