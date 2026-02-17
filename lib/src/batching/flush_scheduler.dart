import 'dart:async';

/// Periodically invokes flush without blocking the caller.
class FlushScheduler {
  Timer? _timer;

  bool get isActive => _timer?.isActive ?? false;

  void start(Duration interval, Future<void> Function() onTickFlush) {
    cancel();
    if (interval <= Duration.zero) {
      return;
    }

    _timer = Timer.periodic(interval, (_) {
      unawaited(onTickFlush());
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    cancel();
  }
}
