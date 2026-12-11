import '../../../core/router/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/backend/backend_widgets.dart';
import '../../../core/widgets/travel_ui.dart';
import '../../../core/widgets/destination_gallery.dart';
import '../../travel/data/travel_repository.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../travel/domain/travel_preferences.dart';
import '../data/planner_repository.dart';
import '../domain/itinerary_model.dart';
import 'itinerary_editor_screen.dart';

class TripOverviewScreen extends ConsumerStatefulWidget {
  const TripOverviewScreen({super.key, required this.tripId});
  final String tripId;
  @override
  ConsumerState<TripOverviewScreen> createState() => _TripOverviewScreenState();
}

class _TripOverviewScreenState extends ConsumerState<TripOverviewScreen> {
  Future<Itinerary>? _trip;
  String _query = '';
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final uid = ref.read(currentUserProvider)?.uid;
    _trip = uid == null
        ? Future.error(StateError('Sign in to see your trip.'))
        : ref.read(plannerRepositoryProvider).load(uid, widget.tripId);
  }

  Future<void> _edit() async {
    await pushAppScreen<void>(
      context,
      ItineraryEditorScreen(tripId: widget.tripId),
    );
    if (mounted) setState(_load);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Your journey'),
      actions: [
        IconButton(
          onPressed: _edit,
          tooltip: 'Edit itinerary',
          icon: const Icon(Icons.edit_outlined),
        ),
      ],
    ),
    body: FutureBuilder<Itinerary>(
      future: _trip,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: BackendStatus());
        }
        if (snapshot.hasError) {
          return Center(
            child: BackendStatus(
              error: snapshot.error,
              onRetry: () => setState(_load),
            ),
          );
        }
        final trip = snapshot.requireData;
        final catalogue = ref.watch(destinationsProvider);
        final stopIds = trip.stops.map((stop) => stop.destinationId).toSet();
        final photos = <String>{
          for (final place in catalogue.valueOrNull ?? [])
            if (stopIds.contains(place.id) ||
                place.location.toLowerCase() ==
                    trip.destination.toLowerCase() ||
                place.name.toLowerCase() == trip.destination.toLowerCase())
              ...place.galleryImages,
          for (final package in ref.watch(packagesProvider).valueOrNull ?? [])
            if (package.id == trip.packageId && package.imageUrl.isNotEmpty)
              package.imageUrl,
        }.toList();
        final stops = trip.orderedStops
            .where(
              (s) => '${s.name} ${s.location} ${s.note}'.toLowerCase().contains(
                _query.toLowerCase().trim(),
              ),
            )
            .toList();
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox(
                    height: 280,
                    child: photos.isEmpty
                        ? ColoredBox(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            child: const Center(
                              child: Icon(Icons.landscape_outlined, size: 64),
                            ),
                          )
                        : DestinationGallery(
                            key: ValueKey(photos.join()),
                            images: photos,
                            label: trip.destination,
                          ),
                  ),
                ),
                if (catalogue.hasError)
                  BackendStatus(
                    error: catalogue.error,
                    onRetry: () => ref.invalidate(destinationsProvider),
                  ),
                const SizedBox(height: 24),
                Text(
                  trip.title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(trip.destination),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    InfoPill(
                      icon: Icons.calendar_today_outlined,
                      label:
                          '${shortDate(trip.startDate)} – ${shortDate(trip.endDate)}',
                    ),
                    InfoPill(
                      icon: Icons.people_outline,
                      label: '${trip.travelers} travelers',
                    ),
                    InfoPill(
                      icon: Icons.route_outlined,
                      label: '${trip.dayCount} days • ${trip.status}',
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Budget at a glance',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${money(trip.totalEstimate, trip.currency)} estimated / ${money(trip.budget, trip.currency)} budget',
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: trip.budget > 0
                              ? (trip.totalEstimate / trip.budget).clamp(
                                  0.0,
                                  1.0,
                                )
                              : 0,
                          borderRadius: BorderRadius.circular(8),
                          minHeight: 8,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          trip.budgetRemaining < 0
                              ? '${money(-trip.budgetRemaining, trip.currency)} over budget'
                              : '${money(trip.budgetRemaining, trip.currency)} remaining',
                          style: TextStyle(
                            color: trip.budgetRemaining < 0
                                ? Theme.of(context).colorScheme.error
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Estimates include per-person activities, food and transport for your group.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Day by day',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  decoration: InputDecoration(
                    hintText: 'Find an activity or place',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 20),
                if (_query.trim().isNotEmpty && stops.isEmpty)
                  const EmptyTravelState(
                    icon: Icons.search_off,
                    title: 'No activities found',
                    message: 'Try another place or activity name.',
                  ),
                for (var day = 1; day <= trip.dayCount; day++) ...[
                  if (_query.trim().isEmpty ||
                      stops.any((s) => s.day == day)) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Day $day • ${shortDate(DateTime(trip.startDate.year, trip.startDate.month, trip.startDate.day + day - 1))}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (!stops.any((s) => s.day == day))
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Room for a little adventure'),
                              TextButton(
                                onPressed: _edit,
                                child: const Text('Add an activity'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final stop in stops.where((s) => s.day == day))
                      _TimelineStop(stop: stop, currency: trip.currency),
                  ],
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _edit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Customize this trip'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _TimelineStop extends StatelessWidget {
  const _TimelineStop({required this.stop, required this.currency});
  final TripStop stop;
  final String currency;
  String time(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 24,
          child: Column(
            children: [
              const SizedBox(height: 20),
              Icon(
                Icons.circle,
                size: 12,
                color: Theme.of(context).colorScheme.primary,
              ),
              Expanded(
                child: VerticalDivider(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${time(stop.startMinutes)} – ${time(stop.endMinutes)}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    stop.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (stop.location.isNotEmpty) Text(stop.location),
                  const SizedBox(height: 8),
                  Text(
                    '${stop.durationMinutes} min • ${money(stop.costPerPerson, currency)} per person',
                  ),
                  if (stop.note.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      stop.note,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
