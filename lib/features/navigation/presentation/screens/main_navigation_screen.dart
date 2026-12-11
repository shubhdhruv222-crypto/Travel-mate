import '../../../../core/router/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../bookings/presentation/screens/bookings_screen.dart';
import '../../../explore/presentation/screens/explore_screen.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../planner/presentation/itineraries_screen.dart';
import '../providers/navigation_provider.dart';

const _screens = [
  HomeScreen(),
  ExploreScreen(),
  ItinerariesScreen(),
  BookingsScreen(),
  ProfileScreen(),
];
const _labels = ['Home', 'Explore', 'My Trips', 'Bookings', 'Profile'];
const _icons = [
  Icons.home_outlined,
  Icons.explore_outlined,
  Icons.route_outlined,
  Icons.book_online_outlined,
  Icons.person_outline_rounded,
];
const _selectedIcons = [
  Icons.home_rounded,
  Icons.explore_rounded,
  Icons.route,
  Icons.book_online_rounded,
  Icons.person_rounded,
];

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key, this.routeIndex});
  final int? routeIndex;
  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationState();
}

class _MainNavigationState extends ConsumerState<MainNavigationScreen> {
  final visited = <int>{0};
  @override
  Widget build(BuildContext context) {
    final localIndex = ref.watch(navigationIndexProvider);
    final int index = widget.routeIndex ?? localIndex;
    visited.add(index);
    void select(int value) => selectAppTab(context, ref, value);
    final body = IndexedStack(
      index: index,
      children: List.generate(
        5,
        (i) => visited.contains(i)
            ? TickerMode(enabled: i == index, child: _screens[i])
            : const SizedBox.shrink(),
      ),
    );
    return Scaffold(
      body: body,
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: index,
        onTap: select,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
        backgroundColor: Theme.of(context).colorScheme.surface,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: List.generate(
          _screens.length,
          (i) => BottomNavigationBarItem(
            icon: Icon(_icons[i]),
            activeIcon: Icon(_selectedIcons[i]),
            label: _labels[i],
            tooltip: _labels[i],
          ),
        ),
      ),
    );
  }
}
