import '../../../../core/router/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/backend/backend_widgets.dart';
import '../../../../core/widgets/travel_ui.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../explore/presentation/screens/explore_screen.dart';
import '../../../planner/data/planner_repository.dart';
import '../../../planner/presentation/itinerary_editor_screen.dart';
import '../../../profile/data/profile_repository.dart';
import '../../../travel/data/travel_repository.dart';
import '../../../travel/data/visited_repository.dart';
import '../../../travel/domain/discovery.dart';
import '../../../travel/domain/travel_preferences.dart';
import '../../../travel/presentation/destination_details_screen.dart';
import '../../../travel/presentation/recent_places_provider.dart';
import '../../../travel/presentation/travel_actions.dart';
import '../../domain/models/destination_model.dart';
import '../widgets/destination_card.dart';
import '../widgets/home_header.dart';
import '../../../profile/presentation/widgets/profile_photo.dart';
import '../widgets/package_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void explore({String query = '', PlaceCategory? category}) =>
      pushAppScreen<void>(
        context,
        ExploreScreen(initialQuery: query, initialCategory: category),
      );
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);
    final name =
        ref.watch(profileProvider).valueOrNull?.firstName ??
        user?.firstName ??
        'Traveller';
    final catalogue = ref.watch(destinationsProvider);
    final packages = ref.watch(packagesProvider);
    final favorites = ref.watch(wishlistProvider);
    final visits = ref.watch(visitedProvider).valueOrNull ?? [];
    final recent = ref.watch(recentPlacesProvider);
    final trips = ref.watch(itinerariesProvider);
    final places = catalogue.valueOrNull ?? <DestinationModel>[];
    final popular = [...places]
      ..sort((a, b) => b.popularity.compareTo(a.popularity));
    final recommended = discoverPlaces(
      places,
      wishlist: favorites.valueOrNull ?? {},
      visited: visits.map((v) => v.id).toSet(),
    );
    final upcoming = trips.valueOrNull
        ?.where(
          (t) =>
              t.status == 'planned' &&
              !t.endDate.isBefore(DateUtils.dateOnly(DateTime.now())),
        )
        .firstOrNull;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    void tab(int index) => selectAppTab(context, ref, index);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              children: [
                HomeHeader(
                  greeting: greeting,
                  name: name,
                  search: search,
                  onSearch: (value) => explore(query: value),
                  avatar: IconButton(
                    tooltip: 'Open your profile',
                    onPressed: () => tab(4),
                    icon: ProfilePhoto(
                      uid: user?.uid,
                      photoUrl: user?.photoUrl,
                      initial: name.trim().isEmpty
                          ? 'T'
                          : name.trim()[0].toUpperCase(),
                      size: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (places.isNotEmpty)
                  _FeatureDestination(
                    place: popular.first,
                    onTap: () => _open(popular.first, 'featured'),
                  ),
                if (catalogue.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: LinearProgressIndicator(),
                  ),
                if (catalogue.hasError)
                  BackendStatus(
                    error: catalogue.error,
                    onRetry: () => ref.invalidate(destinationsProvider),
                  ),
                if (catalogue.hasValue && places.isEmpty)
                  EmptyTravelState(
                    title: 'Your next chapter is coming',
                    message:
                        'There are no published destinations yet. You can still create a personal trip.',
                    onAction: () => pushAppScreen<void>(
                      context,
                      const ItineraryEditorScreen(),
                    ),
                    action: 'Create a trip',
                  ),
                const SectionTitle(
                  title: 'Find your kind of escape',
                  subtitle: 'Pick a mood. Discover somewhere new.',
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final category in PlaceCategory.values)
                      ActionChip(
                        avatar: Icon(_categoryIcon(category), size: 18),
                        label: Text(category.label),
                        onPressed: () => explore(category: category),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(Icons.route_rounded, color: scheme.primary),
                    title: const Text('Your plans, your pace'),
                    subtitle: const Text(
                      'Build a day-by-day trip with a budget that fits you.',
                    ),
                    trailing: const Icon(Icons.arrow_forward_rounded),
                    onTap: () => pushAppScreen<void>(
                      context,
                      const ItineraryEditorScreen(),
                    ),
                  ),
                ),
                if (upcoming != null) ...[
                  SectionTitle(
                    title: 'Your next adventure',
                    onAction: () => tab(2),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            upcoming.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(upcoming.destination),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              InfoPill(
                                icon: Icons.calendar_month,
                                label:
                                    '${shortDate(upcoming.startDate)} · ${upcoming.dayCount} days',
                              ),
                              InfoPill(
                                icon: Icons.people_outline,
                                label: '${upcoming.travelers} travelers',
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () => pushAppScreen<void>(
                              context,
                              ItineraryEditorScreen(tripId: upcoming.id),
                            ),
                            child: const Text('Open trip'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (trips.hasError)
                  BackendStatus(
                    error: trips.error,
                    onRetry: () => ref.invalidate(itinerariesProvider),
                  ),
                if (popular.isNotEmpty) ...[
                  SectionTitle(
                    title: 'Trending escapes',
                    subtitle: 'Popular places from the travel catalogue',
                    onAction: () => explore(),
                  ),
                  _places(popular.take(8).toList(), 'popular', favorites),
                  SectionTitle(
                    title: 'Picked for your journey',
                    subtitle: 'Inspired by your saved places and visit history',
                    onAction: () => explore(),
                  ),
                  _places(
                    recommended.take(8).toList(),
                    'recommended',
                    favorites,
                  ),
                ],
                if (places.any((p) => p.group == PlaceGroup.hiddenGem)) ...[
                  const SectionTitle(
                    title: 'A little off the beaten path',
                    subtitle: 'Hidden gems for a different kind of trip',
                  ),
                  _places(
                    places
                        .where((p) => p.group == PlaceGroup.hiddenGem)
                        .take(8)
                        .toList(),
                    'gems',
                    favorites,
                  ),
                ],
                if (recent.any((id) => places.any((p) => p.id == id))) ...[
                  SectionTitle(
                    title: 'Recently explored',
                    action: 'Clear',
                    onAction: () =>
                        ref.read(recentPlacesProvider.notifier).clear(),
                  ),
                  _places(
                    recent
                        .map(
                          (id) => places.where((p) => p.id == id).firstOrNull,
                        )
                        .whereType<DestinationModel>()
                        .toList(),
                    'recent',
                    favorites,
                  ),
                ],
                if (favorites.hasError)
                  BackendStatus(
                    error: favorites.error,
                    onRetry: () => ref.invalidate(wishlistProvider),
                  ),
                SectionTitle(
                  title: 'Ready-made adventures',
                  subtitle: 'Start with a plan. Make it your own.',
                  onAction: () => explore(),
                ),
                ...packages.when(
                  loading: () => [
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                  error: (e, _) => [
                    BackendStatus(
                      error: e,
                      onRetry: () => ref.invalidate(packagesProvider),
                    ),
                  ],
                  data: (items) => items.isEmpty
                      ? [
                          const Text(
                            'No published packages yet. Create your own trip above.',
                          ),
                        ]
                      : items
                            .take(4)
                            .map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: PackageCard(
                                  package: p,
                                  onTap: () => showPackage(context, p),
                                ),
                              ),
                            )
                            .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(DestinationModel place, String section) {
    ref.read(recentPlacesProvider.notifier).viewed(place.id);
    pushAppScreen<void>(
      context,
      DestinationDetailsScreen(place: place, heroTag: '$section:${place.id}'),
    );
  }

  Widget _places(
    List<DestinationModel> places,
    String section,
    AsyncValue<Set<String>> favorites,
  ) => SizedBox(
    height: destinationCardExtent(context),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: places.length,
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (_, i) => DestinationCard(
        destination: places[i].copyWith(
          isFavorite: favorites.valueOrNull?.contains(places[i].id) ?? false,
        ),
        heroTag: '$section:${places[i].id}',
        onTap: () => _open(places[i], section),
        onFavoriteTap: favorites.isLoading || favorites.hasError
            ? null
            : () => toggleFavorite(context, ref, places[i].id),
      ),
    ),
  );
}

IconData _categoryIcon(PlaceCategory c) => switch (c) {
  PlaceCategory.mountains => Icons.landscape_outlined,
  PlaceCategory.trekking => Icons.hiking_rounded,
  PlaceCategory.beach => Icons.beach_access_outlined,
  PlaceCategory.river => Icons.water_rounded,
  PlaceCategory.heritage => Icons.account_balance_outlined,
  PlaceCategory.wildlife => Icons.pets_outlined,
  PlaceCategory.city => Icons.location_city_rounded,
  PlaceCategory.food => Icons.restaurant_outlined,
  PlaceCategory.sightseeing => Icons.explore_outlined,
};

class _FeatureDestination extends StatelessWidget {
  const _FeatureDestination({required this.place, required this.onTap});
  final DestinationModel place;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 170 + 60 * MediaQuery.textScalerOf(context).scale(1),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'featured:${place.id}',
              child: TravelImage(url: place.imageUrl),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE6112038)],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'A NEW PLACE. A NEW STORY.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          place.country,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
