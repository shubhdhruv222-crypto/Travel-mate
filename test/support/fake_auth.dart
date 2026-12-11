import 'dart:async';

import 'package:travel_mate/features/auth/domain/repositories/auth_repository.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';

class FakeAuth implements AuthRepository {
  UserModel? user;
  Completer<UserModel>? pending;
  bool failLogout = false;
  int loginCalls = 0;
  @override
  UserModel? get currentUser => user;
  @override
  Stream<UserModel?> get authStateChanges => Stream.value(user);
  @override
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    if (pending != null) return user = await pending!.future;
    throw const AuthException('Invalid email or password.');
  }

  @override
  Future<UserModel> createUserWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async =>
      user = UserModel(uid: 'u1', email: email, displayName: displayName);
  @override
  Future<UserModel?> signInWithGoogle() async => null;
  @override
  Future<void> signOut() async {
    if (failLogout) throw const AuthException('Sign out failed.');
    user = null;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}
}
