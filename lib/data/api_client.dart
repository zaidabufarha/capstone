import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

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
  Future<dynamic> send(String method, String path, [Object? body]) async =>
      await _decode(
        await _exchange(method, path, (request) {
          if (body == null) return;
          request.headers['content-type'] = 'application/json';
          request.body = jsonEncode(body);
        }),
      );

  /// Uploads a JPEG photo and returns its id.
  Future<String> upload(Uint8List jpeg) async {
    final json = await _decode(
      await _exchange('POST', '/images', (request) {
        request.headers['content-type'] = 'image/jpeg';
        request.bodyBytes = jpeg;
      }),
    );
    return json['id'] as String;
  }

  /// A photo's bytes.
  Future<Uint8List> download(String path) async {
    final exchanged = await _exchange('GET', path, (_) {});
    // Turns an error status into the usual Failure.
    if (exchanged.$1.statusCode >= 300) await _decode(exchanged);
    return exchanged.$1.bodyBytes;
  }

  Future<(http.Response, String?)> _exchange(
    String method,
    String path,
    void Function(http.Request) fill,
  ) async {
    final token = await store.readToken();
    final http.Response response;
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      if (token != null) request.headers['authorization'] = 'Bearer $token';
      fill(request);
      // Generous: a sleeping free server takes about a minute to wake up.
      response = await http.Response.fromStream(
        await _http.send(request).timeout(const Duration(seconds: 90)),
      ).timeout(const Duration(seconds: 30));
    } on Exception {
      throw const Failure('NETWORK');
    }
    return (response, token);
  }

  Future<dynamic> _decode((http.Response, String?) exchanged) async {
    final (response, token) = exchanged;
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
