import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/backend/firebase_providers.dart';
import '../../domain/models/user_model.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) =>
      FirebaseAuthRepository(firebaseAuth: ref.watch(firebaseAuthProvider)),
);

final class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    fb.FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  }) : _auth = firebaseAuth ?? fb.FirebaseAuth.instance,
       _google = googleSignIn ?? GoogleSignIn(scopes: ['email']);
  final fb.FirebaseAuth _auth;
  final GoogleSignIn _google;

  @override
  Stream<UserModel?> get authStateChanges => _auth.userChanges().map(_map);
  @override
  UserModel? get currentUser => _map(_auth.currentUser);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on fb.FirebaseAuthException catch (e) {
      throw _error(e);
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_failed' &&
          (e.message?.contains('ApiException: 10') ?? false)) {
        throw const AuthException(
          'Google sign-in is not configured for this Android app. '
          'Register its SHA-1/SHA-256 in Firebase and download the updated '
          'google-services.json. See FIXES.md.',
        );
      }
      throw const AuthException(
        'Google sign-in could not start. Check your platform OAuth setup '
        'in BACKEND_SETUP.md and try again.',
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Unable to complete authentication. Check your connection and try again.',
      );
    }
  }

  @override
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) => _guard(() async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _require(result.user);
  });
  @override
  Future<UserModel> createUserWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) => _guard(() async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = result.user;
    if (user == null) {
      throw const AuthException('Account creation did not return a user.');
    }
    // A failed name update must not report that an already-created account failed.
    if (displayName != null && displayName.trim().isNotEmpty) {
      try {
        await user.updateDisplayName(displayName.trim());
      } on fb.FirebaseAuthException {
        /* Profile can be edited after login. */
      }
    }
    return _require(_auth.currentUser);
  });
  @override
  Future<UserModel?> signInWithGoogle() => _guard(() async {
    if (kIsWeb) {
      final provider = fb.GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});
      try {
        return _require((await _auth.signInWithPopup(provider)).user);
      } on fb.FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          return null;
        }
        rethrow;
      }
    }
    final account = await _google.signIn();
    if (account == null) return null;
    final tokens = await account.authentication;
    final credential = fb.GoogleAuthProvider.credential(
      idToken: tokens.idToken,
      accessToken: tokens.accessToken,
    );
    return _require((await _auth.signInWithCredential(credential)).user);
  });
  @override
  Future<void> signOut() => _guard(() async {
    await _auth.signOut();
    if (!kIsWeb) {
      try {
        await _google.signOut();
      } catch (_) {
        /* Firebase session is already signed out. */
      }
    }
  });
  @override
  Future<void> sendPasswordResetEmail({required String email}) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));
  UserModel? _map(fb.User? user) => user == null
      ? null
      : UserModel(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName,
          photoUrl: user.photoURL,
          isEmailVerified: user.emailVerified,
        );
  UserModel _require(fb.User? user) =>
      _map(user) ??
      (throw const AuthException('No authenticated user was returned.'));
  AuthException _error(fb.FirebaseAuthException e) =>
      AuthException(switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Invalid email or password.',
        'email-already-in-use' =>
          'This email already has an account. Sign in or reset your password.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-email' => 'Enter a valid email address.',
        'user-disabled' => 'This account has been disabled.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'network-request-failed' =>
          'Check your internet connection and try again.',
        'operation-not-allowed' =>
          'Enable this sign-in provider in Firebase Authentication.',
        'account-exists-with-different-credential' =>
          'Sign in using the original method for this email.',
        'popup-blocked' => 'Allow the Google sign-in popup in your browser.',
        'unauthorized-domain' =>
          'Add this domain to Firebase Authentication authorized domains.',
        _ => 'Authentication could not be completed. Please try again.',
      }, code: e.code);
}
