import 'dart:convert';

import '../log_entry.dart';
import '../retry/retry_policy.dart';
import '../safe_run.dart';
import '../vedatrace_config.dart';
import 'http/http_sender.dart';
import 'vedatrace_transport.dart';

/// Sends log entries to VedaTrace ingest via HTTP POST.
class VedaTraceHttpTransport extends VedaTraceTransport {
  VedaTraceHttpTransport({
    required this.endpoint,
    required this.apiKey,
    this.warnAsWarning = false,
    this.onError,
    this.maxRetries = 0,
    this.retryDelay = const Duration(seconds: 1),
    HttpSender? sender,
  }) : _sender = sender ?? createHttpSender(),
       _retryPolicy = RetryPolicy(
         maxRetries: maxRetries,
         retryDelay: retryDelay,
       );

  final String endpoint;
  final String apiKey;
  final bool warnAsWarning;
  final VedatraceOnError? onError;
  final int maxRetries;
  final Duration retryDelay;
  final HttpSender _sender;
  final RetryPolicy _retryPolicy;

  bool get isEnabled => apiKey.trim().isNotEmpty;

  @override
  Future<void> send(List<LogEntry> logs) async {
    if (!isEnabled || logs.isEmpty) {
      return;
    }

    await safeRunAsync<void>(() async {
      final payload = logs
          .map(
            (entry) =>
                _sanitizeForJson(entry.toJson(warnAsWarning: warnAsWarning)),
          )
          .toList(growable: false);

      final body = jsonEncode(payload);
      Future<void> request() {
        return _sender.post(
          endpoint: endpoint,
          headers: <String, String>{
            'Content-Type': 'application/json',
            'X-API-Key': apiKey,
          },
          body: body,
        );
      }

      if (maxRetries > 0) {
        await _retryPolicy.execute<void>(request);
      } else {
        await request();
      }
    }, onError: onError);
  }

  Object? _sanitizeForJson(Object? value) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }

    if (value is DateTime) {
      return value.toUtc().toIso8601String();
    }

    if (value is List<Object?>) {
      return value.map(_sanitizeForJson).toList(growable: false);
    }

    if (value is Map) {
      final output = <String, Object?>{};
      value.forEach((key, nestedValue) {
        output['$key'] = _sanitizeForJson(nestedValue);
      });
      return output;
    }

    return safeRun<String>(() => value.toString(), onError: onError) ??
        '<unprintable>';
  }
}
