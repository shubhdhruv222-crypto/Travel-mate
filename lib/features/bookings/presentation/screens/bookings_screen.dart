import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/backend/backend_widgets.dart';
import '../../../../core/widgets/travel_ui.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../travel/data/travel_repository.dart';
import '../../../travel/domain/travel_preferences.dart';

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});
  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  final Set<String> cancelling = {};
  Future<void> cancel(BookingModel booking) async {
    if (cancelling.contains(booking.id)) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cancel booking request?'),
        content: Text(booking.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep request'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    setState(() => cancelling.add(booking.id));
    await runAction(
      context,
      () => ref.read(travelRepositoryProvider).cancelBooking(uid, booking.id),
      success: 'Request cancelled.',
    );
    if (mounted) setState(() => cancelling.remove(booking.id));
  }

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(bookingsProvider);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('My Bookings')),
      body: bookings.when(
        loading: () => const Center(child: BackendStatus()),
        error: (e, stack) => Center(
          child: BackendStatus(
            error: e,
            onRetry: () => ref.invalidate(bookingsProvider),
          ),
        ),
        data: (items) => items.isEmpty
            ? const Center(
                child: EmptyTravelState(
                  icon: Icons.luggage_outlined,
                  title: 'Your journey starts with a plan',
                  message:
                      'Explore a package to create your first booking request.',
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: items.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'All your travel plans, together',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${items.length} booking requests',
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      final b = items[index - 1];
                      return BookingRequestCard(
                        booking: b,
                        cancelling: cancelling.contains(b.id),
                        onCancel: () => cancel(b),
                      );
                    },
                  ),
                ),
              ),
      ),
    );
  }
}

/// Presentation only: cancellation availability matches the existing screen.
class BookingRequestCard extends StatelessWidget {
  const BookingRequestCard({
    super.key,
    required this.booking,
    required this.cancelling,
    required this.onCancel,
  });
  final BookingModel booking;
  final bool cancelling;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final scheme = Theme.of(context).colorScheme;
    final cancelled = b.status == 'cancelled';
    final statusColor = b.status == 'rejected'
        ? scheme.error
        : cancelled
        ? scheme.onSurfaceVariant
        : scheme.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.confirmation_number_outlined, color: scheme.primary),
                Text(
                  'BOOKING REQUEST',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                Chip(
                  avatar: Icon(
                    switch (b.status) {
                      'approved' => Icons.check_circle_outline,
                      'rejected' || 'cancelled' => Icons.cancel_outlined,
                      _ => Icons.schedule,
                    },
                    size: 18,
                    color: statusColor,
                  ),
                  label: Text(switch (b.status) {
                    'requested' => 'Awaiting review',
                    'approved' => 'Request approved',
                    'rejected' => 'Request declined',
                    'cancelled' => 'Cancelled',
                    _ => b.status,
                  }, style: TextStyle(color: statusColor)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(b.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              b.destination,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                InfoPill(
                  icon: Icons.calendar_month_outlined,
                  label: shortDate(b.departure),
                ),
                InfoPill(
                  icon: Icons.people_outline,
                  label: '${b.travelers} travelers',
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Estimated total',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(
              money(b.total, b.currency),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            SelectableText(
              'Reference: ${b.id}',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            if (b.status == 'approved' || b.status == 'rejected') ...[
              const SizedBox(height: 16),
              Text(
                b.status == 'approved'
                    ? 'Your request was approved. No payment or supplier reservation has been made.'
                    : 'Your request was declined. You can explore another package.',
              ),
            ],
            if (b.status == 'requested') ...[
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text(
                    'Awaiting review. No payment or reservation has been made.',
                  ),
                ),
              ),
            ],
            if (b.status == 'requested' &&
                b.departure.isAfter(DateTime.now())) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: cancelling ? null : onCancel,
                icon: cancelling
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.close_rounded, size: 18),
                label: Text(cancelling ? 'Cancelling…' : 'Cancel request'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
