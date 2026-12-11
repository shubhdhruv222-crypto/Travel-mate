import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/firebase_providers.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../travel/data/travel_repository.dart' show number, text;
import '../domain/itinerary_model.dart';

Itinerary itineraryFromData(
  String id,
  Map<String, dynamic> d, [
  List<TripStop> stops = const [],
]) => Itinerary(
  id: id,
  title: text(d, 'title'),
  destination: text(d, 'destination'),
  startDate: (d['startDate'] as Timestamp).toDate(),
  dayCount: number(d, 'dayCount').toInt(),
  travelers: number(d, 'travelers').toInt(),
  budget: number(d, 'budget').toDouble(),
  currency: text(d, 'currency'),
  travelStyle: text(d, 'travelStyle'),
  status: text(d, 'status'),
  packageId: d['packageId'] as String? ?? '',
  baseCost: number(d, 'baseCost').toDouble(),
  transportCost: number(d, 'transportCost').toDouble(),
  foodCost: number(d, 'foodCost').toDouble(),
  revision: number(d, 'revision').toInt(),
  stops: stops,
  storedEstimate: number(d, 'estimatedTotal').toDouble(),
  savedStopCount: number(d, 'stopCount').toInt(),
);

TripStop stopFromData(String id, Map<String, dynamic> d) => TripStop(
  id: id,
  day: number(d, 'day').toInt(),
  name: text(d, 'name'),
  location: d['location'] as String? ?? '',
  destinationId: d['destinationId'] as String? ?? '',
  startMinutes: number(d, 'startMinutes').toInt(),
  durationMinutes: number(d, 'durationMinutes').toInt(),
  costPerPerson: number(d, 'costPerPerson').toDouble(),
  note: d['note'] as String? ?? '',
);

class PlannerRepository {
  PlannerRepository(this.db);
  final FirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> _trips(String uid) =>
      db.collection('users').doc(uid).collection('itineraries');
  String newId(String uid) => _trips(uid).doc().id;
  Stream<List<Itinerary>> trips(String uid) => _trips(uid).snapshots().map(
    (s) =>
        s.docs.map((d) => itineraryFromData(d.id, d.data())).toList()
          ..sort((a, b) => a.startDate.compareTo(b.startDate)),
  );

  Future<Itinerary> load(String uid, String id) async {
    final doc = _trips(uid).doc(id);
    for (var attempt = 0; attempt < 3; attempt++) {
      final header = await doc.get(const GetOptions(source: Source.server));
      if (!header.exists) throw StateError('This itinerary was deleted.');
      final rows = await doc
          .collection('stops')
          .get(const GetOptions(source: Source.server));
      final current = await doc.get(const GetOptions(source: Source.server));
      if (current.exists &&
          current.data()?['revision'] == header.data()!['revision']) {
        return itineraryFromData(id, header.data()!).withStops(
          rows.docs.map((s) => stopFromData(s.id, s.data())).toList(),
        );
      }
    }
    throw StateError('This itinerary changed while loading. Please reopen it.');
  }

  Future<void> save(String uid, Itinerary trip) async {
    final error = trip.validate();
    if (error != null) throw StateError(error);
    final doc = _trips(uid).doc(trip.id);
    final oldStops = await doc
        .collection('stops')
        .get(const GetOptions(source: Source.server));
    await db.runTransaction((tx) async {
      final current = await tx.get(doc);
      final currentRevision = current.data()?['revision'] as int? ?? 0;
      if (currentRevision != trip.revision) {
        throw StateError(
          'This trip changed on another device. Reopen it before editing.',
        );
      }
      tx.set(doc, {
        'title': trip.title.trim(),
        'destination': trip.destination.trim(),
        'startDate': Timestamp.fromDate(trip.startDate),
        'dayCount': trip.dayCount,
        'travelers': trip.travelers,
        'budget': trip.budget,
        'currency': trip.currency,
        'travelStyle': trip.travelStyle,
        'status': trip.status,
        'packageId': trip.packageId,
        'baseCost': trip.baseCost,
        'transportCost': trip.transportCost,
        'foodCost': trip.foodCost,
        'estimatedTotal': trip.totalEstimate,
        'stopCount': trip.stops.length,
        'revision': currentRevision + 1,
        'createdAt':
            current.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final ids = trip.stops.map((s) => s.id).toSet();
      for (final old in oldStops.docs) {
        if (!ids.contains(old.id)) tx.delete(old.reference);
      }
      for (final stop in trip.stops) {
        tx.set(doc.collection('stops').doc(stop.id), stop.toData());
      }
    });
  }

  Future<void> delete(String uid, Itinerary trip) async {
    final doc = _trips(uid).doc(trip.id);
    final stops = await doc
        .collection('stops')
        .get(const GetOptions(source: Source.server));
    await db.runTransaction((tx) async {
      final current = await tx.get(doc);
      if (!current.exists) return;
      if (current.data()?['revision'] != trip.revision) {
        throw StateError('This trip changed. Reopen it before deleting.');
      }
      for (final stop in stops.docs) {
        tx.delete(stop.reference);
      }
      tx.delete(doc);
    });
  }
}

final plannerRepositoryProvider = Provider<PlannerRepository>(
  (ref) => PlannerRepository(ref.watch(firestoreProvider)),
);
final itinerariesProvider = StreamProvider.autoDispose<List<Itinerary>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  return uid == null
      ? Stream.value(<Itinerary>[])
      : ref.watch(plannerRepositoryProvider).trips(uid);
});
