import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/backend/backend_widgets.dart';
import '../../travel/domain/travel_preferences.dart';
import '../data/admin_repository.dart';
import '../domain/admin_work.dart';

class AdminBookingCard extends ConsumerStatefulWidget {
  const AdminBookingCard({super.key, required this.record, this.userName});
  final AdminRecord record;
  final String? userName;
  @override
  ConsumerState<AdminBookingCard> createState() => _AdminBookingCardState();
}

class _AdminBookingCardState extends ConsumerState<AdminBookingCard> {
  bool busy = false;
  Future<void> review(String status, String verb) async {
    final booking = widget.record;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text('$verb booking?'),
        content: Text(
          '${booking.title}\nDeparture: ${adminDate(booking.data['departureDate'])}\n\nThis records your review decision. Payments and supplier reservations are handled separately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Confirm $verb'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() => busy = true);
    await runAction(
      context,
      () => ref.read(adminRepositoryProvider).reviewBooking(booking, status),
      success: 'Booking $status.',
    );
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.record.data;
    final rawStatus = d['status']?.toString() ?? '';
    final status = rawStatus.isEmpty ? 'unknown' : rawStatus;
    final users = widget.userName == null
        ? ref.watch(adminRecordsProvider('users')).valueOrNull
        : null;
    final uid = widget.record.reference.parent.parent?.id;
    final names = users?.where((u) => u.id == uid);
    final owner =
        widget.userName ??
        (names != null && names.isNotEmpty
            ? names.first.title
            : 'User profile unavailable');
    final allowed = ref.watch(adminAccessProvider).valueOrNull == true;
    final enabled = allowed && !busy;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.record.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(owner),
            const SizedBox(height: 8),
            Text(
              '${d['destination'] ?? 'Destination unavailable'} • ${d['travelers'] ?? '—'} travelers',
            ),
            Text('Departure: ${adminDate(d['departureDate'])}'),
            if (d['totalPrice'] is num)
              Text(
                'Booking estimate: ${money(d['totalPrice'] as num, d['currency'] as String? ?? 'INR')}',
              ),
            Chip(
              label: Text(
                status == 'requested'
                    ? 'Awaiting review'
                    : '${status[0].toUpperCase()}${status.substring(1)}',
              ),
            ),
            Text(switch (status) {
              'requested' =>
                'Review the request, then approve, reject or cancel it.',
              'approved' =>
                'Approved. You can cancel this request if plans change.',
              'rejected' =>
                'This request was rejected. The traveler can submit a new request.',
              'cancelled' =>
                'This request is cancelled. Its history is retained.',
              _ =>
                'This booking has an unsupported status. No changes are available.',
            }),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (status == 'requested') ...[
                  FilledButton.icon(
                    onPressed: enabled
                        ? () => review('approved', 'Approve')
                        : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Approve request'),
                  ),
                  OutlinedButton.icon(
                    onPressed: enabled
                        ? () => review('rejected', 'Reject')
                        : null,
                    icon: const Icon(Icons.close),
                    label: const Text('Reject request'),
                  ),
                ],
                if (['requested', 'approved'].contains(status))
                  TextButton(
                    onPressed: enabled
                        ? () => review('cancelled', 'Cancel')
                        : null,
                    child: const Text('Cancel request'),
                  ),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Request details'),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    'Booking ID: ${widget.record.id}\nUser ID: $uid\nCreated: ${adminDate(d['createdAt'])}\nUpdated: ${adminDate(d['updatedAt'])}',
                  ),
                ),
              ],
            ),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

/// The dashboard keeps the open request synchronized with booking updates.
class AdminBookingReviewDialog extends ConsumerWidget {
  const AdminBookingReviewDialog({super.key, required this.record});
  final AdminRecord record;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = ref.watch(adminAccessProvider);
    return AlertDialog(
      title: const Text('Review booking'),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: allowed.isLoading
              ? const Center(child: CircularProgressIndicator())
              : allowed.hasError
              ? BackendStatus(
                  error: allowed.error,
                  onRetry: () => ref.invalidate(adminAccessProvider),
                )
              : allowed.valueOrNull != true
              ? const Text('Admin access required.')
              : ref
                    .watch(adminRecordsProvider('bookings'))
                    .when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => BackendStatus(
                        error: e,
                        onRetry: () =>
                            ref.invalidate(adminRecordsProvider('bookings')),
                      ),
                      data: (rows) {
                        final matches = rows.where(
                          (r) => r.reference.path == record.reference.path,
                        );
                        return matches.isEmpty
                            ? const Text('This booking is no longer available.')
                            : AdminBookingCard(
                                key: ValueKey(record.reference.path),
                                record: matches.first,
                              );
                      },
                    ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
