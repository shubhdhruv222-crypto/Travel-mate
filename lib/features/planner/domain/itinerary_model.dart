import '../../home/domain/models/package_model.dart';
import '../../home/domain/models/destination_model.dart';

class TripStop {
  const TripStop({
    required this.id,
    required this.day,
    required this.name,
    this.location = '',
    this.destinationId = '',
    this.startMinutes = 540,
    this.durationMinutes = 90,
    this.costPerPerson = 0,
    this.note = '',
  });
  final String id, name, location, destinationId, note;
  final int day, startMinutes, durationMinutes;
  final double costPerPerson;
  int get endMinutes => startMinutes + durationMinutes;
  Map<String, Object> toData() => {
    'day': day,
    'name': name.trim(),
    'location': location.trim(),
    'destinationId': destinationId,
    'startMinutes': startMinutes,
    'durationMinutes': durationMinutes,
    'costPerPerson': costPerPerson,
    'note': note.trim(),
  };
  TripStop copyWith({int? day, int? startMinutes, double? costPerPerson}) =>
      TripStop(
        id: id,
        day: day ?? this.day,
        name: name,
        location: location,
        destinationId: destinationId,
        startMinutes: startMinutes ?? this.startMinutes,
        durationMinutes: durationMinutes,
        costPerPerson: costPerPerson ?? this.costPerPerson,
        note: note,
      );
}

class Itinerary {
  const Itinerary({
    required this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    this.dayCount = 3,
    this.travelers = 1,
    this.budget = 10000,
    this.currency = 'INR',
    this.travelStyle = 'solo',
    this.status = 'planned',
    this.packageId = '',
    this.baseCost = 0,
    this.transportCost = 0,
    this.foodCost = 0,
    this.revision = 0,
    this.stops = const [],
    this.storedEstimate,
    this.savedStopCount = 0,
  });
  final String id, title, destination, currency, travelStyle, status, packageId;
  final DateTime startDate;
  final int dayCount, travelers, revision;
  final double budget, baseCost, transportCost, foodCost;
  final List<TripStop> stops;
  final double? storedEstimate;
  final int savedStopCount;
  double get perPersonEstimate =>
      baseCost +
      transportCost +
      foodCost +
      stops.fold<double>(0, (sum, stop) => sum + stop.costPerPerson);
  double get totalEstimate => storedEstimate ?? perPersonEstimate * travelers;
  double get budgetRemaining => budget - totalEstimate;
  DateTime get endDate =>
      DateTime(startDate.year, startDate.month, startDate.day + dayCount - 1);
  List<TripStop> get orderedStops => [...stops]
    ..sort((a, b) {
      final day = a.day.compareTo(b.day);
      return day == 0 ? a.startMinutes.compareTo(b.startMinutes) : day;
    });
  Itinerary withStops(List<TripStop> value) => Itinerary(
    id: id,
    title: title,
    destination: destination,
    startDate: startDate,
    dayCount: dayCount,
    travelers: travelers,
    budget: budget,
    currency: currency,
    travelStyle: travelStyle,
    status: status,
    packageId: packageId,
    baseCost: baseCost,
    transportCost: transportCost,
    foodCost: foodCost,
    revision: revision,
    stops: List.unmodifiable(value),
  );
  String? validate() {
    if (startDate.year < 2000 || startDate.year >= 2100) {
      return 'Choose a date between 2000 and 2099.';
    }
    if (title.trim().length < 2 || title.trim().length > 80) {
      return 'Use a trip title of 2–80 characters.';
    }
    if (destination.trim().length < 2 || destination.trim().length > 150) {
      return 'Enter a destination of 2–150 characters.';
    }
    if (dayCount < 1 || dayCount > 30) return 'Choose 1–30 trip days.';
    if (travelers < 1 || travelers > 20) return 'Choose 1–20 travelers.';
    if (!['INR', 'USD'].contains(currency)) return 'Choose INR or USD.';
    if (![
      'solo',
      'couple',
      'friends',
      'family',
      'other',
    ].contains(travelStyle)) {
      return 'Choose a travel group.';
    }
    if (!['planned', 'completed'].contains(status)) {
      return 'Choose a trip status.';
    }
    for (final value in [budget, baseCost, transportCost, foodCost]) {
      if (!value.isFinite || value < 0 || value > 10000000) {
        return 'Enter a valid budget or cost between 0 and 10,000,000.';
      }
    }
    if (totalEstimate > 100000000) return 'The total estimate is too large.';
    if (stops.length > 60) return 'A trip can contain up to 60 stops.';
    final ids = <String>{};
    final lastEnd = <int, int>{};
    for (final stop in orderedStops) {
      if (!RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(stop.id) ||
          !ids.add(stop.id)) {
        return 'Each stop needs a unique identifier.';
      }
      if (stop.name.trim().isEmpty ||
          stop.name.trim().length > 120 ||
          stop.location.trim().length > 150 ||
          stop.note.trim().length > 500) {
        return 'Check the name, location and notes for each stop.';
      }
      if (stop.day < 1 || stop.day > dayCount) {
        return '${stop.name} is outside the selected trip days.';
      }
      if (stop.startMinutes < 0 ||
          stop.durationMinutes < 15 ||
          stop.durationMinutes > 1440 ||
          stop.endMinutes > 1440) {
        return '${stop.name} must finish within its selected day.';
      }
      if (!stop.costPerPerson.isFinite ||
          stop.costPerPerson < 0 ||
          stop.costPerPerson > 10000000) {
        return 'Enter a valid cost for ${stop.name}.';
      }
      if (stop.startMinutes < (lastEnd[stop.day] ?? 0)) {
        return 'Day ${stop.day}: ${stop.name} overlaps another stop. Adjust its start time.';
      }
      lastEnd[stop.day] = stop.endMinutes;
    }
    return null;
  }
}

Itinerary itineraryFromPackage(String id, PackageModel package, DateTime date) {
  final stops = <TripStop>[];
  for (final day in package.dayPlan) {
    for (var i = 0; i < day.activities.length; i++) {
      stops.add(
        TripStop(
          id: 'day${day.day}_stop$i',
          day: day.day,
          name: day.activities[i],
          location: package.destination,
          startMinutes: 540 + i * 135,
          durationMinutes: 90,
        ),
      );
    }
  }
  return Itinerary(
    id: id,
    title: package.title,
    destination: package.destination,
    startDate: date,
    dayCount: package.durationDays,
    currency: package.currency,
    budget: package.pricePerPerson,
    baseCost: package.pricePerPerson,
    packageId: package.id,
    stops: stops,
  );
}

Itinerary itineraryForPlace(String id, DestinationModel place, DateTime date) =>
    Itinerary(
      id: id,
      title: '${place.name} getaway',
      destination: place.location,
      startDate: date,
      currency: place.budgetCurrency,
      budget: place.budgetPerDay * 3,
      stops: [
        TripStop(
          id: 'first_stop',
          day: 1,
          name: place.name,
          location: place.location,
          destinationId: place.id,
          durationMinutes: place.suggestedMinutes,
        ),
      ],
    );
