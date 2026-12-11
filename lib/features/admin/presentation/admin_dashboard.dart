import 'package:flutter/material.dart';
import 'admin_booking_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/backend/backend_widgets.dart';
import '../data/admin_repository.dart';
import '../domain/admin_work.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({
    super.key,
    required this.onSection,
    required this.onAdd,
  });
  final void Function(int section, String filter) onSection;
  final void Function(String section) onAdd;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destinations = ref.watch(adminRecordsProvider('destinations'));
    final packages = ref.watch(adminRecordsProvider('packages'));
    final bookings = ref.watch(adminRecordsProvider('bookings'));
    final users = ref.watch(adminRecordsProvider('users'));
    final activity = ref.watch(adminRecordsProvider('activity'));
    final scheme = Theme.of(context).colorScheme;
    final pending = bookings.hasValue
        ? pendingAdminBookings(bookings.requireValue)
        : <AdminRecord>[];
    final inactivePlaces = destinations.valueOrNull
        ?.where((r) => r.data['active'] != true)
        .length;
    final inactivePackages = packages.valueOrNull
        ?.where((r) => r.data['active'] != true)
        .length;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0C3F83), Color(0xFF09274E)],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'TRAVELMATE OPERATIONS',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Your admin work',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                bookings.isLoading
                    ? 'Loading your review queue…'
                    : bookings.hasError
                    ? 'Your review queue could not load. Retry it below.'
                    : pending.isEmpty
                    ? 'Your booking review queue is clear. Keep the catalogue ready for the next journey.'
                    : '${pending.length} booking ${pending.length == 1 ? 'request needs' : 'requests need'} your review. Start with the earliest departure.',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF123B70),
                    ),
                    onPressed: () => onSection(3, 'requested'),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Review bookings'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    onPressed: () => onAdd('destinations'),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('Add destination'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    onPressed: () => onAdd('packages'),
                    icon: const Icon(Icons.add_box_outlined),
                    label: const Text('Add package'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 700 ? 4 : 2;
            final width = (box.maxWidth - 12 * (columns - 1)) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _Metric(
                  width: width,
                  label: 'Awaiting review',
                  icon: Icons.pending_actions,
                  source: bookings,
                  count: (r) => pendingAdminBookings(r).length,
                  onTap: () => onSection(3, 'requested'),
                  accent: scheme.primary,
                ),
                _Metric(
                  width: width,
                  label: 'Published places',
                  icon: Icons.explore_outlined,
                  source: destinations,
                  count: (r) => r.where((d) => d.data['active'] == true).length,
                  onTap: () => onSection(1, 'published'),
                  accent: scheme.tertiary,
                ),
                _Metric(
                  width: width,
                  label: 'Live packages',
                  icon: Icons.luggage_outlined,
                  source: packages,
                  count: (r) => r.where((d) => d.data['active'] == true).length,
                  onTap: () => onSection(2, 'published'),
                  accent: scheme.secondary,
                ),
                _Metric(
                  width: width,
                  label: 'User profiles',
                  icon: Icons.people_outline,
                  source: users,
                  count: (r) => r.length,
                  onTap: () => onSection(4, 'All'),
                  accent: scheme.primary,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(
                'Needs your attention',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () => onSection(3, 'requested'),
              child: const Text('View queue'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        bookings.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => BackendStatus(
            error: e,
            onRetry: () => ref.invalidate(adminRecordsProvider('bookings')),
          ),
          data: (_) => Card(
            margin: EdgeInsets.zero,
            child: pending.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'No booking requests are waiting for review.',
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (final row in pending.take(5))
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                child: Icon(Icons.receipt_long_outlined),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      row.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${adminDate(row.data['departureDate'])} • ${row.data['travelers'] ?? 1} ${(row.data['travelers'] ?? 1) == 1 ? 'traveler' : 'travelers'}',
                                    ),
                                    Text(
                                      '${row.data['destination'] ?? ''}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (_) =>
                                      AdminBookingReviewDialog(record: row),
                                ),
                                child: const Text('Review'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ),

        const SizedBox(height: 28),
        Text(
          'Catalogue readiness',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              _Readiness(
                title: 'Unpublished destinations',
                value: destinations.hasError
                    ? 'Unavailable'
                    : inactivePlaces?.toString() ?? '…',
                onTap: () => onSection(1, 'inactive'),
              ),
              const Divider(height: 1),
              _Readiness(
                title: 'Unpublished packages',
                value: packages.hasError
                    ? 'Unavailable'
                    : inactivePackages?.toString() ?? '…',
                onTap: () => onSection(2, 'inactive'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Recent admin activity',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Saved changes are recorded automatically.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        activity.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => BackendStatus(
            error: e,
            onRetry: () => ref.invalidate(adminRecordsProvider('activity')),
          ),
          data: (rows) => Card(
            margin: EdgeInsets.zero,
            child: rows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No activity recorded yet. Your next saved change will appear here.',
                    ),
                  )
                : Column(
                    children: [
                      for (final row in rows.take(8))
                        ListTile(
                          leading: const Icon(Icons.history),
                          title: Text(
                            '${adminActivityLabel(row.data['action'] as String? ?? '')} · ${row.title}',
                          ),
                          subtitle: Text(
                            '${adminDate(row.data['createdAt'])} • ${row.data['targetPath'] ?? ''}',
                          ),
                          dense: true,
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Approvals record your review decision. They do not charge money, reserve inventory or issue tickets.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Readiness extends StatelessWidget {
  const _Readiness({
    required this.title,
    required this.value,
    required this.onTap,
  });
  final String title, value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.inventory_2_outlined),
    title: Text(title),
    subtitle: Text('$value listings'),
    trailing: const Icon(Icons.arrow_forward, size: 20),
    onTap: onTap,
  );
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.width,
    required this.label,
    required this.icon,
    required this.source,
    required this.count,
    required this.onTap,
    required this.accent,
  });
  final double width;
  final String label;
  final IconData icon;
  final AsyncValue<List<AdminRecord>> source;
  final int Function(List<AdminRecord>) count;
  final VoidCallback onTap;
  final Color accent;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accent),
              const SizedBox(height: 14),
              Text(
                source.when(
                  data: (r) => '${count(r)}',
                  loading: () => '…',
                  error: (e, s) => '—',
                ),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              if (source.hasError)
                Text(
                  'Unavailable',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
