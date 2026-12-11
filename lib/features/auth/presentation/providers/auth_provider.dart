import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/firebase_auth_repository.dart';
import '../../domain/models/user_model.dart';

final authStateChangesProvider = StreamProvider<UserModel?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);
final currentUserProvider = Provider<UserModel?>((ref) {
  ref.watch(authStateChangesProvider);
  return ref.watch(authRepositoryProvider).currentUser;
});
