// ignore_for_file: deprecated_member_use

import 'dart:html';

import 'http_sender.dart';

final class PlatformHttpSender implements HttpSender {
  @override
  Future<void> post({
    required String endpoint,
    required Map<String, String> headers,
    required String body,
  }) async {
    final response = await HttpRequest.request(
      endpoint,
      method: 'POST',
      requestHeaders: headers,
      sendData: body,
    );

    final statusCode = response.status ?? 0;
    if (statusCode < 200 || statusCode >= 300) {
      throw StateError('HTTP request failed with status $statusCode.');
    }
  }
}

HttpSender createPlatformHttpSender() {
  return PlatformHttpSender();
}
