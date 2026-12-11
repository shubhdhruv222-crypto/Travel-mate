// lib/features/home/domain/models/destination_model.dart

import '../../../travel/domain/travel_preferences.dart';

/// A catalogue destination with optional metadata for older Firebase records.
class DestinationModel {
  const DestinationModel({
    required this.id,
    required this.name,
    required this.country,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    this.imageUrls = const [],
    this.isFavorite = false,
    this.description = '',
    this.region = '',
    this.categories = const [],
    this.group = PlaceGroup.popular,
    this.budgetPerDay = 0,
    this.budgetCurrency = 'USD',
    this.suggestedMinutes = 120,
    this.bestSeason = '',
    this.popularity = 0,
    this.highlights = const [],
    this.attractions = const [],
    this.activities = const [],
    this.travelTips = const [],
  });

  final String id;
  final String name;
  final String country;
  final String imageUrl;
  final List<String> imageUrls;

  List<String> get galleryImages => {
    if (imageUrl.trim().isNotEmpty) imageUrl.trim(),
    ...imageUrls.map((url) => url.trim()).where((url) => url.isNotEmpty),
  }.toList();
  final double rating;
  final int reviewCount;
  final bool isFavorite;
  final String description, region, budgetCurrency, bestSeason;
  final List<PlaceCategory> categories;
  final List<String> highlights, attractions, activities, travelTips;
  final PlaceGroup group;
  final double budgetPerDay;
  final int suggestedMinutes, popularity;

  String get location => '$name, $country';

  DestinationModel copyWith({
    String? id,
    String? name,
    String? country,
    String? imageUrl,
    double? rating,
    int? reviewCount,
    bool? isFavorite,
  }) {
    return DestinationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      country: country ?? this.country,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isFavorite: isFavorite ?? this.isFavorite,
      description: description,
      region: region,
      categories: categories,
      group: group,
      budgetPerDay: budgetPerDay,
      budgetCurrency: budgetCurrency,
      suggestedMinutes: suggestedMinutes,
      bestSeason: bestSeason,
      popularity: popularity,
      highlights: highlights,
      attractions: attractions,
      activities: activities,
      travelTips: travelTips,
    );
  }
}
