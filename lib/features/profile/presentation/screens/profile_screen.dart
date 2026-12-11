import '../../../../core/router/app_navigation.dart';
import 'package:go_router/go_router.dart';
import '../../../admin/data/admin_repository.dart';
// lib/features/profile/presentation/screens/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/theme_provider.dart';
import '../widgets/editable_profile_avatar.dart';
import '../../../../core/widgets/travel_ui.dart';
import '../../../bookings/presentation/screens/bookings_screen.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/auth_state.dart';
import '../../../../core/backend/backend_widgets.dart';
import '../../../travel/data/travel_repository.dart';
import '../../../travel/data/visited_repository.dart';
import '../../../travel/presentation/visited_places_screen.dart';
import '../../../planner/presentation/itineraries_screen.dart';
import '../../../explore/presentation/screens/explore_screen.dart';
import '../../data/profile_repository.dart';
import '../widgets/edit_profile_dialog.dart';

/// Profile screen with user info display and sign-out action.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profileState = ref.watch(profileProvider);
    final profile = profileState.valueOrNull;
    final displayName =
        profile?.displayName ?? user?.displayName ?? 'Traveller';
    final initial = displayName.trim().isEmpty
        ? 'T'
        : displayName.trim()[0].toUpperCase();
    final bookings = ref.watch(bookingsProvider);
    final favorites = ref.watch(wishlistProvider);
    final active = bookings.valueOrNull
        ?.where((b) => b.status == 'requested' || b.status == 'approved')
        .toList();
    final visits = ref.watch(visitedProvider);
    final countries = visits.valueOrNull?.map((v) => v.country).toSet();
    ref.listen<AuthState>(authNotifierProvider, (_, state) {
      if (state is AuthError) {
        showMessage(context, state.message);
        ref.read(authNotifierProvider.notifier).resetError();
      }
    });
    final busy = ref.watch(authNotifierProvider) is AuthLoading;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Your account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.screenPaddingH,
            vertical: AppSizes.screenPaddingV,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          if (user != null)
                            EditableProfileAvatar(
                              key: ValueKey(user.uid),
                              uid: user.uid,
                              initial: initial,
                              photoUrl: user.photoUrl,
                            ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  user?.email ?? '',
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text('Make every journey yours.'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (profileState.isLoading) const LinearProgressIndicator(),
                  if (profileState.hasError)
                    BackendStatus(
                      error: profileState.error,
                      onRetry: () => ref.invalidate(profileProvider),
                    ),
                  // ── Stats row ─────────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _StatTile(
                        value: bookings.hasError
                            ? '!'
                            : active == null
                            ? '…'
                            : '${active.length}',
                        label: 'Requests',
                      ),
                      const _Divider(),
                      _StatTile(
                        value: visits.hasError
                            ? '!'
                            : countries == null
                            ? '…'
                            : '${countries.length}',
                        label: 'Visited countries',
                      ),
                      const _Divider(),
                      _StatTile(
                        value: favorites.hasError
                            ? '!'
                            : favorites.valueOrNull == null
                            ? '…'
                            : '${favorites.requireValue.length}',
                        label: 'Saved',
                      ),
                    ],
                  ),
                  const SectionTitle(title: 'Your trips & bookings'),
                  Card(
                    child: Column(
                      children: [
                        _ProfileMenuItem(
                          icon: Icons.confirmation_number_outlined,
                          label: 'My bookings',
                          onTap: () => pushAppScreen<void>(
                            context,
                            const BookingsScreen(),
                          ),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.favorite_border_rounded,
                          label: 'Wishlist',
                          onTap: () => pushAppScreen<void>(
                            context,
                            const ExploreScreen(wishlistOnly: true),
                          ),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.route,
                          label: 'My itineraries',
                          onTap: () => pushAppScreen<void>(
                            context,
                            const ItinerariesScreen(),
                          ),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.beenhere_outlined,
                          label: 'Visited places',
                          onTap: () => pushAppScreen<void>(
                            context,
                            const VisitedPlacesScreen(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (ref.watch(adminAccessProvider).valueOrNull == true)
                    _ProfileMenuItem(
                      icon: Icons.admin_panel_settings_outlined,
                      label: 'Admin panel',
                      onTap: () => context.push('/admin'),
                    ),
                  const SectionTitle(title: 'Settings'),
                  // ── Menu items ───────────────────────────────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Appearance',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Choose your look. System follows your device.',
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ThemeMode.values
                                .map(
                                  (mode) => ChoiceChip(
                                    avatar: Icon(switch (mode) {
                                      ThemeMode.light =>
                                        Icons.light_mode_outlined,
                                      ThemeMode.dark =>
                                        Icons.dark_mode_outlined,
                                      _ => Icons.brightness_auto_outlined,
                                    }, size: 18),
                                    label: Text(switch (mode) {
                                      ThemeMode.light => 'Light',
                                      ThemeMode.dark => 'Dark',
                                      _ => 'System',
                                    }),
                                    selected:
                                        ref.watch(themeModeProvider) == mode,
                                    onSelected: (_) async {
                                      try {
                                        await ref
                                            .read(themeModeProvider.notifier)
                                            .select(mode);
                                      } catch (_) {
                                        if (context.mounted) {
                                          showMessage(
                                            context,
                                            'Could not save your appearance. Please try again.',
                                          );
                                        }
                                      }
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ProfileMenuItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Edit Profile',
                    onTap: () {
                      if (user != null && profile != null) {
                        showDialog<void>(
                          context: context,
                          builder: (_) => EditProfileDialog(
                            uid: user.uid,
                            profile: profile,
                          ),
                        );
                      } else {
                        showMessage(
                          context,
                          'Wait for your profile to load, or retry the profile error.',
                        );
                      }
                    },
                  ),
                  _ProfileMenuItem(
                    icon: Icons.notifications_outlined,
                    label: 'Booking Updates',
                    onTap: () => _info(
                      context,
                      'Booking Updates',
                      bookings.hasError
                          ? backendMessage(bookings.error!)
                          : bookings.valueOrNull == null
                          ? 'Loading booking requests. Please try again.'
                          : bookings.requireValue.isEmpty
                          ? 'You have no booking updates yet.'
                          : bookings.requireValue
                                .map((b) => '${b.title}: ${b.status}')
                                .join('\n'),
                    ),
                  ),
                  const SectionTitle(title: 'Help & information'),
                  _ProfileMenuItem(
                    icon: Icons.help_outline_rounded,
                    label: 'Help & Support',
                    onTap: () => _info(
                      context,
                      'TravelMate Help',
                      'Use Explore to filter places and packages. Open a place to save it, record a visit or start a trip. Use My Trips to choose dates, travelers, budget and timed activities. Packages include day plans you can customize. My Bookings keeps booking requests. Sample prices are estimates; no tickets or payments are processed.',
                    ),
                  ),
                  _ProfileMenuItem(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy Information',
                    onTap: () => _info(
                      context,
                      'Your Data',
                      'Firebase Authentication manages your login. Your profile, wishlist, booking requests, itineraries and visit notes are stored in Firestore. Each signed-in user can access their own records. You can delete itineraries and visit records in the app. Contact the project owner for account deletion.',
                    ),
                  ),
                  const SizedBox(height: AppSizes.md),
                  const Divider(),
                  const SizedBox(height: AppSizes.md),
                  // ── Sign out ─────────────────────────────────────────────────
                  _ProfileMenuItem(
                    icon: Icons.logout_rounded,
                    label: busy ? 'Signing Out…' : 'Sign Out',
                    iconColor: Theme.of(context).colorScheme.error,
                    textColor: Theme.of(context).colorScheme.error,
                    onTap: () async {
                      if (!busy) {
                        await ref.read(authNotifierProvider.notifier).signOut();
                      }
                    },
                  ),
                  const SizedBox(height: AppSizes.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _info(BuildContext context, String title, String content) {
  showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(content)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

// ── Sub-widgets ────────────────────────────────────────────────────────────────
class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSizes.xxs),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: 1,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  const _ProfileMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.textColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (iconColor ?? Theme.of(context).colorScheme.primary)
              .withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        ),
        child: Icon(
          icon,
          color: iconColor ?? Theme.of(context).colorScheme.primary,
          size: AppSizes.iconSm,
        ),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: textColor ?? Theme.of(context).colorScheme.onSurface,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }
}
