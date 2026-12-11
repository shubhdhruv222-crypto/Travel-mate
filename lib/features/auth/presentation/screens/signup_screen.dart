// lib/features/auth/presentation/screens/signup_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/router/app_router.dart';
import '../providers/auth_notifier.dart';
import '../providers/auth_state.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_split_layout.dart';

/// Sign-up screen wired to [AuthNotifier] via Riverpod.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(authNotifierProvider.notifier)
        .signUp(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );
  }

  void _handleAuthState(AuthState state) {
    switch (state) {
      case AuthSuccess():
        break;
      case AuthError(:final message):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        ref.read(authNotifierProvider.notifier).resetError();
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authNotifierProvider, (_, state) {
      _handleAuthState(state);
    });

    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState is AuthLoading;

    return AuthSplitLayout(
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthFormHeading(
                title: 'Create an account',
                subtitle: 'Start your next adventure with TravelMate.',
              ),
              // ── Full Name ──────────────────────────────────────────────
              AuthTextField(
                controller: _nameController,
                label: AppStrings.fullName,
                hintText: 'John Doe',
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                prefixIcon: Icons.person_outline_rounded,
                autofillHints: const [AutofillHints.name],
                validator: Validators.displayName,
                onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                enabled: !isLoading,
              ),
              const SizedBox(height: AppSizes.lg),
              // ── Email ──────────────────────────────────────────────────
              AuthTextField(
                controller: _emailController,
                label: AppStrings.email,
                hintText: 'you@example.com',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                prefixIcon: Icons.email_outlined,
                focusNode: _emailFocus,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                enabled: !isLoading,
              ),
              const SizedBox(height: AppSizes.lg),
              // ── Password ───────────────────────────────────────────────
              AuthTextField(
                controller: _passwordController,
                label: AppStrings.password,
                hintText: '••••••••',
                focusNode: _passwordFocus,
                textInputAction: TextInputAction.next,
                obscureText: _obscurePassword,
                prefixIcon: Icons.lock_outline_rounded,
                autofillHints: const [AutofillHints.newPassword],
                validator: Validators.password,
                onFieldSubmitted: (_) => _confirmPasswordFocus.requestFocus(),
                enabled: !isLoading,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    size: AppSizes.iconSm,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              // ── Confirm Password ───────────────────────────────────────
              AuthTextField(
                controller: _confirmPasswordController,
                label: AppStrings.confirmPassword,
                hintText: '••••••••',
                focusNode: _confirmPasswordFocus,
                textInputAction: TextInputAction.done,
                obscureText: _obscureConfirm,
                prefixIcon: Icons.lock_outline_rounded,
                validator: (value) =>
                    Validators.confirmPassword(_passwordController.text)(value),
                onFieldSubmitted: (_) => _submit(),
                enabled: !isLoading,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    size: AppSizes.iconSm,
                  ),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              const SizedBox(height: AppSizes.xxl),
              // ── Password strength hint ─────────────────────────────────
              const _PasswordHintRow(),
              const SizedBox(height: AppSizes.xxl),
              AuthPrimaryButton(
                label: 'Create account',
                loading: isLoading,
                onPressed: isLoading ? null : _submit,
              ),
              const SizedBox(height: 24),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Already have an account?',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(AppRoutes.login);
                              }
                            },
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Password hint row ──────────────────────────────────────────────────────────
class _PasswordHintRow extends StatelessWidget {
  const _PasswordHintRow();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: AppSizes.lg,
      runSpacing: AppSizes.xs,
      children: [
        _HintChip(label: '8+ characters'),
        _HintChip(label: 'Uppercase'),
        _HintChip(label: 'Number'),
      ],
    );
  }
}

class _HintChip extends StatelessWidget {
  const _HintChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.check_circle_outline_rounded,
          size: 14,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
