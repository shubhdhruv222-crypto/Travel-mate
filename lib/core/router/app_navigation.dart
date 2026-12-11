import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/navigation/presentation/providers/navigation_provider.dart';
import '../../features/explore/presentation/screens/explore_screen.dart';
import '../../features/bookings/presentation/screens/bookings_screen.dart';
import '../../features/planner/presentation/itineraries_screen.dart';
import '../../features/planner/presentation/itinerary_editor_screen.dart';
import '../../features/planner/presentation/trip_overview_screen.dart';
import '../../features/travel/presentation/destination_details_screen.dart';
import '../../features/travel/presentation/visited_places_screen.dart';

const appTabs = ['home', 'explore', 'trips', 'bookings', 'profile'];

void selectAppTab(BuildContext context, WidgetRef ref, int index) {
  ref.read(navigationIndexProvider.notifier).setIndex(index);
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    final location = index == 0 ? '/home' : '/home?tab=${appTabs[index]}';
    if (router.routeInformationProvider.value.uri.toString() != location) {
      router.go(location);
    }
  }
}

/// Each full screen has a restorable URL. Dialogs keep their existing navigator.
Future<T?> pushAppScreen<T>(BuildContext context, Widget screen) {
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    return Navigator.push<T>(
      context,
      MaterialPageRoute<T>(builder: (_) => screen),
    );
  }
  final String path;
  final parameters = <String, String>{};
  switch (screen) {
    case DestinationDetailsScreen():
      path = '/home/destinations/${Uri.encodeComponent(screen.place.id)}';
      if (screen.heroTag != null) {
        parameters['hero'] = screen.heroTag!;
      }
    case ItineraryEditorScreen():
      path = screen.tripId == null
          ? '/home/plan'
          : '/home/trips/${Uri.encodeComponent(screen.tripId!)}/edit';
      if (screen.place != null) {
        parameters['place'] = screen.place!.id;
      }
      if (screen.package != null) {
        parameters['package'] = screen.package!.id;
      }
    case TripOverviewScreen():
      path = '/home/trips/${Uri.encodeComponent(screen.tripId)}';
    case ExploreScreen():
      path = screen.wishlistOnly ? '/home/saved' : '/home/discover';
      if (screen.initialQuery.isNotEmpty) {
        parameters['q'] = screen.initialQuery;
      }
      if (screen.initialCategory != null) {
        parameters['category'] = screen.initialCategory!.name;
      }
      if (screen.initialGroup != null) {
        parameters['group'] = screen.initialGroup!.name;
      }
    case VisitedPlacesScreen():
      path = '/home/visited';
    case BookingsScreen():
      path = '/home/bookings';
    case ItinerariesScreen():
      path = '/home/trips';
    default:
      throw ArgumentError(
        'Screen needs a registered browser route: ${screen.runtimeType}',
      );
  }
  return router.push<T>(
    Uri.parse(path)
        .replace(queryParameters: parameters.isEmpty ? null : parameters)
        .toString(),
  );
}
