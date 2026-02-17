import 'package:vedatrace/vedatrace.dart';

Future<void> main() async {
  // Basic logger with console enabled.
  final logger = vedatrace(
    const VedatraceConfig(
      service: 'example-service',
      consoleEnabled: true,
      batchingEnabled: true,
      batchSize: 2,
      flushInterval: Duration(seconds: 2),
    ),
  );

  logger.info('example started');

  // Child logger inherits runtime and adds default metadata context.
  final requestLogger = logger.child(<String, Object?>{'requestId': 'req-001'});
  requestLogger.warn(
    'child logger warning',
    metadata: <String, Object?>{'component': 'auth'},
  );

  // Batching is enabled above; explicit flush sends pending logs now.
  await logger.flush();

  // Dev convenience logger.
  final devLogger = devVedatrace(service: 'example-dev');
  devLogger.debug('dev logger active');
  await devLogger.flush();

  logger.dispose();
  devLogger.dispose();
}
