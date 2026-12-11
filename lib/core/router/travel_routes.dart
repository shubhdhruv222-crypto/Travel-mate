import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../backend/backend_widgets.dart';
import '../../features/travel/data/travel_repository.dart';
import '../../features/travel/domain/travel_preferences.dart';
import '../../features/travel/presentation/destination_details_screen.dart';
import '../../features/travel/presentation/visited_places_screen.dart';
import '../../features/planner/presentation/itinerary_editor_screen.dart';
import '../../features/planner/presentation/itineraries_screen.dart';
import '../../features/planner/presentation/trip_overview_screen.dart';
import '../../features/bookings/presentation/screens/bookings_screen.dart';
import '../../features/explore/presentation/screens/explore_screen.dart';

final travelRoutes = <RouteBase>[
  GoRoute(
    path: 'destinations/:id',
    builder: (_, state) => _CatalogueRoute(state: state),
  ),
  GoRoute(
    path: 'plan',
    builder: (_, state) => _CatalogueRoute(state: state, editor: true),
  ),
  GoRoute(
    path: 'trips',
    builder: (_, state) => const ItinerariesScreen(),
    routes: [
      GoRoute(
        path: ':id',
        builder: (_, state) =>
            TripOverviewScreen(tripId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) =>
                ItineraryEditorScreen(tripId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  ),
  GoRoute(path: 'bookings', builder: (_, state) => const BookingsScreen()),
  GoRoute(
    path: 'saved',
    builder: (_, state) => const ExploreScreen(wishlistOnly: true),
  ),
  GoRoute(path: 'visited', builder: (_, state) => const VisitedPlacesScreen()),
  GoRoute(
    path: 'discover',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return ExploreScreen(
        initialQuery: query['q'] ?? '',
        initialCategory: PlaceCategory.values
            .where((v) => v.name == query['category'])
            .firstOrNull,
        initialGroup: PlaceGroup.values
            .where((v) => v.name == query['group'])
            .firstOrNull,
      );
    },
  ),
];

/// Restores catalogue-backed screens from the URL after forward navigation or reload.
class _CatalogueRoute extends ConsumerWidget {
  const _CatalogueRoute({required this.state, this.editor = false});
  final GoRouterState state;
  final bool editor;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeId = editor
        ? state.uri.queryParameters['place']
        : state.pathParameters['id'];
    final packageId = state.uri.queryParameters['package'];
    final places = placeId == null ? null : ref.watch(destinationsProvider);
    final packages = packageId == null ? null : ref.watch(packagesProvider);
    final error = places?.error ?? packages?.error;
    if (error != null ||
        places?.isLoading == true ||
        packages?.isLoading == true) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: BackendStatus(
            error: error,
            onRetry: error == null
                ? null
                : () {
                    if (placeId != null) ref.invalidate(destinationsProvider);
                    if (packageId != null) ref.invalidate(packagesProvider);
                  },
          ),
        ),
      );
    }
    final place = places?.valueOrNull
        ?.where((p) => p.id == placeId)
        .firstOrNull;
    final package = packages?.valueOrNull
        ?.where((p) => p.id == packageId)
        .firstOrNull;
    if ((placeId != null && place == null) ||
        (packageId != null && package == null)) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This item is no longer available.')),
      );
    }
    return editor
        ? ItineraryEditorScreen(place: place, package: package)
        : DestinationDetailsScreen(
            place: place!,
            heroTag: state.uri.queryParameters['hero'],
          );
  }
}
