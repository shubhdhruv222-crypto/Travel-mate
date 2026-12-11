import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/admin_repository.dart';

List<AdminRecord> pendingAdminBookings(Iterable<AdminRecord> records) =>
    records.where((r) => r.data['status'] == 'requested').toList()
      ..sort((a, b) {
        final ad = a.data['departureDate'], bd = b.data['departureDate'];
        if (ad is Timestamp && bd is Timestamp) return ad.compareTo(bd);
        if (ad is Timestamp) return -1;
        if (bd is Timestamp) return 1;
        return a.id.compareTo(b.id);
      });

double adminPriceInr(AdminRecord record) {
  final d = record.data;
  final value = d['pricePerPerson'] ?? d['budgetPerDay'];
  if (value is! num || !value.isFinite || value < 0) return double.infinity;
  return value.toDouble() *
      ((d['currency'] ?? d['budgetCurrency']) == 'USD' ? 85 : 1);
}

List<AdminRecord> filterAdminRecords(
  Iterable<AdminRecord> records, {
  required String section,
  String query = '',
  String status = 'All',
  String sort = 'name',
}) {
  final text = query.trim().toLowerCase();
  final rows = records.where((r) {
    final d = r.data;
    final matches = switch (status) {
      'published' => d['active'] == true,
      'inactive' => d['active'] != true,
      'hot' => d['isHot'] == true,
      'All' => true,
      _ => section == 'bookings' && d['status'] == status,
    };
    return matches &&
        '${r.title} ${r.id} ${d['destination'] ?? ''} ${d['country'] ?? ''} ${d['city'] ?? ''} ${d['email'] ?? ''} ${d['phone'] ?? ''} ${r.reference.path}'
            .toLowerCase()
            .contains(text);
  }).toList();
  rows.sort((a, b) {
    if (sort == 'priceLow' || sort == 'priceHigh') {
      final aKnown = adminPriceInr(a).isFinite,
          bKnown = adminPriceInr(b).isFinite;
      if (aKnown != bKnown) return aKnown ? -1 : 1;
    }
    final result = switch (sort) {
      'priceLow' => adminPriceInr(a).compareTo(adminPriceInr(b)),
      'priceHigh' => adminPriceInr(b).compareTo(adminPriceInr(a)),
      'rating' => ((b.data['rating'] as num?) ?? 0).compareTo(
        (a.data['rating'] as num?) ?? 0,
      ),
      'departure' => _date(
        a.data['departureDate'],
      ).compareTo(_date(b.data['departureDate'])),
      'nameDesc' => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
      _ => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    };
    return result == 0 ? a.id.compareTo(b.id) : result;
  });
  return rows;
}

int _date(Object? value) =>
    value is Timestamp ? value.millisecondsSinceEpoch : 8640000000000000;
String adminDate(Object? value) {
  if (value is! Timestamp) return 'Date unavailable';
  final d = value.toDate();
  return '${d.day}/${d.month}/${d.year}';
}

String adminActivityLabel(String action) => switch (action) {
  'created' => 'Created',
  'updated' => 'Updated',
  'published' => 'Published',
  'archived' => 'Archived',
  'deleted' => 'Deleted',
  'approved' => 'Approved request',
  'rejected' => 'Declined request',
  'cancelled' => 'Cancelled request',
  'profile_updated' => 'Updated profile',
  _ => 'Updated',
};
