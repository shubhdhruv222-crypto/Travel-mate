import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/firebase_auth_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/models/user_model.dart';
import 'auth_state.dart';

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  bool _disposed = false;
  AuthRepository get _repository => ref.read(authRepositoryProvider);
  @override
  AuthState build() {
    ref.onDispose(() => _disposed = true);
    return const AuthInitial();
  }

  Future<void> _authenticate(Future<UserModel?> Function() action) async {
    if (state is AuthLoading) return;
    state = const AuthLoading();
    try {
      final user = await action();
      if (!_disposed) {
        state = user == null ? const AuthInitial() : AuthSuccess(user);
      }
    } on AuthException catch (e) {
      if (!_disposed) state = AuthError(e.message);
    } catch (_) {
      if (!_disposed) {
        state = const AuthError('Unable to sign in. Please try again.');
      }
    }
  }

  Future<void> login({required String email, required String password}) =>
      _authenticate(
        () => _repository.signInWithEmailAndPassword(
          email: email,
          password: password,
        ),
      );
  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) => _authenticate(
    () => _repository.createUserWithEmailAndPassword(
      email: email,
      password: password,
      displayName: displayName,
    ),
  );
  Future<void> googleLogin() => _authenticate(_repository.signInWithGoogle);
  Future<void> signOut() async {
    if (state is AuthLoading) return;
    state = const AuthLoading();
    try {
      await _repository.signOut();
      if (!_disposed) state = const AuthInitial();
    } on AuthException catch (e) {
      if (!_disposed) state = AuthError(e.message);
    } catch (_) {
      if (!_disposed) {
        state = const AuthError('Unable to sign out. Please try again.');
      }
    }
  }

  void resetError() {
    if (state is AuthError) state = const AuthInitial();
  }
}
