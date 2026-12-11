import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/firebase_providers.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../home/domain/models/destination_model.dart';
import 'travel_repository.dart' show text, number;

class VisitRecord {
  const VisitRecord({
    required this.id,
    required this.name,
    required this.country,
    required this.date,
    this.rating = 0,
    this.note = '',
    this.spent = 0,
    this.currency = 'INR',
  });
  final String id, name, country, note, currency;
  final DateTime date;
  final int rating;
  final double spent;
  factory VisitRecord.fromData(String id, Map<String, dynamic> d) =>
      VisitRecord(
        id: id,
        name: text(d, 'name'),
        country: text(d, 'country'),
        date: (d['visitedDate'] as Timestamp).toDate(),
        rating: number(d, 'rating').toInt(),
        note: d['note'] as String? ?? '',
        spent: number(d, 'spent').toDouble(),
        currency: text(d, 'currency'),
      );
}

class VisitedRepository {
  VisitedRepository(this.db);
  final FirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> _visits(String uid) =>
      db.collection('users').doc(uid).collection('visited');
  Stream<List<VisitRecord>> records(String uid) => _visits(uid).snapshots().map(
    (s) =>
        s.docs.map((d) => VisitRecord.fromData(d.id, d.data())).toList()
          ..sort((a, b) => b.date.compareTo(a.date)),
  );
  Future<void> save(
    String uid,
    DestinationModel place,
    VisitRecord visit,
  ) async {
    final today = DateTime.now();
    if (visit.date.isAfter(today) ||
        visit.rating < 0 ||
        visit.rating > 5 ||
        visit.note.trim().length > 500 ||
        !visit.spent.isFinite ||
        visit.spent < 0 ||
        visit.spent > 100000000) {
      throw StateError('Check the visit date, rating, notes and amount spent.');
    }
    final doc = _visits(uid).doc(place.id);
    await db.runTransaction((tx) async {
      final old = await tx.get(doc);
      tx.set(doc, {
        'destinationId': place.id,
        'name': old.data()?['name'] ?? place.name,
        'country': old.data()?['country'] ?? place.country,
        'visitedDate': Timestamp.fromDate(visit.date),
        'rating': visit.rating,
        'note': visit.note.trim(),
        'spent': visit.spent,
        'currency': visit.currency,
        'createdAt': old.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> remove(String uid, String id) => _visits(uid).doc(id).delete();
}

final visitedRepositoryProvider = Provider<VisitedRepository>(
  (ref) => VisitedRepository(ref.watch(firestoreProvider)),
);
final visitedProvider = StreamProvider.autoDispose<List<VisitRecord>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  return uid == null
      ? Stream.value(<VisitRecord>[])
      : ref.watch(visitedRepositoryProvider).records(uid);
});
