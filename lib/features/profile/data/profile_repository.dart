import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/firebase_providers.dart';
import '../../auth/domain/models/user_model.dart';
import '../../auth/presentation/providers/auth_provider.dart';

class UserProfile {
  const UserProfile({
    required this.displayName,
    this.phone = '',
    this.city = '',
  });
  final String displayName, phone, city;
  factory UserProfile.fromData(Map<String, dynamic> d) => UserProfile(
    displayName: d['displayName'] as String? ?? 'Traveller',
    phone: d['phone'] as String? ?? '',
    city: d['city'] as String? ?? '',
  );
  String get firstName => displayName.trim().split(RegExp(r'\s+')).first;
}

class ProfileRepository {
  ProfileRepository(this.db);
  final FirebaseFirestore db;
  Stream<UserProfile> watch(UserModel user) async* {
    final doc = db.collection('users').doc(user.uid);
    // Existing profiles are preserved; two initial listeners cannot overwrite edits.
    await db.runTransaction((tx) async {
      final snapshot = await tx.get(doc);
      if (!snapshot.exists) {
        tx.set(doc, {
          'displayName': user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : 'Traveller',
          'phone': '',
          'city': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
    yield* doc.snapshots().map((s) => UserProfile.fromData(s.data() ?? {}));
  }

  Future<void> update(
    String uid, {
    required String name,
    required String phone,
    required String city,
  }) {
    if (name.trim().length < 2 ||
        name.trim().length > 80 ||
        phone.trim().length > 30 ||
        city.trim().length > 100) {
      throw StateError('Check the name, phone number and city lengths.');
    }
    return db.collection('users').doc(uid).update({
      'displayName': name.trim(),
      'phone': phone.trim(),
      'city': city.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(firestoreProvider)),
);
final profileProvider = StreamProvider.autoDispose<UserProfile?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user == null
      ? Stream.value(null)
      : ref.watch(profileRepositoryProvider).watch(user);
});
