import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'package:travel_mate/features/auth/presentation/screens/login_screen.dart';
import 'package:travel_mate/features/auth/presentation/screens/signup_screen.dart';

import 'support/fake_auth.dart';

class RecordingAuth extends FakeAuth {
  String? submittedEmail, submittedPassword, submittedName;
  int googleCalls = 0;
  @override
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    submittedEmail = email;
    submittedPassword = password;
    return user = UserModel(uid: 'test', email: email);
  }

  @override
  Future<UserModel> createUserWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    submittedEmail = email;
    submittedPassword = password;
    submittedName = displayName;
    return user = UserModel(
      uid: 'test',
      email: email,
      displayName: displayName,
    );
  }

  @override
  Future<UserModel?> signInWithGoogle() async {
    googleCalls++;
    return null;
  }
}

void main() {
  for (final width in [320.0, 800.0, 1440.0]) {
    for (final register in [false, true]) {
      testWidgets('${register ? 'Register' : 'Login'} layout fits $width', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())],
            child: MaterialApp(
              home: register ? const SignUpScreen() : const LoginScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(register ? 'Create an account' : 'Welcome back'),
          findsOneWidget,
        );
        expect(find.byType(TextFormField), findsNWidgets(register ? 4 : 2));
        final button = find.text(register ? 'Create account' : 'Sign in');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
  testWidgets('Login form and Google button use the existing auth notifier', (
    tester,
  ) async {
    final auth = RecordingAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'tirth@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Secret12');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(auth.submittedEmail, 'tirth@example.com');
    expect(auth.submittedPassword, 'Secret12');
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(auth.googleCalls, 1);
  });
  testWidgets(
    'Registration submits name, email and password through the existing notifier',
    (tester) async {
      final auth = RecordingAuth();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
          child: const MaterialApp(home: SignUpScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final inputs = find.byType(TextFormField);
      await tester.enterText(inputs.at(0), 'Tirth Nagar');
      await tester.enterText(inputs.at(1), 'tirth@example.com');
      await tester.enterText(inputs.at(2), 'Secret12');
      await tester.enterText(inputs.at(3), 'Secret12');
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(auth.submittedName, 'Tirth Nagar');
      expect(auth.submittedEmail, 'tirth@example.com');
      expect(auth.submittedPassword, 'Secret12');
    },
  );
}
