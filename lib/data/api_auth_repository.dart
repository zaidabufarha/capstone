import '../domain/auth_repository.dart';
import '../domain/failure.dart';
import '../domain/tasker_application.dart';
import '../domain/user.dart';
import 'api_client.dart';
import 'json.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Stream<void> get sessionExpired => _api.sessionExpired;

  User _user(dynamic json) => User(
    id: json['id'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String,
    role: enumFrom(Role.values, json['role']),
    taskerStatus: enumFrom(TaskerStatus.values, json['taskerStatus']),
  );

  Future<User> _signIn(String path, Map<String, String> body) async {
    final json = await _api.send('POST', path, body);
    await _api.store.writeToken(json['token'] as String);
    return _user(json['user']);
  }

  @override
  Future<User?> restore() async {
    if (await _api.store.readToken() == null) return null;
    try {
      return await fetchMe();
    } on Failure catch (failure) {
      if (failure.code == 'UNAUTHORIZED') return null;
      rethrow;
    }
  }

  @override
  Future<void> requestOtp(String phone) =>
      _api.send('POST', '/auth/otp', {'phone': phone});

  @override
  Future<User> register({
    required String name,
    required String phone,
    required String password,
    required String otp,
  }) => _signIn('/auth/register', {
    'name': name,
    'phone': phone,
    'password': password,
    'otp': otp,
  });

  @override
  Future<User> login(String phone, String password) =>
      _signIn('/auth/login', {'phone': phone, 'password': password});

  @override
  Future<void> logout() async {
    try {
      await _api.send('POST', '/auth/logout');
    } on Failure {
      // Offline: still forget the token on this phone.
    }
    await _api.store.writeToken(null);
  }

  @override
  Future<User> fetchMe() async => _user(await _api.send('GET', '/me'));

  @override
  Future<User> updateName(String name) async =>
      _user(await _api.send('PATCH', '/me', {'name': name}));

  @override
  Future<void> changePassword(String current, String next) => _api.send(
    'PUT',
    '/me/password',
    {'currentPassword': current, 'newPassword': next},
  );

  @override
  Future<void> deleteAccount(String password) async {
    await _api.send('DELETE', '/me', {'password': password});
    await _api.store.writeToken(null);
  }

  @override
  Future<User> applyAsTasker(TaskerApplication application) async => _user(
    await _api.send('PUT', '/me/application', {
      'contactPhone': application.contactPhone,
      'days': [for (final day in application.days) day.name],
      'fromTime': application.fromTime,
      'toTime': application.toTime,
      'categories': [for (final c in application.categories) c.name],
      'areas': application.areas,
      'notes': application.notes,
    }),
  );
}
