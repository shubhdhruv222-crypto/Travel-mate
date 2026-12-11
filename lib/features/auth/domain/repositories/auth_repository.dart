// lib/features/auth/domain/repositories/auth_repository.dart

import '../models/user_model.dart';

/// Abstract contract for authentication operations.
/// The presentation layer depends only on this interface — never on the
/// concrete Firebase implementation.
abstract interface class AuthRepository {
  /// Emits the currently signed-in [UserModel] or `null` when signed out.
  Stream<UserModel?> get authStateChanges;

  /// Returns the currently signed-in user, or `null`.
  UserModel? get currentUser;

  /// Signs in with [email] and [password].
  /// Throws an [AuthException] on failure.
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Creates a new account with [email], [password], and optional [displayName].
  /// Throws an [AuthException] on failure.
  Future<UserModel> createUserWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  });

  Future<UserModel?> signInWithGoogle();

  /// Signs out the current user.
  Future<void> signOut();

  /// Sends a password-reset email to [email].
  Future<void> sendPasswordResetEmail({required String email});
}

// ── Auth Exception ─────────────────────────────────────────────────────────────
/// Domain-level exception wrapping Firebase / network errors.
class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AuthException($code): $message';
}
