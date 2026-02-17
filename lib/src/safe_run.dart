import 'vedatrace_config.dart';

/// Runs [action] and guarantees errors do not escape to the caller.
T? safeRun<T>(T Function() action, {VedatraceOnError? onError}) {
  try {
    return action();
  } catch (error, stackTrace) {
    _reportError(onError, error, stackTrace);
    return null;
  }
}

/// Async variant of [safeRun] that catches awaited failures.
Future<T?> safeRunAsync<T>(
  Future<T> Function() action, {
  VedatraceOnError? onError,
}) async {
  try {
    return await action();
  } catch (error, stackTrace) {
    _reportError(onError, error, stackTrace);
    return null;
  }
}

void _reportError(
  VedatraceOnError? onError,
  Object error,
  StackTrace stackTrace,
) {
  if (onError == null) {
    return;
  }

  try {
    onError(error, stackTrace);
  } catch (_) {
    // Ignore callback failures to preserve no-throw guarantees.
  }
}
