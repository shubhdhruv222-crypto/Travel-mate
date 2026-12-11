import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../features/auth/domain/repositories/auth_repository.dart';

String backendMessage(Object error) {
  if (error is AuthException) {
    return error.message;
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'You do not have access to this item. Try signing in again.',
      'unavailable' || 'network-request-failed' =>
        'Cannot connect. Check your internet connection and retry.',
      'failed-precondition' =>
        'This service is not ready yet. Please try again later.',
      _ => 'Unable to complete this request. Please try again.',
    };
  }
  if (error is FormatException) {
    return 'The travel catalogue contains invalid data. Contact the administrator.';
  }
  if (error is StateError) return error.message.toString();
  return 'Unable to complete this request. Please try again.';
}

void showMessage(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (success != null && context.mounted) showMessage(context, success);
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, backendMessage(e));
    return false;
  }
}

class BackendStatus extends StatelessWidget {
  const BackendStatus({super.key, this.error, this.message, this.onRetry});
  final Object? error;
  final String? message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (error == null && message == null)
          const CircularProgressIndicator()
        else
          Text(message ?? backendMessage(error!), textAlign: TextAlign.center),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
