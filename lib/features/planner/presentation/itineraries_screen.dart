import '../../../core/router/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend_widgets.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../travel/domain/travel_preferences.dart';
import '../data/planner_repository.dart';
import '../domain/itinerary_model.dart';
import 'itinerary_editor_screen.dart';
import 'trip_overview_screen.dart';
import '../../../core/widgets/travel_ui.dart';

class ItinerariesScreen extends ConsumerStatefulWidget {
  const ItinerariesScreen({super.key});
  @override
  ConsumerState<ItinerariesScreen> createState() => _ItinerariesScreenState();
}

class _ItinerariesScreenState extends ConsumerState<ItinerariesScreen> {
  String filter = 'All';
  String query = '';
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  final deleting = <String>{};
  void edit([Itinerary? trip]) =>
      pushAppScreen<void>(context, ItineraryEditorScreen(tripId: trip?.id));
  Future<void> remove(Itinerary trip) async {
    if (deleting.contains(trip.id)) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete itinerary?'),
        content: Text('${trip.title} and its stops will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep trip'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    setState(() => deleting.add(trip.id));
    await runAction(
      context,
      () => ref.read(plannerRepositoryProvider).delete(uid, trip),
      success: 'Itinerary deleted.',
    );
    if (mounted) setState(() => deleting.remove(trip.id));
  }

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(itinerariesProvider);
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('My Trips')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => edit(),
        elevation: 2,
        highlightElevation: 3,
        extendedPadding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Plan a trip'),
      ),
      body: trips.when(
        loading: () => const Center(child: BackendStatus()),
        error: (e, stack) => Center(
          child: BackendStatus(
            error: e,
            onRetry: () => ref.invalidate(itinerariesProvider),
          ),
        ),
        data: (all) {
          final visible = all
              .where(
                (t) => switch (filter) {
                  'Upcoming' =>
                    t.status == 'planned' && !t.endDate.isBefore(today),
                  'Completed' => t.status == 'completed',
                  _ => true,
                },
              )
              .where(
                (t) => '${t.title} ${t.destination} ${t.travelStyle}'
                    .toLowerCase()
                    .contains(query.toLowerCase().trim()),
              )
              .toList();
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                children: [
                  Text(
                    'Your time. Your places. Your budget.',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create your own schedule or customize a ready-made package from Explore.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Search your trips',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _search.clear();
                                setState(() => query = '');
                              },
                            ),
                    ),
                    onChanged: (value) => setState(() => query = value),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: ['All', 'Upcoming', 'Completed']
                        .map(
                          (s) => ChoiceChip(
                            label: Text(s),
                            selected: filter == s,
                            onSelected: (_) => setState(() => filter = s),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  if (visible.isEmpty)
                    EmptyTravelState(
                      icon: Icons.route_outlined,
                      title: 'Your next adventure starts here',
                      message:
                          'Create a trip or change your filters to find an existing plan.',
                      action: 'Plan a trip',
                      onAction: () => edit(),
                    ),
                  for (final trip in visible)
                    Card(
                      child: InkWell(
                        onTap: deleting.contains(trip.id)
                            ? null
                            : () => pushAppScreen<void>(
                                context,
                                TripOverviewScreen(tripId: trip.id),
                              ),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      trip.title,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                  ),
                                  if (deleting.contains(trip.id))
                                    const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  else
                                    PopupMenuButton<String>(
                                      onSelected: (s) {
                                        if (s == 'edit') {
                                          edit(trip);
                                        } else {
                                          remove(trip);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit itinerary'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete itinerary'),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                              Text(trip.destination),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Chip(
                                    label: Text(
                                      '${shortDate(trip.startDate)} → ${shortDate(trip.endDate)}',
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      '${trip.dayCount} days • ${trip.travelers} travelers',
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      '${trip.savedStopCount} stops • ${trip.status}',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Estimate: ${money(trip.totalEstimate, trip.currency)}',
                              ),
                              Text(
                                'Group budget: ${money(trip.budget, trip.currency)}',
                              ),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: trip.budget > 0
                                    ? (trip.totalEstimate / trip.budget).clamp(
                                        0.0,
                                        1.0,
                                      )
                                    : 0,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              if (trip.budgetRemaining < 0)
                                Text(
                                  'Over budget by ${money(-trip.budgetRemaining, trip.currency)}',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
