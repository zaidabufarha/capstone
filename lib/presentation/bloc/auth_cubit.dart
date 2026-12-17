import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/auth_repository.dart';
import '../../domain/failure.dart';
import '../../domain/tasker_application.dart';
import '../../domain/user.dart';

sealed class AuthState {
  const AuthState();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// A saved session exists, but the server could not be reached to check it.
final class AuthUnreachable extends AuthState {
  const AuthUnreachable();
}

final class SignedOut extends AuthState {
  const SignedOut();
}

final class SignedIn extends AuthState {
  const SignedIn(this.user);

  final User user;
}

/// Actions return null on success, otherwise the error code to show.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthLoading()) {
    _expired = _repository.sessionExpired.listen(
      (_) => emit(const SignedOut()),
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _expired;

  Future<void> restore() async {
    emit(const AuthLoading());
    try {
      final user = await _repository.restore();
      emit(user == null ? const SignedOut() : SignedIn(user));
    } on Failure {
      emit(const AuthUnreachable());
    }
  }

  Future<String?> requestOtp(String phone) =>
      _attempt(() => _repository.requestOtp(phone));

  Future<String?> register({
    required String name,
    required String phone,
    required String password,
    required String otp,
  }) => _attempt(
    () async => emit(
      SignedIn(
        await _repository.register(
          name: name,
          phone: phone,
          password: password,
          otp: otp,
        ),
      ),
    ),
  );

  Future<String?> login(String phone, String password) => _attempt(
    () async => emit(SignedIn(await _repository.login(phone, password))),
  );

  Future<void> logout() async {
    await _repository.logout();
    emit(const SignedOut());
  }

  /// Picks up changes made elsewhere, such as an admin's approval.
  Future<void> refresh() => _attempt(() async {
    final user = await _repository.fetchMe();
    if (state is SignedIn) emit(SignedIn(user));
  });

  Future<String?> updateName(String name) =>
      _attempt(() async => emit(SignedIn(await _repository.updateName(name))));

  Future<String?> changePassword(String current, String next) =>
      _attempt(() => _repository.changePassword(current, next));

  Future<String?> deleteAccount(String password) => _attempt(() async {
    await _repository.deleteAccount(password);
    emit(const SignedOut());
  });

  Future<String?> applyAsTasker(
    TaskerApplication application,
    IdPhotos photos,
  ) => _attempt(
    () async =>
        emit(SignedIn(await _repository.applyAsTasker(application, photos))),
  );

  Future<String?> updateWork(TaskerApplication work) =>
      _attempt(() async => emit(SignedIn(await _repository.updateWork(work))));

  Future<String?> _attempt(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on Failure catch (failure) {
      return failure.code;
    }
  }

  @override
  Future<void> close() {
    _expired.cancel();
    return super.close();
  }
}
