import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/firebase_providers.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../home/domain/models/destination_model.dart';
import '../../home/domain/models/package_model.dart';
import '../domain/travel_preferences.dart';
import 'destination_photos.dart';

List<String> strings(Map<String, dynamic> d, String key) => d[key] is List
    ? (d[key] as List)
          .whereType<String>()
          .where((s) => s.trim().isNotEmpty)
          .toList()
    : const [];

String text(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing $key');
  }
  return value;
}

num number(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! num || !value.isFinite || value < 0) {
    throw FormatException('Invalid $key');
  }
  return value;
}

num optionalNumber(Map<String, dynamic> data, String key, num fallback) {
  final value = data[key];
  return value is num && value.isFinite && value >= 0 ? value : fallback;
}

List<PlaceCategory> categoriesFromData(Map<String, dynamic> d) {
  final raw = d['categories'];
  return raw is List
      ? PlaceCategory.values.where((c) => raw.contains(c.name)).toList()
      : [];
}

DestinationModel destinationFromData(String id, Map<String, dynamic> d) {
  final photos = photosForDestination(text(d, 'name'), text(d, 'country'));
  return DestinationModel(
    id: id,
    name: text(d, 'name'),
    highlights: strings(d, 'highlights'),
    attractions: strings(d, 'attractions'),
    activities: strings(d, 'activities'),
    travelTips: strings(d, 'travelTips'),
    country: text(d, 'country'),
    imageUrl: d['customImage'] == true || photos.isEmpty
        ? text(d, 'imageUrl')
        : photos.first.url,
    imageUrls: d['customImage'] == true || photos.isEmpty
        ? strings(d, 'imageUrls')
        : photos.map((p) => p.url).toList(),
    rating: number(d, 'rating').toDouble(),
    reviewCount: number(d, 'reviewCount').toInt(),
    description: d['description'] is String ? d['description'] as String : '',
    region: d['region'] is String ? d['region'] as String : '',
    categories: categoriesFromData(d),
    group: PlaceGroup.values.firstWhere(
      (g) => g.name == d['group'],
      orElse: () => PlaceGroup.popular,
    ),
    budgetPerDay: optionalNumber(d, 'budgetPerDay', 0).toDouble(),
    budgetCurrency: d['budgetCurrency'] == 'INR' ? 'INR' : 'USD',
    suggestedMinutes: optionalNumber(
      d,
      'suggestedMinutes',
      120,
    ).toInt().clamp(15, 600),
    bestSeason: d['bestSeason'] is String ? d['bestSeason'] as String : '',
    popularity: optionalNumber(
      d,
      'popularity',
      number(d, 'reviewCount'),
    ).toInt(),
  );
}

PackageModel packageFromData(String id, Map<String, dynamic> d) {
  final includes = d['includes'];
  if (includes is! List || includes.any((v) => v is! String)) {
    throw const FormatException('Invalid includes');
  }
  final days = number(d, 'durationDays');
  final price = number(d, 'pricePerPerson');
  if (days < 1 ||
      days > 30 ||
      days != days.toInt() ||
      price <= 0 ||
      !['INR', 'USD'].contains(d['currency'])) {
    throw const FormatException('Invalid package');
  }
  final rawPlan = d['dayPlan'];
  final plan = rawPlan is List
      ? rawPlan.map((item) {
          final row = Map<String, dynamic>.from(item as Map);
          return PackageDay(
            day: number(row, 'day').toInt(),
            title: text(row, 'title'),
            activities: (row['activities'] as List).cast<String>(),
          );
        }).toList()
      : <PackageDay>[];
  return PackageModel(
    id: id,
    title: text(d, 'title'),
    destination: text(d, 'destination'),
    imageUrl: d['customImage'] == true
        ? text(d, 'imageUrl')
        : photoForPackage(text(d, 'destination')) ?? text(d, 'imageUrl'),
    pricePerPerson: price.toDouble(),
    durationDays: days.toInt(),
    rating: number(d, 'rating').toDouble(),
    includes: includes.cast<String>(),
    isHot: d['isHot'] == true,
    currency: text(d, 'currency'),
    categories: categoriesFromData(d),
    dayPlan: plan,
  );
}

class BookingModel {
  BookingModel(this.id, Map<String, dynamic> data)
    : title = text(data, 'packageTitle'),
      destination = text(data, 'destination'),
      status = text(data, 'status'),
      travelers = number(data, 'travelers').toInt(),
      total = number(data, 'totalPrice').toDouble(),
      departure = (data['departureDate'] as Timestamp).toDate(),
      currency = text(data, 'currency');
  final String id, title, destination, status, currency;
  final int travelers;
  final double total;
  final DateTime departure;
}

class TravelRepository {
  TravelRepository(this.db);
  final FirebaseFirestore db;
  Stream<List<DestinationModel>> destinations() => db
      .collection('destinations')
      .where('active', isEqualTo: true)
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => destinationFromData(d.id, d.data())).toList()
              ..sort((a, b) => a.name.compareTo(b.name)),
      );
  Stream<List<PackageModel>> packages() => db
      .collection('packages')
      .where('active', isEqualTo: true)
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => packageFromData(d.id, d.data())).toList()
              ..sort((a, b) => a.title.compareTo(b.title)),
      );
  CollectionReference<Map<String, dynamic>> _private(String uid, String name) =>
      db.collection('users').doc(uid).collection(name);
  Stream<Set<String>> wishlist(String uid) => _private(
    uid,
    'wishlist',
  ).snapshots().map((s) => s.docs.map((d) => d.id).toSet());
  Future<void> toggleFavorite(String uid, String id) =>
      db.runTransaction((tx) async {
        final doc = _private(uid, 'wishlist').doc(id);
        final existing = await tx.get(doc);
        if (existing.exists) {
          tx.delete(doc);
        } else {
          tx.set(doc, {
            'destinationId': id,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });
  Stream<List<BookingModel>> bookings(String uid) => _private(uid, 'bookings')
      .orderBy('departureDate')
      .snapshots()
      .map((s) => s.docs.map((d) => BookingModel(d.id, d.data())).toList());
  // Reuse the same id on retries so an uncertain network response cannot duplicate a request.
  String newBookingId(String uid) => _private(uid, 'bookings').doc().id;
  Future<void> requestBooking({
    required String uid,
    required String requestId,
    required PackageModel package,
    required DateTime departure,
    required int travelers,
  }) async {
    if (travelers < 1 || travelers > 10) {
      throw StateError('Choose between 1 and 10 travelers.');
    }
    if (!departure.isAfter(DateTime.now())) {
      throw StateError('Choose a future departure date.');
    }
    final booking = _private(uid, 'bookings').doc(requestId);
    await db.runTransaction((tx) async {
      final existing = await tx.get(booking);
      if (existing.exists) return;
      final current = await tx.get(db.collection('packages').doc(package.id));
      final data = current.data();
      if (data == null || data['active'] != true) {
        throw StateError('This package is no longer available.');
      }
      final latest = packageFromData(current.id, data);
      if (latest.pricePerPerson != package.pricePerPerson ||
          latest.currency != package.currency) {
        throw StateError(
          'The price or currency has changed. Reopen the package to see its current price.',
        );
      }
      tx.set(booking, {
        'packageId': latest.id,
        'packageTitle': latest.title,
        'destination': latest.destination,
        'travelers': travelers,
        'departureDate': Timestamp.fromDate(departure),
        'pricePerPerson': latest.pricePerPerson,
        'totalPrice': latest.pricePerPerson * travelers,
        'currency': latest.currency,
        'status': 'requested',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cancelBooking(String uid, String id) =>
      _private(uid, 'bookings').doc(id).update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
}

final travelRepositoryProvider = Provider<TravelRepository>(
  (ref) => TravelRepository(ref.watch(firestoreProvider)),
);
final destinationsProvider = StreamProvider.autoDispose<List<DestinationModel>>(
  (ref) => ref.watch(travelRepositoryProvider).destinations(),
);
final packagesProvider = StreamProvider.autoDispose<List<PackageModel>>(
  (ref) => ref.watch(travelRepositoryProvider).packages(),
);
final wishlistProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  return uid == null
      ? Stream.value(<String>{})
      : ref.watch(travelRepositoryProvider).wishlist(uid);
});
final bookingsProvider = StreamProvider.autoDispose<List<BookingModel>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  return uid == null
      ? Stream.value(<BookingModel>[])
      : ref.watch(travelRepositoryProvider).bookings(uid);
});
