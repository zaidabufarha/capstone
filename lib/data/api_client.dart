import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/failure.dart';
import 'local_store.dart';

/// Set at build time: `--dart-define=API_URL=https://your-app.onrender.com`.
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:3000',
);

class ApiClient {
  ApiClient(this.store, {this.baseUrl = apiUrl, http.Client? client})
    : _http = client ?? http.Client();

  final LocalStore store;
  final String baseUrl;
  final http.Client _http;
  final _expired = StreamController<void>.broadcast();

  Stream<void> get sessionExpired => _expired.stream;

  /// Returns the decoded body, or null when there is none.
  Future<dynamic> send(String method, String path, [Object? body]) async {
    final token = await store.readToken();
    final http.Response response;
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      if (token != null) request.headers['authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['content-type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      // Generous: a sleeping free server takes about a minute to wake up.
      response = await http.Response.fromStream(
        await _http.send(request).timeout(const Duration(seconds: 90)),
      ).timeout(const Duration(seconds: 30));
    } on Exception {
      throw const Failure('NETWORK');
    }

    dynamic decoded;
    try {
      if (response.body.isNotEmpty) decoded = jsonDecode(response.body);
    } on FormatException {
      // A proxy or sleeping host answered with a web page instead.
      throw const Failure('SERVER_ERROR');
    }
    if (response.statusCode < 300) return decoded;

    final code = decoded is Map ? decoded['error'] : null;
    // Only if that token is still current: a late reply must not end a new session.
    if (code == 'UNAUTHORIZED' && token == await store.readToken()) {
      await store.writeToken(null);
      _expired.add(null);
    }
    throw Failure(code is String ? code : 'SERVER_ERROR');
  }
}
