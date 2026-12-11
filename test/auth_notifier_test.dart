import 'dart:async';

import 'support/fake_auth.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'package:travel_mate/features/auth/presentation/providers/auth_notifier.dart';
import 'package:travel_mate/features/auth/presentation/providers/auth_state.dart';

void main() {
  late FakeAuth fake;
  late ProviderContainer container;
  setUp(() {
    fake = FakeAuth();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(fake)],
    );
  });
  tearDown(() => container.dispose());
  test('authentication failures become actionable UI errors', () async {
    await container
        .read(authNotifierProvider.notifier)
        .login(email: 'a@example.com', password: 'wrong');
    expect(container.read(authNotifierProvider), isA<AuthError>());
    expect(
      (container.read(authNotifierProvider) as AuthError).message,
      'Invalid email or password.',
    );
  });
  test('duplicate submits do not create concurrent login requests', () async {
    fake.pending = Completer<UserModel>();
    final controller = container.read(authNotifierProvider.notifier);
    final first = controller.login(
      email: 'a@example.com',
      password: 'Secret12',
    );
    await controller.login(email: 'a@example.com', password: 'Secret12');
    expect(fake.loginCalls, 1);
    fake.pending!.complete(const UserModel(uid: 'u1', email: 'a@example.com'));
    await first;
    expect(container.read(authNotifierProvider), isA<AuthSuccess>());
  });
  test(
    'cancelled Google picker returns to idle without a fake success',
    () async {
      await container.read(authNotifierProvider.notifier).googleLogin();
      expect(container.read(authNotifierProvider), isA<AuthInitial>());
      expect(fake.currentUser, isNull);
    },
  );
  test('failed logout preserves the session and exposes the error', () async {
    fake.user = const UserModel(uid: 'u1', email: 'a@example.com');
    fake.failLogout = true;
    await container.read(authNotifierProvider.notifier).signOut();
    expect(container.read(authNotifierProvider), isA<AuthError>());
    expect(fake.currentUser, isNotNull);
  });
}
