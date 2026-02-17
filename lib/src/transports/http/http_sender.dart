import 'platform_http_sender_stub.dart'
    if (dart.library.io) 'platform_http_sender_io.dart'
    if (dart.library.html) 'platform_http_sender_web.dart'
    as platform;

abstract class HttpSender {
  Future<void> post({
    required String endpoint,
    required Map<String, String> headers,
    required String body,
  });
}

HttpSender createHttpSender() {
  return platform.createPlatformHttpSender();
}
