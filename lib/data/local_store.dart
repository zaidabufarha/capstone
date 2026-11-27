import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The few things kept on the phone, encrypted with the Android keystore.
class LocalStore {
  const LocalStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: 'token');

  Future<void> writeToken(String? token) =>
      _storage.write(key: 'token', value: token);

  Future<String?> readLanguage() => _storage.read(key: 'language');

  Future<void> writeLanguage(String code) =>
      _storage.write(key: 'language', value: code);
}
