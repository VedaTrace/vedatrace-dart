/// VedaTrace public library exports and factories.
library;

import 'src/core/vedatrace_logger.dart';
import 'src/transports/vedatrace_transport.dart';
import 'src/vedatrace_config.dart';

export 'src/core/vedatrace_logger.dart' show VedatraceLogger;
export 'src/log_entry.dart' show LogEntry;
export 'src/log_level.dart' show LogLevel, LogLevelWireFormat;
export 'src/transports/console_transport.dart' show VedaTraceConsoleTransport;
export 'src/transports/http_transport.dart' show VedaTraceHttpTransport;
export 'src/transports/vedatrace_transport.dart' show VedaTraceTransport;
export 'src/vedatrace_config.dart' show VedatraceConfig;

VedatraceLogger vedatrace(VedatraceConfig config) {
  return VedatraceLogger(config);
}

VedatraceLogger devVedatrace({
  required String service,
  String? apiKey,
  String endpoint = 'https://ingest.vedatrace.dev/v1/logs',
  bool consoleEnabled = true,
  bool batchingEnabled = false,
  int batchSize = 50,
  Duration flushInterval = const Duration(seconds: 5),
  int maxRetries = 0,
  Duration retryDelay = const Duration(seconds: 1),
  VedatraceOnError? onError,
  VedatraceOnSuccess? onSuccess,
  List<VedaTraceTransport>? transports,
}) {
  final config = VedatraceConfig(
    apiKey: apiKey,
    service: service,
    endpoint: endpoint,
    consoleEnabled: consoleEnabled,
    batchingEnabled: batchingEnabled,
    batchSize: batchSize,
    flushInterval: flushInterval,
    maxRetries: maxRetries,
    retryDelay: retryDelay,
    onError: onError,
    onSuccess: onSuccess,
    transports: transports,
  );

  return VedatraceLogger(config);
}
