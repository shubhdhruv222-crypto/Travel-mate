// lib/features/home/domain/models/package_model.dart

import '../../../travel/domain/travel_preferences.dart';

class PackageDay {
  const PackageDay({
    required this.day,
    required this.title,
    required this.activities,
  });
  final int day;
  final String title;
  final List<String> activities;
}

/// A ready-made itinerary which can also be requested as a booking.
class PackageModel {
  const PackageModel({
    required this.id,
    required this.title,
    required this.destination,
    required this.imageUrl,
    required this.pricePerPerson,
    required this.durationDays,
    required this.rating,
    required this.includes,
    this.isHot = false,
    this.currency = 'USD',
    this.categories = const [],
    this.dayPlan = const [],
  });

  final String id;
  final String title;
  final String destination;
  final String imageUrl;
  final double pricePerPerson;
  final int durationDays;
  final double rating;
  final List<String> includes;
  final String currency;
  final List<PlaceCategory> categories;
  final List<PackageDay> dayPlan;

  /// True for badge-worthy "Hot Deal" packages.
  final bool isHot;

  String get formattedPrice =>
      '${currency == 'INR' ? '₹' : '\$'}${pricePerPerson.toStringAsFixed(0)}';

  String get durationLabel => '$durationDays days';
}
