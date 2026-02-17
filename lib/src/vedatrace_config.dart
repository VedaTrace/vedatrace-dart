import 'transports/vedatrace_transport.dart';

/// Callback fired when an internal operation fails.
typedef VedatraceOnError = void Function(Object error, StackTrace stackTrace);

/// Callback fired when an operation succeeds.
typedef VedatraceOnSuccess = void Function();

/// Base SDK configuration used by logger and transports.
class VedatraceConfig {
  const VedatraceConfig({
    this.apiKey,
    required this.service,
    this.endpoint = 'https://ingest.vedatrace.dev/v1/logs',
    this.consoleEnabled = true,
    this.batchingEnabled = false,
    this.batchSize = 50,
    this.flushInterval = const Duration(seconds: 5),
    this.maxRetries = 0,
    this.retryDelay = const Duration(seconds: 1),
    this.onError,
    this.onSuccess,
    this.transports,
  });

  final String? apiKey;
  final String service;
  final String endpoint;
  final bool consoleEnabled;
  final bool batchingEnabled;
  final int batchSize;
  final Duration flushInterval;
  final int maxRetries;
  final Duration retryDelay;
  final VedatraceOnError? onError;
  final VedatraceOnSuccess? onSuccess;
  final List<VedaTraceTransport>? transports;
}
