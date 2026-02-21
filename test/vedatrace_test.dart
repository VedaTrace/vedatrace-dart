import 'dart:async';

import 'package:test/test.dart';
import 'package:vedatrace/src/safe_run.dart';
import 'package:vedatrace/vedatrace.dart';

void main() {
  group('LogLevel mapping', () {
    test('maps all levels to lowercase wire values', () {
      expect(LogLevel.debug.toWireValue(), 'debug');
      expect(LogLevel.info.toWireValue(), 'info');
      expect(LogLevel.warn.toWireValue(), 'warn');
      expect(LogLevel.error.toWireValue(), 'error');
      expect(LogLevel.fatal.toWireValue(), 'fatal');
    });

    test('supports warn to warning compatibility mapping', () {
      expect(LogLevel.warn.toWireValue(warnAsWarning: true), 'warning');
      expect(LogLevel.info.toWireValue(warnAsWarning: true), 'info');
    });
  });

  group('LogEntry', () {
    test('auto-generates timestamp as UTC ISO-8601 string', () {
      final entry = LogEntry(
        level: LogLevel.info,
        message: 'hello',
        service: 'api',
      );

      final parsed = DateTime.parse(entry.timestamp);
      expect(parsed.isUtc, isTrue);
      expect(entry.timestamp, parsed.toIso8601String());
    });

    test('toJson matches ingest payload structure', () {
      final fixedTimestamp = DateTime.utc(2026, 1, 2, 3, 4, 5, 6, 7);
      final entry = LogEntry(
        level: LogLevel.warn,
        message: 'Disk space low',
        service: 'worker',
        timestamp: fixedTimestamp,
        metadata: const <String, Object?>{'host': 'node-1', 'freeMb': 120},
      );

      expect(entry.toJson(), <String, Object?>{
        'level': 'warn',
        'message': 'Disk space low',
        'service': 'worker',
        'timestamp': fixedTimestamp.toIso8601String(),
        'metadata': const <String, Object?>{'host': 'node-1', 'freeMb': 120},
      });

      expect(entry.toJson(warnAsWarning: true)['level'], 'warning');
    });

    test('toJson includes metadata as empty object when metadata is null', () {
      final entry = LogEntry(
        level: LogLevel.info,
        message: 'no metadata provided',
        service: 'worker',
        metadata: null,
      );

      final json = entry.toJson();
      expect(json['metadata'], isA<Map<String, Object?>>());
      expect((json['metadata'] as Map<String, Object?>).isEmpty, isTrue);
    });
  });

  group('safeRun', () {
    test('returns action result when no error occurs', () {
      final result = safeRun<int>(() => 42);
      expect(result, 42);
    });

    test('never throws and invokes onError callback', () {
      Object? capturedError;
      StackTrace? capturedStackTrace;

      expect(
        () => safeRun<void>(
          () => throw StateError('boom'),
          onError: (error, stackTrace) {
            capturedError = error;
            capturedStackTrace = stackTrace;
          },
        ),
        returnsNormally,
      );

      expect(capturedError, isA<StateError>());
      expect(capturedStackTrace, isNotNull);
    });

    test('swallows onError callback exceptions', () {
      expect(
        () => safeRun<void>(
          () => throw ArgumentError('bad input'),
          onError: (_, stackTrace) => throw Exception('handler failed'),
        ),
        returnsNormally,
      );
    });
  });

  group('VedatraceLogger transport integration', () {
    test('custom transports override defaults', () async {
      final fake = FakeTransport();
      var onErrorCount = 0;

      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          apiKey: 'secret-key',
          consoleEnabled: true,
          endpoint: '::invalid-uri',
          transports: <VedaTraceTransport>[fake],
          onError: (_, stackTrace) {
            onErrorCount += 1;
          },
        ),
      );

      logger.info('hello');
      await logger.flush();

      expect(fake.sentBatches.length, 1);
      expect(fake.sentBatches.single.single.message, 'hello');
      expect(onErrorCount, 0);
    });

    test('consoleEnabled true prints when defaults are used', () async {
      final prints = <String>[];
      final logger = vedatrace(const VedatraceConfig(service: 'svc'));

      await runZoned(
        () async {
          logger.info('console output test');
          await logger.flush();
        },
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            prints.add(line);
          },
        ),
      );

      expect(prints, isNotEmpty);
      expect(prints.join('\n'), contains('[info]'));
      expect(prints.join('\n'), contains('[svc]'));
      expect(prints.join('\n'), contains('console output test'));
    });

    test('consoleEnabled false disables default console transport', () async {
      final prints = <String>[];
      final logger = vedatrace(
        const VedatraceConfig(service: 'svc', consoleEnabled: false),
      );

      await runZoned(
        () async {
          logger.info('should not print');
          await logger.flush();
        },
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            prints.add(line);
          },
        ),
      );

      expect(prints, isEmpty);
    });

    test('apiKey toggles default HTTP transport inclusion', () async {
      var withoutApiKeyErrors = 0;
      final withoutApiKey = vedatrace(
        VedatraceConfig(
          service: 'svc',
          consoleEnabled: false,
          endpoint: '::invalid-uri',
          onError: (_, stackTrace) {
            withoutApiKeyErrors += 1;
          },
        ),
      );
      withoutApiKey.info('no http');
      await withoutApiKey.flush();
      expect(withoutApiKeyErrors, 0);

      var withApiKeyErrors = 0;
      final withApiKey = vedatrace(
        VedatraceConfig(
          service: 'svc',
          consoleEnabled: false,
          apiKey: 'secret-key',
          endpoint: '::invalid-uri',
          onError: (_, stackTrace) {
            withApiKeyErrors += 1;
          },
        ),
      );
      withApiKey.info('http enabled');
      await withApiKey.flush();
      expect(withApiKeyErrors, greaterThan(0));
    });

    test(
      'consoleEnabled true and apiKey present enables both default transports',
      () async {
        final prints = <String>[];
        var onErrorCount = 0;

        final logger = vedatrace(
          VedatraceConfig(
            service: 'svc',
            consoleEnabled: true,
            apiKey: 'secret-key',
            endpoint: '::invalid-uri',
            onError: (_, stackTrace) {
              onErrorCount += 1;
            },
          ),
        );

        await runZoned(
          () async {
            logger.info('both defaults');
            await logger.flush();
          },
          zoneSpecification: ZoneSpecification(
            print: (self, parent, zone, line) {
              prints.add(line);
            },
          ),
        );

        expect(prints.join('\n'), contains('both defaults'));
        expect(onErrorCount, greaterThan(0));
      },
    );

    test('send receives exactly one LogEntry per log call', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          batchingEnabled: false,
          transports: <VedaTraceTransport>[fake],
        ),
      );

      logger.debug('d1');
      logger.info('i1');
      logger.warn('w1');
      await logger.flush();

      expect(fake.sentBatches.length, 3);
      expect(fake.sentBatches[0].length, 1);
      expect(fake.sentBatches[1].length, 1);
      expect(fake.sentBatches[2].length, 1);
    });

    test('flush waits for pending sends then flushes transports', () async {
      final fake = FakeTransport();
      final sendCompleter = Completer<void>();
      fake.sendCompleter = sendCompleter;

      final logger = vedatrace(
        VedatraceConfig(service: 'svc', transports: <VedaTraceTransport>[fake]),
      );

      logger.info('delayed');

      var flushCompleted = false;
      final flushFuture = logger.flush().then((_) {
        flushCompleted = true;
      });

      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(flushCompleted, isFalse);

      sendCompleter.complete();
      await flushFuture;
      expect(fake.flushCallCount, 1);
    });

    test('transport errors never throw and invoke onError callback', () async {
      final fake = FakeTransport()..throwOnSend = true;
      var onErrorCount = 0;
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          transports: <VedaTraceTransport>[fake],
          onError: (_, stackTrace) {
            onErrorCount += 1;
          },
        ),
      );

      expect(() => logger.info('will fail'), returnsNormally);
      await logger.flush();

      expect(onErrorCount, greaterThan(0));
    });

    test('batching enabled does not send until threshold is reached', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          batchingEnabled: true,
          batchSize: 2,
          flushInterval: const Duration(hours: 1),
          transports: <VedaTraceTransport>[fake],
        ),
      );

      logger.info('first');
      expect(fake.sentBatches, isEmpty);

      logger.info('second');
      await logger.flush();

      expect(fake.sentBatches.length, 1);
      expect(fake.sentBatches.single.length, 2);
    });

    test('batching enabled sends on manual flush as one batch', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          batchingEnabled: true,
          batchSize: 10,
          flushInterval: const Duration(hours: 1),
          transports: <VedaTraceTransport>[fake],
        ),
      );

      logger.info('first');
      logger.warn('second');
      logger.error('third');
      expect(fake.sentBatches, isEmpty);

      await logger.flush();

      expect(fake.sentBatches.length, 1);
      expect(fake.sentBatches.single.length, 3);
    });

    test('interval flush works', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          batchingEnabled: true,
          batchSize: 10,
          flushInterval: const Duration(milliseconds: 20),
          transports: <VedaTraceTransport>[fake],
        ),
      );

      logger.info('timer-flush');
      expect(fake.sentBatches, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 60));
      await logger.flush();

      expect(fake.sentBatches.length, 1);
      expect(fake.sentBatches.single.single.message, 'timer-flush');
    });

    test('batching failure policy drops attempted logs in phase 4', () async {
      final fake = FakeTransport()..throwOnSend = true;
      var onErrorCount = 0;
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          batchingEnabled: true,
          batchSize: 10,
          flushInterval: const Duration(hours: 1),
          transports: <VedaTraceTransport>[fake],
          onError: (_, stackTrace) {
            onErrorCount += 1;
          },
        ),
      );

      logger.info('attempt once');
      await logger.flush();
      expect(onErrorCount, greaterThan(0));
      expect(fake.sentBatches.length, 1);

      fake.throwOnSend = false;
      await logger.flush();
      expect(fake.sentBatches.length, 1);
    });

    test('dispose cancels batching timer safely', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          batchingEnabled: true,
          batchSize: 10,
          flushInterval: const Duration(milliseconds: 20),
          transports: <VedaTraceTransport>[fake],
        ),
      );

      logger.info('will-be-cleared');
      logger.dispose();
      expect(() => logger.dispose(), returnsNormally);

      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(fake.sentBatches, isEmpty);
      expect(fake.disposeCallCount, 1);
    });

    test('child logger includes inherited metadata', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(service: 'svc', transports: <VedaTraceTransport>[fake]),
      );
      final child = logger.child(<String, Object?>{
        'requestId': 'req-1',
        'tenant': 'acme',
      });

      child.info('from child');
      await logger.flush();

      final metadata = fake.sentBatches.single.single.metadata;
      expect(metadata, isNotNull);
      expect(metadata!['requestId'], 'req-1');
      expect(metadata['tenant'], 'acme');
    });

    test(
      'child defaults are present when per-call metadata is omitted',
      () async {
        final fake = FakeTransport();
        final logger = vedatrace(
          VedatraceConfig(
            service: 'svc',
            transports: <VedaTraceTransport>[fake],
          ),
        );
        final child = logger.child(<String, Object?>{
          'requestId': 'req-no-call',
          'tenant': 'acme',
        });

        child.info('child no call metadata');
        await logger.flush();

        final payload = fake.sentBatches.single.single.toJson();
        expect(payload['metadata'], isA<Map<String, Object?>>());
        final metadata = payload['metadata']! as Map<String, Object?>;
        expect(metadata['requestId'], 'req-no-call');
        expect(metadata['tenant'], 'acme');
      },
    );

    test('per-call metadata overrides child defaults', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(service: 'svc', transports: <VedaTraceTransport>[fake]),
      );
      final child = logger.child(<String, Object?>{
        'tenant': 'acme',
        'region': 'us',
      });

      child.info(
        'override',
        metadata: <String, Object?>{'tenant': 'override', 'requestId': 'r-2'},
      );
      await logger.flush();

      final metadata = fake.sentBatches.single.single.metadata;
      expect(metadata, isNotNull);
      expect(metadata!['tenant'], 'override');
      expect(metadata['region'], 'us');
      expect(metadata['requestId'], 'r-2');
    });

    test('nested children merge defaults in order', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(service: 'svc', transports: <VedaTraceTransport>[fake]),
      );
      final child1 = logger.child(<String, Object?>{
        'a': 1,
        'shared': 'parent',
      });
      final child2 = child1.child(<String, Object?>{'b': 2, 'shared': 'child'});

      child2.info(
        'nested',
        metadata: <String, Object?>{'shared': 'call', 'c': 3},
      );
      await logger.flush();

      final metadata = fake.sentBatches.single.single.metadata;
      expect(metadata, isNotNull);
      expect(metadata!['a'], 1);
      expect(metadata['b'], 2);
      expect(metadata['c'], 3);
      expect(metadata['shared'], 'call');
    });

    test('service override works on child logger', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(
          service: 'default-service',
          transports: <VedaTraceTransport>[fake],
        ),
      );
      final child = logger.child(<String, Object?>{'ctx': true});

      child.info('child service', service: 'child-service');
      await logger.flush();

      final entry = fake.sentBatches.single.single;
      expect(entry.service, 'child-service');
    });

    test('batching still works when logging via child logger', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(
          service: 'svc',
          batchingEnabled: true,
          batchSize: 2,
          flushInterval: const Duration(hours: 1),
          transports: <VedaTraceTransport>[fake],
        ),
      );
      final child = logger.child(<String, Object?>{'scope': 'child'});

      child.info('first');
      child.info('second');
      await logger.flush();

      expect(fake.sentBatches.length, 1);
      expect(fake.sentBatches.single.length, 2);
      expect(fake.sentBatches.single[0].metadata!['scope'], 'child');
    });

    test('disposing child does not break parent logger', () async {
      final fake = FakeTransport();
      final logger = vedatrace(
        VedatraceConfig(service: 'svc', transports: <VedaTraceTransport>[fake]),
      );
      final child = logger.child(<String, Object?>{'child': true});

      child.dispose();
      logger.info('parent still active');
      await logger.flush();

      expect(fake.sentBatches.length, 1);
      expect(fake.disposeCallCount, 0);
    });

    test(
      'disposing parent makes further parent/child logs safe no-op',
      () async {
        final fake = FakeTransport();
        final logger = vedatrace(
          VedatraceConfig(
            service: 'svc',
            transports: <VedaTraceTransport>[fake],
          ),
        );
        final child = logger.child(<String, Object?>{'child': true});

        logger.info('before dispose');
        await logger.flush();
        expect(fake.sentBatches.length, 1);

        logger.dispose();
        expect(() => logger.info('after dispose parent'), returnsNormally);
        expect(() => child.info('after dispose child'), returnsNormally);
        await logger.flush();

        expect(fake.sentBatches.length, 1);
        expect(fake.disposeCallCount, 1);
      },
    );

    test(
      'public methods never throw with non-jsonable metadata values',
      () async {
        final fake = FakeTransport();
        final logger = vedatrace(
          VedatraceConfig(
            service: 'svc',
            transports: <VedaTraceTransport>[fake],
          ),
        );

        expect(
          () => logger.info(
            'test',
            metadata: <String, Object?>{'bad': _ThrowsOnToString()},
          ),
          returnsNormally,
        );

        await logger.flush();

        final sentMetadata = fake.sentBatches.single.single.metadata;
        expect(sentMetadata, isNotNull);
        expect(sentMetadata!['bad'], '<unprintable>');
      },
    );
  });

  group('VedaTraceConsoleTransport', () {
    test('prints expected fields and never exposes api keys', () async {
      final transport = VedaTraceConsoleTransport(enabled: true);
      final prints = <String>[];

      await runZoned(
        () async {
          await transport.send(<LogEntry>[
            LogEntry(
              level: LogLevel.info,
              message: 'hello',
              service: 'svc',
              metadata: const <String, Object?>{'k': 'v'},
            ),
          ]);
        },
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            prints.add(line);
          },
        ),
      );

      final output = prints.join('\n');
      expect(output, contains('[info]'));
      expect(output, contains('[svc]'));
      expect(output, contains('hello'));
      expect(output, contains('"k":"v"'));
      expect(output, isNot(contains('secret-key')));
    });
  });

  group('Factory functions', () {
    test('devVedatrace creates a logger', () {
      final logger = devVedatrace(service: 'dev-service');
      expect(logger, isA<VedatraceLogger>());
    });
  });
}

class FakeTransport extends VedaTraceTransport {
  final List<List<LogEntry>> sentBatches = <List<LogEntry>>[];
  Completer<void>? sendCompleter;
  bool throwOnSend = false;
  bool throwOnFlush = false;
  int flushCallCount = 0;
  int disposeCallCount = 0;

  @override
  Future<void> send(List<LogEntry> logs) async {
    sentBatches.add(List<LogEntry>.unmodifiable(logs));

    if (throwOnSend) {
      throw StateError('send failed');
    }

    if (sendCompleter != null) {
      await sendCompleter!.future;
    }
  }

  @override
  Future<void> flush() async {
    flushCallCount += 1;
    if (throwOnFlush) {
      throw StateError('flush failed');
    }
  }

  @override
  void dispose() {
    disposeCallCount += 1;
  }
}

class _ThrowsOnToString {
  @override
  String toString() {
    throw StateError('cannot stringify');
  }
}
