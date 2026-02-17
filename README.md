# vedatrace

A Dart logging SDK for VedaTrace with safe no-throw logging, pluggable transports, opt-in batching, HTTP retry, and child loggers.

## Features

- Safe public API: logging methods are no-throw.
- Console and HTTP transport support.
- Custom transport interface override.
- Opt-in batching (threshold + interval + manual flush).
- HTTP retry policy (fixed delay, configurable).
- Child loggers with metadata inheritance.
- Manual `flush()` and resource cleanup via `dispose()`.

## Installation

```bash
dart pub add vedatrace
```

## Quick Start

```dart
import 'package:vedatrace/vedatrace.dart';

Future<void> main() async {
  final logger = vedatrace(
    const VedatraceConfig(
      service: 'my-service',
      consoleEnabled: true,
    ),
  );

  logger.info('Application started');
  logger.warn('Cache miss', metadata: <String, Object?>{'key': 'user:42'});

  await logger.flush();
  logger.dispose();
}
```

## Dev Mode

`devVedatrace(...)` is a convenience factory with console enabled by default.

```dart
import 'package:vedatrace/vedatrace.dart';

Future<void> main() async {
  final logger = devVedatrace(service: 'local-dev');

  logger.debug('debug in development');
  logger.info('ready');

  await logger.flush();
}
```

## Configuration

`VedatraceConfig` supports:

- `apiKey`: API key for HTTP transport. If null/empty, default HTTP transport is disabled.
- `service`: default service name (required).
- `endpoint`: ingest endpoint (default `https://ingest.vedatrace.dev/v1/logs`).
- `consoleEnabled`: enable default console transport (default `true`).
- `batchingEnabled`: enable batching (default `false`).
- `batchSize`: flush threshold when batching is enabled (default `50`).
- `flushInterval`: periodic flush interval when batching is enabled (default `5s`).
- `maxRetries`: HTTP retry attempts after first failure (default `0`).
- `retryDelay`: fixed delay between HTTP retries (default `1s`).
- `transports`: custom transport list override. When provided, defaults are not auto-added.
- `onError`: callback for internal errors.
- `onSuccess`: callback when a log is accepted by the logger pipeline.

## Logging Levels

```dart
logger.debug('debug message');
logger.info('info message');
logger.warn('warn message');
logger.error(Exception('error object'));
logger.fatal('fatal message');
```

`error(...)` and `fatal(...)` accept objects and safely convert them to message strings.

## Service Override Per Call

```dart
logger.info('using a different service', service: 'billing-worker');
```

## Child Loggers

```dart
final base = vedatrace(const VedatraceConfig(service: 'api'));
final requestLogger = base.child(<String, Object?>{
  'requestId': 'req-123',
  'tenant': 'acme',
});

requestLogger.info(
  'request started',
  metadata: <String, Object?>{'tenant': 'override-tenant'},
);
```

Metadata precedence:

- parent defaults
- child defaults
- per-call metadata (highest precedence)

Child loggers share the same runtime engine (transports, batching buffer, scheduler, pending sends). They do not create independent timers.

## Manual flush()

```dart
await logger.flush();
```

`flush()` ensures buffered logs are dispatched (when batching is enabled), waits pending sends, and calls each transport flush hook.

## Custom Transports

Use `VedaTraceTransport` and pass `transports:` in config.

```dart
import 'package:vedatrace/vedatrace.dart';

class MemoryTransport extends VedaTraceTransport {
  final List<List<LogEntry>> batches = <List<LogEntry>>[];

  @override
  Future<void> send(List<LogEntry> logs) async {
    batches.add(List<LogEntry>.unmodifiable(logs));
  }
}

final transport = MemoryTransport();
final logger = vedatrace(
  VedatraceConfig(
    service: 'custom',
    transports: <VedaTraceTransport>[transport],
  ),
);
```

## Batching Behavior (Opt-In)

- Disabled by default (`batchingEnabled: false`): each log is dispatched immediately.
- Enabled (`batchingEnabled: true`): logs are enqueued and sent when:
  - queue size reaches `batchSize`, or
  - periodic timer reaches `flushInterval`, or
  - `flush()` is called.

## Retry Behavior (HTTP Only)

- Retry applies only to `VedaTraceHttpTransport`.
- Controlled by `maxRetries` and `retryDelay`.
- Uses fixed-delay retries.
- Final failure is reported via `onError` and never thrown outward.

## Safety Guarantees

- Public logging methods are designed to never throw.
- Internal transport and encoding errors are routed to `onError`.
- API keys are never printed by SDK logging output.

## API Reference

- `VedatraceLogger vedatrace(VedatraceConfig config)`
- `VedatraceLogger devVedatrace(...)`
- `logger.debug(...)`
- `logger.info(...)`
- `logger.warn(...)`
- `logger.error(...)`
- `logger.fatal(...)`
- `VedatraceLogger logger.child(Map<String, Object?> defaults)`
- `Future<void> logger.flush()`
- `void logger.dispose()`

## Local Checks

```bash
dart format --set-exit-if-changed .
dart analyze
dart test
```
