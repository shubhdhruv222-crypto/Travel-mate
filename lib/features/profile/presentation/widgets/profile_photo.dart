import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/travel_ui.dart';
import '../../data/profile_photo_repository.dart';

/// Both Home and Profile observe this same account-scoped photo provider.
class ProfilePhoto extends ConsumerWidget {
  const ProfilePhoto({
    super.key,
    this.uid,
    this.photoUrl,
    required this.initial,
    this.size = 88,
  });
  final String? uid, photoUrl;
  final String initial;
  final double size;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = uid == null
        ? null
        : ref.watch(profilePhotoProvider(uid!)).valueOrNull;
    final fallback = Center(
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * .32,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: bytes != null
              ? Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                )
              : photoUrl?.isNotEmpty == true
              ? TravelImage(url: photoUrl!, width: size, height: size)
              : fallback,
        ),
      ),
    );
  }
}
