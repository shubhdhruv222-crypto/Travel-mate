// lib/features/auth/domain/models/user_model.dart

/// Domain model for an authenticated user.
/// Deliberately decoupled from Firebase's [User] object so the rest of the
/// app never depends on the Firebase SDK directly.
class UserModel {
  const UserModel({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.isEmailVerified = false,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool isEmailVerified;

  String get firstName => displayName?.trim().isNotEmpty == true
      ? displayName!.trim().split(RegExp(r'\s+')).first
      : 'Traveller';

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    bool? isEmailVerified,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          email == other.email &&
          displayName == other.displayName &&
          photoUrl == other.photoUrl &&
          isEmailVerified == other.isEmailVerified;

  @override
  int get hashCode =>
      Object.hash(uid, email, displayName, photoUrl, isEmailVerified);

  @override
  String toString() =>
      'UserModel(uid: $uid, email: $email, displayName: $displayName)';
}
