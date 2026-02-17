import 'dart:convert';
import 'dart:io';

import 'http_sender.dart';

final class PlatformHttpSender implements HttpSender {
  @override
  Future<void> post({
    required String endpoint,
    required Map<String, String> headers,
    required String body,
  }) async {
    final uri = Uri.parse(endpoint);
    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);
      headers.forEach(request.headers.set);
      request.add(utf8.encode(body));

      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'HTTP request failed with status ${response.statusCode}.',
          uri: uri,
        );
      }
    } finally {
      client.close(force: true);
    }
  }
}

HttpSender createPlatformHttpSender() {
  return PlatformHttpSender();
}
