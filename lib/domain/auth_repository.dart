import 'place.dart';
import 'tasker_application.dart';
import 'user.dart';

/// The signed-in account. Methods throw `Failure` for expected errors.
abstract interface class AuthRepository {
  /// Fires when the server no longer accepts the saved session.
  Stream<void> get sessionExpired;

  /// The user of the saved session, or null when signed out.
  Future<User?> restore();

  Future<void> requestOtp(String phone);

  Future<User> register({
    required String name,
    required String phone,
    required String password,
    required String otp,
  });

  Future<User> login(String phone, String password);

  Future<void> logout();

  Future<User> fetchMe();

  Future<User> updateName(String name);

  Future<void> changePassword(String current, String next);

  Future<void> deleteAccount(String password);

  /// A first application, or a new one after a rejection.
  Future<User> applyAsTasker(TaskerApplication application, IdPhotos photos);

  /// An approved tasker's changes; they apply at once.
  Future<User> updateWork(TaskerApplication work);

  Future<void> sendLocation(GeoPoint point);

  /// Lets the server send push notifications to this phone, in [language].
  Future<void> registerDevice(String address, String language);
}
