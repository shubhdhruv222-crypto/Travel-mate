// lib/features/auth/presentation/providers/auth_state.dart

import '../../domain/models/user_model.dart';

/// Sealed union representing all possible states of an auth operation
/// (login, sign-up, etc.).
sealed class AuthState {
  const AuthState();
}

/// Initial / idle state — no operation in progress.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// An auth operation is in progress.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Auth operation completed successfully.
final class AuthSuccess extends AuthState {
  const AuthSuccess(this.user);
  final UserModel user;
}

/// Auth operation failed with an error [message].
final class AuthError extends AuthState {
  const AuthError(this.message);
  final String message;
}
