import 'package:flutter_riverpod/flutter_riverpod.dart';

final navigationIndexProvider =
    NotifierProvider.autoDispose<NavigationIndex, int>(NavigationIndex.new);

class NavigationIndex extends AutoDisposeNotifier<int> {
  @override
  int build() => 0;
  void setIndex(int index) {
    if (index >= 0 && index < 5) {
      state = index;
    }
  }
}
