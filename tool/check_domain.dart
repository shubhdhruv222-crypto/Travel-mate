import 'dart:convert';
import 'dart:io';
import 'package:travel_mate/features/home/domain/models/destination_model.dart';
import 'package:travel_mate/features/home/domain/models/package_model.dart';
import 'package:travel_mate/features/planner/domain/itinerary_model.dart';
import 'package:travel_mate/features/travel/domain/discovery.dart';
import 'package:travel_mate/features/travel/domain/travel_preferences.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void checkPlannerAndDiscovery() {
  final date = DateTime(2026, 12, 1);
  Itinerary trip({
    List<TripStop> stops = const [],
    int travelers = 2,
    int days = 3,
    double budget = 10000,
  }) => Itinerary(
    id: 't1',
    title: 'Student trip',
    destination: 'Manali',
    startDate: date,
    travelers: travelers,
    dayCount: days,
    budget: budget,
    baseCost: 1000,
    transportCost: 500,
    foodCost: 250,
    stops: stops,
  );
  const stop = TripStop(
    id: 's1',
    day: 1,
    name: 'River walk',
    startMinutes: 540,
    durationMinutes: 90,
    costPerPerson: 200,
  );
  final plan = trip(stops: [stop]);
  check(plan.validate() == null, 'Valid trip rejected');
  check(
    plan.totalEstimate == 3900 && plan.budgetRemaining == 6100,
    'Group cost calculation failed',
  );
  check(
    trip(budget: 100).budgetRemaining < 0,
    'Over-budget plan should be visible',
  );
  check(
    trip(
          stops: [stop, stop.copyWith(startMinutes: 700)],
        ).validate()?.contains('unique') ==
        true,
    'Duplicate stop accepted',
  );
  check(
    trip(
          stops: [
            stop,
            const TripStop(
              id: 's2',
              day: 1,
              name: 'Second stop',
              startMinutes: 600,
            ),
          ],
        ).validate()?.contains('overlaps') ==
        true,
    'Overlap accepted',
  );
  check(
    trip(
          stops: [
            stop,
            const TripStop(
              id: 's2',
              day: 1,
              name: 'Second stop',
              startMinutes: 630,
            ),
          ],
        ).validate() ==
        null,
    'Adjacent stops rejected',
  );
  check(
    trip(stops: [stop.copyWith(day: 4)]).validate() != null,
    'Stop beyond trip accepted',
  );
  check(
    trip(stops: [stop.copyWith(startMinutes: 1400)]).validate() != null,
    'Midnight overflow accepted',
  );
  check(
    trip(travelers: 21).validate() != null && trip(days: 31).validate() != null,
    'Unbounded trip accepted',
  );
  check(
    trip(stops: [stop.copyWith(costPerPerson: double.nan)]).validate() != null,
    'NaN cost accepted',
  );
  final stored = Itinerary(
    id: 'header',
    title: 'Header',
    destination: 'India',
    startDate: date,
    storedEstimate: 99999,
  );
  check(
    stored.withStops([stop]).totalEstimate == 200,
    'Loaded header total leaked into recalculation',
  );
  check(
    DateTime(2026, 12, 30).add(const Duration(days: 3)).year == 2027,
    'Date rollover failed',
  );

  check(
    Itinerary(
          id: 'roll',
          title: 'New year',
          destination: 'Manali',
          startDate: DateTime(2026, 12, 30),
          dayCount: 3,
        ).endDate ==
        DateTime(2027, 1, 1),
    'Inclusive end date must cross year boundaries',
  );
  check(
    Itinerary(
          id: 'leap',
          title: 'Leap trip',
          destination: 'Manali',
          startDate: DateTime(2028, 2, 28),
          dayCount: 3,
        ).endDate ==
        DateTime(2028, 3, 1),
    'End date must include leap day',
  );
  check(
    Itinerary(
          id: 'single',
          title: 'Day trip',
          destination: 'Manali',
          startDate: date,
          dayCount: 1,
        ).endDate ==
        date,
    'One-day trips must end on the start date',
  );

  DestinationModel place(
    String id,
    String name, {
    List<PlaceCategory> categories = const [],
    PlaceGroup group = PlaceGroup.popular,
    double budget = 1000,
    String currency = 'INR',
    double rating = 4,
  }) => DestinationModel(
    id: id,
    name: name,
    country: 'India',
    imageUrl: 'https://example.com/image.jpg',
    rating: rating,
    reviewCount: 10,
    categories: categories,
    group: group,
    budgetPerDay: budget,
    budgetCurrency: currency,
  );
  final mountain = place(
    'm',
    'Manali',
    categories: [PlaceCategory.mountains],
    budget: 2200,
  );
  final hidden = place(
    'h',
    'Hidden valley',
    categories: [PlaceCategory.mountains],
    group: PlaceGroup.hiddenGem,
    budget: 1500,
  );
  final beach = place(
    'b',
    'Beach',
    categories: [PlaceCategory.beach],
    rating: 5,
    budget: 2500,
  );
  final usd = place(
    'u',
    'International',
    categories: [PlaceCategory.mountains],
    currency: 'USD',
    budget: 100,
  );
  final catalogue = [mountain, hidden, beach, usd];
  check(
    discoverPlaces(catalogue, sort: TravelSort.priceLow).first.budgetCurrency ==
        'INR',
    'Mixed currencies must be grouped rather than compared as equivalent amounts',
  );
  check(
    discoverPlaces(catalogue, maxDailyBudget: 100).length == catalogue.length,
    'A budget filter without a currency must not compare unlike amounts',
  );
  check(
    discoverPlaces(catalogue, query: ' MANALI ').single.id == 'm',
    'Search normalization failed',
  );
  check(
    discoverPlaces(catalogue, group: PlaceGroup.hiddenGem).single.id == 'h',
    'Place group filtering failed',
  );
  check(
    discoverPlaces(catalogue, categories: {PlaceCategory.beach}).single.id ==
        'b',
    'Category filtering failed',
  );
  check(
    discoverPlaces(
          catalogue,
          currency: 'INR',
          maxDailyBudget: 1600,
        ).single.id ==
        'h',
    'Budget/currency filter failed',
  );
  check(
    discoverPlaces(catalogue, wishlist: {'m'}, wishlistOnly: true).single.id ==
        'm',
    'Wishlist filtering failed',
  );
  check(
    !discoverPlaces(
      catalogue,
      visited: {'m'},
      hideVisited: true,
    ).any((p) => p.id == 'm'),
    'Visited filter failed',
  );
  check(
    discoverPlaces(catalogue, wishlist: {'m'}, visited: {'m'}).first.id == 'h',
    'Wishlist recommendations failed',
  );
  check(
    discoverPlaces(
          catalogue,
          currency: 'INR',
          sort: TravelSort.priceLow,
        ).first.id ==
        'h',
    'Budget sorting failed',
  );

  final json =
      jsonDecode(File('backend/catalog.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final row in json['packages'] as List) {
    final package = PackageModel(
      id: row['id'],
      title: row['title'],
      destination: row['destination'],
      imageUrl: row['imageUrl'],
      pricePerPerson: (row['pricePerPerson'] as num).toDouble(),
      durationDays: row['durationDays'],
      rating: (row['rating'] as num).toDouble(),
      includes: (row['includes'] as List).cast<String>(),
      currency: row['currency'],
      dayPlan: (row['dayPlan'] as List)
          .map(
            (d) => PackageDay(
              day: d['day'],
              title: d['title'],
              activities: (d['activities'] as List).cast<String>(),
            ),
          )
          .toList(),
    );
    final copy = itineraryFromPackage('copy', package, date);
    check(
      copy.validate() == null,
      'Package ${package.id} produced an invalid schedule',
    );
    check(
      copy.currency == package.currency &&
          copy.baseCost == package.pricePerPerson,
      'Package price/currency not retained',
    );
    check(
      copy.stops.length ==
          package.dayPlan.fold<int>(0, (n, d) => n + d.activities.length),
      'Package activities missing',
    );
  }
  stdout.writeln('Planner, discovery and all package-template checks passed.');
}

void main() => checkPlannerAndDiscovery();
