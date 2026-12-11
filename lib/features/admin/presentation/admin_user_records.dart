import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/backend/backend_widgets.dart';
import '../../travel/domain/travel_preferences.dart';
import '../data/admin_repository.dart';
import '../domain/admin_work.dart';
import 'admin_booking_card.dart';
import 'listing_editor.dart';

class AdminUserRecordsScreen extends ConsumerStatefulWidget {
  const AdminUserRecordsScreen({
    super.key,
    required this.user,
    this.initialSection = 'itineraries',
  });
  final AdminRecord user;
  final String initialSection;
  @override
  ConsumerState<AdminUserRecordsScreen> createState() =>
      _AdminUserRecordsScreenState();
}

class _AdminUserRecordsScreenState
    extends ConsumerState<AdminUserRecordsScreen> {
  static const sections = {
    'itineraries': 'Trips',
    'bookings': 'Bookings',
    'wishlist': 'Wishlist',
    'visited': 'Visited places',
  };
  late String section;
  String query = '', status = 'All';
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    section = sections.containsKey(widget.initialSection)
        ? widget.initialSection
        : 'itineraries';
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void select(String value) => setState(() {
    section = value;
    query = '';
    status = 'All';
    search.clear();
  });

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(adminAccessProvider);
    if (access.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (access.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('User records')),
        body: Center(
          child: BackendStatus(
            error: access.error,
            onRetry: () => ref.invalidate(adminAccessProvider),
          ),
        ),
      );
    }
    if (access.valueOrNull != true) {
      return const Scaffold(
        body: Center(child: Text('Admin access required.')),
      );
    }
    final key = (uid: widget.user.id, section: section);
    final records = ref.watch(adminUserRecordsProvider(key));
    final destinations = (section == 'wishlist' || section == 'visited')
        ? ref.watch(adminRecordsProvider('destinations'))
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.user.title),
        actions: [
          IconButton(
            tooltip: 'Refresh user records',
            onPressed: () {
              ref.invalidate(adminUserRecordsProvider(key));
              ref.invalidate(adminRecordsProvider('destinations'));
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manage user records',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      [
                            widget.user.data['email'],
                            widget.user.data['city'],
                            widget.user.data['phone'],
                          ]
                          .where((v) => v != null && v.toString().isNotEmpty)
                          .join(' • '),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: sections.entries
                          .map(
                            (e) => ChoiceChip(
                              label: Text(e.value),
                              selected: section == e.key,
                              showCheckmark: false,
                              onSelected: (_) => select(e.key),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: search,
                      onChanged: (value) =>
                          setState(() => query = value.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Search ${sections[section]!.toLowerCase()}',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.clear),
                                onPressed: () => setState(() {
                                  search.clear();
                                  query = '';
                                }),
                              ),
                      ),
                    ),
                    if (section == 'bookings') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children:
                            const {
                                  'All': 'All',
                                  'requested': 'Awaiting review',
                                  'approved': 'Approved',
                                  'rejected': 'Rejected',
                                  'cancelled': 'Cancelled',
                                }.entries
                                .map(
                                  (e) => ChoiceChip(
                                    label: Text(e.value),
                                    selected: status == e.key,
                                    onSelected: (_) =>
                                        setState(() => status = e.key),
                                  ),
                                )
                                .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: records.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: BackendStatus(
                      error: e,
                      onRetry: () =>
                          ref.invalidate(adminUserRecordsProvider(key)),
                    ),
                  ),
                  data: (rows) {
                    if (destinations?.isLoading == true) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (destinations?.hasError == true) {
                      return Center(
                        child: BackendStatus(
                          error: destinations!.error,
                          onRetry: () => ref.invalidate(
                            adminRecordsProvider('destinations'),
                          ),
                        ),
                      );
                    }
                    final places = {
                      for (final p
                          in destinations?.valueOrNull ?? <AdminRecord>[])
                        p.id: p,
                    };
                    final visible = rows.where((row) {
                      final place = places[row.data['destinationId'] ?? row.id];
                      return (status == 'All' ||
                              row.data['status'] == status) &&
                          '${row.title} ${row.data['destination'] ?? ''} ${row.data['country'] ?? ''} ${place?.title ?? ''} ${place?.data['country'] ?? ''}'
                              .toLowerCase()
                              .contains(query);
                    }).toList();
                    if (visible.isEmpty) {
                      return Center(
                        child: Text(
                          rows.isEmpty
                              ? 'No ${sections[section]!.toLowerCase()} saved yet.'
                              : 'No matching records.',
                        ),
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        Text(
                          '${visible.length} ${sections[section]!.toLowerCase()}',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        for (final row in visible)
                          if (section == 'bookings')
                            AdminBookingCard(
                              key: ValueKey(row.reference.path),
                              record: row,
                              userName: widget.user.title,
                            )
                          else if (section == 'itineraries')
                            trip(row)
                          else
                            placeRecord(
                              row,
                              places[row.data['destinationId'] ?? row.id],
                            ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget placeRecord(AdminRecord saved, AdminRecord? place) {
    final d = saved.data;
    final wishlist = section == 'wishlist';
    final name = wishlist
        ? place?.title ?? 'Saved place unavailable'
        : d['name']?.toString() ?? place?.title ?? 'Visited place';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleLarge),
            if (place != null || d['country'] != null)
              Text('${d['country'] ?? place?.data['country'] ?? ''}'),
            if (place == null)
              const Text(
                'The destination is no longer in the catalogue. This saved record is retained.',
              ),
            if (place != null)
              Chip(
                label: Text(
                  place.data['active'] == true
                      ? 'Published destination'
                      : 'Archived destination',
                ),
              ),
            if (wishlist)
              Text('Saved: ${adminDate(d['createdAt'])}')
            else ...[
              Text('Visited: ${adminDate(d['visitedDate'])}'),
              if (d['rating'] is num)
                Text('Traveler rating: ${d['rating']} / 5'),
              if (d['spent'] is num)
                Text(
                  'Spent: ${money(d['spent'] as num, d['currency'] as String? ?? 'INR')}',
                ),
              if ((d['note']?.toString() ?? '').isNotEmpty)
                Text(d['note'].toString()),
            ],
            if (place != null) ...[
              if (place.data['budgetPerDay'] is num)
                Text(
                  'Daily budget: ${money(place.data['budgetPerDay'] as num, place.data['budgetCurrency'] as String? ?? 'INR')}',
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: Text(place.title),
                        content: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(place.data['country']?.toString() ?? ''),
                              Text(
                                place.data['description']?.toString() ??
                                    'No description available.',
                              ),
                              if (place.data['rating'] != null)
                                Text('Rating: ${place.data['rating']}'),
                              if (place.data['bestSeason'] != null)
                                Text(
                                  'Best season: ${place.data['bestSeason']}',
                                ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('View destination'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<bool>(
                        builder: (_) => ListingEditor(
                          section: 'destinations',
                          record: place,
                        ),
                      ),
                    ),
                    child: const Text('Manage destination'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget trip(AdminRecord row) {
    final d = row.data;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row.title, style: Theme.of(context).textTheme.titleLarge),
            Text(
              '${d['destination'] ?? 'Destination unavailable'} • ${d['dayCount'] ?? '—'} days • ${d['travelers'] ?? '—'} travelers',
            ),
            Text('Starts: ${adminDate(d['startDate'])}'),
            Chip(
              label: Text(d['status'] == 'completed' ? 'Completed' : 'Planned'),
            ),
            if (d['budget'] is num)
              Text(
                'Budget: ${money(d['budget'] as num, d['currency'] as String? ?? 'INR')}',
              ),
            if (d['estimatedTotal'] is num)
              Text(
                'Estimated total: ${money(d['estimatedTotal'] as num, d['currency'] as String? ?? 'INR')}',
              ),
            if (d['travelStyle'] != null)
              Text('Travel style: ${d['travelStyle']}'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AdminTripDetails(record: row),
                ),
              ),
              icon: const Icon(Icons.route_outlined),
              label: const Text('View itinerary'),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminTripDetails extends ConsumerWidget {
  const AdminTripDetails({super.key, required this.record});
  final AdminRecord record;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(adminAccessProvider);
    if (access.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (access.valueOrNull != true) {
      return const Scaffold(
        body: Center(child: Text('Admin access required.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(record.title)),
      body: ref
          .watch(adminTripStopsProvider(record.reference.path))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: BackendStatus(
                error: e,
                onRetry: () => ref.invalidate(
                  adminTripStopsProvider(record.reference.path),
                ),
              ),
            ),
            data: (stops) => stops.isEmpty
                ? const Center(child: Text('No itinerary stops saved yet.'))
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: stops.map((s) {
                      final d = s.data;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Day ${d['day'] ?? 1} • ${d['name'] ?? 'Stop'}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (d['location'] != null)
                                Text(d['location'].toString()),
                              if (d['startMinutes'] is num)
                                Text(
                                  'Starts at ${clockTime((d['startMinutes'] as num).toInt())} • ${d['durationMinutes'] ?? 0} minutes',
                                ),
                              if (d['costPerPerson'] is num)
                                Text(
                                  'Per person: ${money(d['costPerPerson'] as num, record.data['currency'] as String? ?? 'INR')}',
                                ),
                              if ((d['note']?.toString() ?? '').isNotEmpty)
                                Text(d['note'].toString()),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
    );
  }
}
