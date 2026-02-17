/// Simple fixed-delay retry policy for async operations.
class RetryPolicy {
  const RetryPolicy({required this.maxRetries, required this.retryDelay});

  final int maxRetries;
  final Duration retryDelay;

  int get _effectiveMaxRetries => maxRetries < 0 ? 0 : maxRetries;

  Future<T> execute<T>(Future<T> Function() operation) async {
    var attempt = 0;

    while (true) {
      try {
        return await operation();
      } catch (_) {
        if (attempt >= _effectiveMaxRetries) {
          rethrow;
        }

        attempt += 1;
        if (retryDelay > Duration.zero) {
          await Future<void>.delayed(retryDelay);
        }
      }
    }
  }
}
