import 'http_sender.dart';

final class PlatformHttpSender implements HttpSender {
  @override
  Future<void> post({
    required String endpoint,
    required Map<String, String> headers,
    required String body,
  }) {
    throw UnsupportedError('HTTP transport is not supported on this platform.');
  }
}

HttpSender createPlatformHttpSender() {
  return PlatformHttpSender();
}
