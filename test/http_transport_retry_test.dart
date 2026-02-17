import 'dart:convert';

import 'package:test/test.dart';
import 'package:vedatrace/src/transports/http/http_sender.dart';
import 'package:vedatrace/vedatrace.dart';

void main() {
  group('VedaTraceHttpTransport retry policy', () {
    test('retries when sender fails then succeeds', () async {
      final sender = FakeHttpSender(failuresBeforeSuccess: 2);
      var onErrorCount = 0;
      final transport = VedaTraceHttpTransport(
        endpoint: 'https://example.com/ingest',
        apiKey: 'test-key',
        maxRetries: 3,
        retryDelay: Duration.zero,
        sender: sender,
        onError: (error, stackTrace) {
          onErrorCount += 1;
        },
      );

      final logs = <LogEntry>[
        LogEntry(level: LogLevel.info, message: 'hello', service: 'svc'),
      ];

      await expectLater(transport.send(logs), completes);

      expect(sender.callCount, 3);
      expect(onErrorCount, 0);
    });

    test(
      'invokes onError after final retry failure and never throws',
      () async {
        final sender = FakeHttpSender(failuresBeforeSuccess: 10);
        var onErrorCount = 0;
        final transport = VedaTraceHttpTransport(
          endpoint: 'https://example.com/ingest',
          apiKey: 'test-key',
          maxRetries: 2,
          retryDelay: Duration.zero,
          sender: sender,
          onError: (error, stackTrace) {
            onErrorCount += 1;
          },
        );

        final logs = <LogEntry>[
          LogEntry(level: LogLevel.error, message: 'will fail', service: 'svc'),
        ];

        await expectLater(transport.send(logs), completes);

        expect(sender.callCount, 3);
        expect(onErrorCount, 1);
      },
    );

    test('sends batching payload list in one request body', () async {
      final sender = FakeHttpSender(failuresBeforeSuccess: 0);
      final transport = VedaTraceHttpTransport(
        endpoint: 'https://example.com/ingest',
        apiKey: 'test-key',
        maxRetries: 1,
        retryDelay: Duration.zero,
        sender: sender,
      );

      final logs = <LogEntry>[
        LogEntry(level: LogLevel.info, message: 'one', service: 'svc'),
        LogEntry(level: LogLevel.warn, message: 'two', service: 'svc'),
      ];

      await transport.send(logs);

      final decoded = jsonDecode(sender.lastBody!) as List<dynamic>;
      expect(sender.callCount, 1);
      expect(decoded.length, 2);
      expect(decoded[0]['message'], 'one');
      expect(decoded[1]['message'], 'two');
    });
  });
}

class FakeHttpSender implements HttpSender {
  FakeHttpSender({required this.failuresBeforeSuccess});

  final int failuresBeforeSuccess;
  int callCount = 0;
  String? lastBody;

  @override
  Future<void> post({
    required String endpoint,
    required Map<String, String> headers,
    required String body,
  }) async {
    callCount += 1;
    lastBody = body;

    if (callCount <= failuresBeforeSuccess) {
      throw StateError('simulated send failure');
    }
  }
}
