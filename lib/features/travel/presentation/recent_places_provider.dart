import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/providers/auth_provider.dart';

/// Session-only viewing history, reset when the signed-in account changes.
final recentPlacesProvider = NotifierProvider<RecentPlaces, List<String>>(
  RecentPlaces.new,
);

class RecentPlaces extends Notifier<List<String>> {
  @override
  List<String> build() {
    ref.watch(currentUserProvider.select((user) => user?.uid));
    return const [];
  }

  void viewed(String id) =>
      state = [id, ...state.where((v) => v != id)].take(8).toList();
  void clear() => state = const [];
}
