import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/backend/firebase_providers.dart';
import '../../auth/presentation/providers/auth_provider.dart';

final adminClaimProvider = StreamProvider.autoDispose<bool>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return Stream.value(false);
  return ref
      .watch(firebaseAuthProvider)
      .idTokenChanges()
      .where((user) => user?.uid == uid)
      .asyncMap(
        (user) async =>
            (await user!.getIdTokenResult()).claims?['admin'] == true,
      );
});

// Grants are tied to the current account and revoke even old cached ID tokens.
final adminAccessProvider = StreamProvider.autoDispose<bool>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return Stream.value(false);
  final claim = ref.watch(adminClaimProvider);
  if (claim.isLoading) return const Stream<bool>.empty();
  if (claim.valueOrNull != true) return Stream.value(false);
  return ref
      .watch(firestoreProvider)
      .collection('adminAccess')
      .doc(uid)
      .snapshots()
      .map((doc) => doc.data()?['enabled'] == true);
});

class AdminRecord {
  const AdminRecord(this.reference, this.data);
  final DocumentReference<Map<String, dynamic>> reference;
  final Map<String, dynamic> data;
  String get id => reference.id;
  String get title =>
      (data['title'] ??
              data['name'] ??
              data['packageTitle'] ??
              data['displayName'] ??
              data['label'] ??
              id)
          .toString();
}

final adminRecordsProvider = StreamProvider.autoDispose
    .family<List<AdminRecord>, String>((ref, section) {
      final access = ref.watch(adminAccessProvider);
      if (access.isLoading || access.valueOrNull != true) {
        return Stream.value([]);
      }
      final db = ref.watch(firestoreProvider);
      final Query<Map<String, dynamic>> query = switch (section) {
        'bookings' => db.collectionGroup('bookings'),
        'activity' =>
          db
              .collection('adminActivity')
              .orderBy('createdAt', descending: true)
              .limit(20),
        'destinations' || 'packages' || 'users' => db.collection(section),
        _ => throw ArgumentError.value(section),
      };
      return query.snapshots().map((s) {
        final rows = s.docs
            .map((d) => AdminRecord(d.reference, d.data()))
            .toList();
        if (section != 'activity') {
          rows.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
        }
        return rows;
      });
    });
typedef AdminUserQuery = ({String uid, String section});

final adminUserRecordsProvider = StreamProvider.autoDispose
    .family<List<AdminRecord>, AdminUserQuery>((ref, query) {
      final access = ref.watch(adminAccessProvider);
      if (access.isLoading || access.valueOrNull != true) {
        return Stream.value([]);
      }
      if (![
            'itineraries',
            'bookings',
            'wishlist',
            'visited',
          ].contains(query.section) ||
          query.uid.isEmpty ||
          query.uid.contains('/')) {
        throw ArgumentError('Invalid user records request.');
      }
      return ref
          .watch(firestoreProvider)
          .collection('users')
          .doc(query.uid)
          .collection(query.section)
          .snapshots()
          .map((snapshot) {
            final rows = snapshot.docs
                .map((d) => AdminRecord(d.reference, d.data()))
                .toList();
            rows.sort(
              (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
            );
            return rows;
          });
    });

final adminTripStopsProvider = StreamProvider.autoDispose
    .family<List<AdminRecord>, String>((ref, path) {
      final access = ref.watch(adminAccessProvider);
      if (access.isLoading || access.valueOrNull != true) {
        return Stream.value([]);
      }
      if (!RegExp(r'^users/[^/]+/itineraries/[^/]+$').hasMatch(path)) {
        throw ArgumentError('Invalid itinerary.');
      }
      return ref
          .watch(firestoreProvider)
          .doc(path)
          .collection('stops')
          .snapshots()
          .map(
            (s) =>
                s.docs.map((d) => AdminRecord(d.reference, d.data())).toList()
                  ..sort((a, b) {
                    final day = ((a.data['day'] as num?) ?? 1).compareTo(
                      (b.data['day'] as num?) ?? 1,
                    );
                    return day != 0
                        ? day
                        : ((a.data['startMinutes'] as num?) ?? 0).compareTo(
                            (b.data['startMinutes'] as num?) ?? 0,
                          );
                  }),
          );
    });

final adminRepositoryProvider = Provider(
  (ref) => AdminRepository(
    ref.watch(firestoreProvider),
    actorUid: ref.watch(currentUserProvider)?.uid,
  ),
);

/// Mirrors the catalogue checks in firestore.rules so a rejected save names
/// the field at fault instead of a generic permission error.
List<String> listingRuleProblems(String section, Map<String, dynamic> d) {
  final p = <String>[];
  bool str(String k, int max, {bool required = true}) {
    final v = d[k];
    if (v is! String || v.length > max || (required && v.isEmpty)) {
      p.add('$k must be ${required ? '1' : '0'}–$max characters');
      return false;
    }
    return true;
  }

  bool whole(Object? v) => v is num && v.isFinite && v == v.roundToDouble();
  bool amount(Object? v) => v is num && v >= 0 && v <= 100000000;
  const cats = {
    'mountains',
    'trekking',
    'sightseeing',
    'beach',
    'river',
    'heritage',
    'wildlife',
    'city',
    'food',
  };
  if (d['active'] is! bool) p.add('active must be on or off');
  final image = d['imageUrl'];
  if (image is! String || !RegExp(r'^https://.*$').hasMatch(image)) {
    p.add('cover photo must start with lowercase "https://"');
  }
  final rating = d['rating'];
  if (rating is! num || rating < 0 || rating > 5) {
    p.add('rating must be 0–5');
  }
  final c = d['categories'];
  if (c is! List || c.isEmpty || c.length > 9 || !c.every(cats.contains)) {
    p.add('choose 1–9 valid categories');
  }
  if (section == 'destinations') {
    str('name', 120);
    str('country', 100);
    str('description', 2000, required: false);
    final reviews = d['reviewCount'];
    if (!whole(reviews) ||
        (reviews as num) < 0 ||
        reviews > 10000000) {
      p.add('review count must be a whole number 0–10000000');
    }
    if (!const {'popular', 'underrated', 'hiddenGem'}.contains(d['group'])) {
      p.add('place group is invalid');
    }
    if (!amount(d['budgetPerDay'])) p.add('daily budget must be 0–100000000');
    if (d['budgetCurrency'] != 'INR') p.add('budget currency must be INR');
    final minutes = d['suggestedMinutes'];
    if (!whole(minutes) || (minutes as num) < 15 || minutes > 600) {
      p.add('visit duration must be a whole number 15–600');
    }
  } else {
    str('title', 120);
    str('destination', 150);
    final price = d['pricePerPerson'];
    if (!amount(price) || (price as num) <= 0) p.add('price must be above 0');
    if (d['currency'] != 'INR') p.add('currency must be INR');
    final days = d['durationDays'];
    if (!whole(days) || (days as num) < 1 || days > 30) {
      p.add('number of days must be 1–30');
    }
    if (d['isHot'] is! bool) p.add('hot deal must be on or off');
    final inc = d['includes'];
    if (inc is! List || inc.isEmpty || inc.length > 20) {
      p.add('enter 1–20 inclusions');
    }
    final plan = d['dayPlan'];
    if (plan is! List || !whole(days) || plan.length != days) {
      p.add('add one day-plan line per trip day');
    }
  }
  return p;
}

class AdminRepository {
  AdminRepository(this.db, {required this.actorUid});
  final FirebaseFirestore db;
  final String? actorUid;
  void _audit(
    Transaction tx,
    String action,
    DocumentReference<Map<String, dynamic>> target,
    String label,
  ) {
    if (actorUid == null) {
      throw StateError('Please sign in again before saving changes.');
    }
    tx.set(db.collection('adminActivity').doc(), {
      'action': action,
      'targetPath': target.path,
      'label': label.length > 200 ? label.substring(0, 200) : label,
      'actorUid': actorUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveListing(
    String section,
    String id,
    Map<String, dynamic> data, {
    required bool create,
  }) async {
    if (!['destinations', 'packages'].contains(section)) {
      throw ArgumentError('Invalid catalogue section.');
    }
    if (!RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(id)) {
      throw StateError(
        'Use a unique ID with letters, numbers, hyphens or underscores.',
      );
    }
    final problems = listingRuleProblems(section, data);
    if (problems.isNotEmpty) {
      throw StateError('Fix before saving: ${problems.join('; ')}.');
    }
    final doc = db.collection(section).doc(id);
    var stage = 'checking the listing ID';
    try {
      await db.runTransaction((tx) async {
        stage = 'checking the listing ID';
        final old = await tx.get(doc);
        if (create && old.exists) {
          throw StateError('This ID already exists. Choose another ID.');
        }
        if (!create && !old.exists) {
          throw StateError('This listing was deleted. Reopen the catalogue.');
        }
        tx.set(doc, data, SetOptions(merge: true));
        _audit(
          tx,
          create ? 'created' : 'updated',
          doc,
          (data['title'] ?? data['name'] ?? id).toString(),
        );
        stage = 'saving the listing';
      });
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      throw StateError(
        'Firestore denied this save while $stage '
        '(${doc.path}, ${create ? 'create' : 'update'}). ${e.message ?? ''}',
      );
    }
  }

  Future<void> reviewBooking(AdminRecord record, String status) async {
    if (!['approved', 'rejected', 'cancelled'].contains(status)) {
      throw ArgumentError('Invalid review status.');
    }
    await db.runTransaction((tx) async {
      final current = await tx.get(record.reference);
      if (!current.exists ||
          current.data()?['status'] != record.data['status']) {
        throw StateError(
          'This request changed. Please review the latest version.',
        );
      }
      final old = current.data()!['status'];
      if (!(old == 'requested' ||
          (old == 'approved' && status == 'cancelled'))) {
        throw StateError('This request can no longer be changed.');
      }
      tx.update(record.reference, {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _audit(tx, status, record.reference, record.title);
    });
  }

  Future<int> setPublished(List<AdminRecord> records, bool published) async {
    if (records.isEmpty) return 0;
    if (records.length > 100) {
      throw StateError('Select at most 100 listings at a time.');
    }
    if (records.any(
      (r) => !['destinations', 'packages'].contains(r.reference.parent.id),
    )) {
      throw ArgumentError('Select catalogue listings only.');
    }
    return db.runTransaction((tx) async {
      final snapshots = await Future.wait(
        records.map((r) => tx.get(r.reference)),
      );
      if (snapshots.any((d) => !d.exists)) {
        throw StateError('A listing was deleted. Refresh and select again.');
      }
      var changed = 0;
      for (var i = 0; i < records.length; i++) {
        if (snapshots[i].data()?['active'] == published) continue;
        final record = records[i];
        tx.update(record.reference, {'active': published});
        _audit(
          tx,
          published ? 'published' : 'archived',
          record.reference,
          record.title,
        );
        changed++;
      }
      return changed;
    });
  }

  Future<void> deleteListing(AdminRecord record) async {
    if (!['destinations', 'packages'].contains(record.reference.parent.id)) {
      throw ArgumentError('Invalid catalogue section.');
    }
    await db.runTransaction((tx) async {
      final current = await tx.get(record.reference);
      if (!current.exists) {
        throw StateError('This listing was already deleted.');
      }
      if (current.data()?['active'] != false) {
        throw StateError('Archive this listing before deleting it.');
      }
      tx.delete(record.reference);
      _audit(tx, 'deleted', record.reference, record.title);
    });
  }

  Future<void> updateProfile(
    AdminRecord record, {
    required String name,
    required String phone,
    required String city,
  }) async {
    await db.runTransaction((tx) async {
      final current = await tx.get(record.reference);
      if (!current.exists) throw StateError('This profile was deleted.');
      for (final key in ['displayName', 'phone', 'city']) {
        if (current.data()?[key] != record.data[key]) {
          throw StateError('This profile changed. Reopen it before editing.');
        }
      }
      tx.update(record.reference, {
        'displayName': name.trim(),
        'phone': phone.trim(),
        'city': city.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _audit(tx, 'profile_updated', record.reference, name.trim());
    });
  }
}
