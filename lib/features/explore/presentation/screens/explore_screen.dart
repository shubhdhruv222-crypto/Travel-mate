import '../../../../core/router/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/backend/backend_widgets.dart';
import '../../../../core/widgets/travel_ui.dart';
import '../../../home/presentation/widgets/destination_card.dart';
import '../../../home/presentation/widgets/package_card.dart';
import '../../../travel/data/travel_repository.dart';
import '../../../travel/data/visited_repository.dart';
import '../../../travel/domain/discovery.dart';
import '../../../travel/domain/travel_preferences.dart';
import '../../../travel/presentation/destination_details_screen.dart';
import '../../../travel/presentation/travel_actions.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({
    super.key,
    this.wishlistOnly = false,
    this.initialQuery = '',
    this.initialGroup,
    this.initialCategory,
  });
  final bool wishlistOnly;
  final String initialQuery;
  final PlaceGroup? initialGroup;
  final PlaceCategory? initialCategory;
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late String query = widget.initialQuery;
  late final search = TextEditingController(text: widget.initialQuery);
  final maximum = TextEditingController();
  late final categories = <PlaceCategory>{
    if (widget.initialCategory != null) widget.initialCategory!,
  };
  late PlaceGroup? group = widget.initialGroup;
  TravelSort sort = TravelSort.recommended;
  String currency = 'All';
  bool hotOnly = false, hideVisited = false;
  @override
  void dispose() {
    search.dispose();
    maximum.dispose();
    super.dispose();
  }

  void reset() => setState(() {
    query = '';
    search.clear();
    maximum.clear();
    categories.clear();
    group = null;
    sort = TravelSort.recommended;
    currency = 'All';
    hotOnly = false;
    hideVisited = false;
  });
  @override
  Widget build(BuildContext context) {
    final destinationState = ref.watch(destinationsProvider);
    final packageState = ref.watch(packagesProvider);
    final favoriteState = ref.watch(wishlistProvider);
    final visitState = ref.watch(visitedProvider);
    final error =
        destinationState.error ??
        packageState.error ??
        favoriteState.error ??
        visitState.error;
    void retry() {
      ref.invalidate(destinationsProvider);
      ref.invalidate(packagesProvider);
      ref.invalidate(wishlistProvider);
      ref.invalidate(visitedProvider);
    }

    Widget body;
    if (error != null) {
      body = Center(
        child: BackendStatus(error: error, onRetry: retry),
      );
    } else if (destinationState.isLoading ||
        packageState.isLoading ||
        favoriteState.isLoading ||
        visitState.isLoading) {
      body = const Center(child: BackendStatus());
    } else {
      final favorites = favoriteState.requireValue;
      final visited = visitState.requireValue.map((v) => v.id).toSet();
      final rawLimit = double.tryParse(maximum.text);
      final limit = rawLimit != null && rawLimit.isFinite && rawLimit >= 0
          ? rawLimit
          : null;
      final selectedCurrency = currency == 'All' ? null : currency;
      final places = discoverPlaces(
        destinationState.requireValue,
        query: query,
        categories: categories,
        group: group,
        currency: selectedCurrency,
        maxDailyBudget: selectedCurrency == null ? null : limit,
        wishlist: favorites,
        visited: visited,
        wishlistOnly: widget.wishlistOnly,
        hideVisited: hideVisited,
        sort: sort,
      );
      final packages = packageState.requireValue
          .where(
            (p) =>
                !widget.wishlistOnly &&
                group == null &&
                (!hotOnly || p.isHot) &&
                (selectedCurrency == null || p.currency == selectedCurrency) &&
                (categories.isEmpty || p.categories.any(categories.contains)) &&
                '${p.title} ${p.destination}'.toLowerCase().contains(
                  query.trim().toLowerCase(),
                ),
          )
          .toList();
      packages.sort(
        (a, b) => switch (sort) {
          TravelSort.priceLow =>
            a.currency == b.currency
                ? a.pricePerPerson.compareTo(b.pricePerPerson)
                : a.currency.compareTo(b.currency),
          TravelSort.priceHigh =>
            a.currency == b.currency
                ? b.pricePerPerson.compareTo(a.pricePerPerson)
                : a.currency.compareTo(b.currency),
          TravelSort.name => a.title.compareTo(b.title),
          _ => b.rating.compareTo(a.rating),
        },
      );
      body = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextField(
                controller: search,
                decoration: InputDecoration(
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() {
                            search.clear();
                            query = '';
                          }),
                        ),
                  hintText: 'Search places, regions or packages',
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => query = value),
              ),
              const SizedBox(height: 16),
              Card(
                child: ExpansionTile(
                  title: const Text('Refine your journey'),
                  subtitle: const Text('Categories, budget and travel style'),
                  leading: const Icon(Icons.tune_rounded),
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  childrenPadding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ChoiceChip(
                          label: const Text('All places'),
                          selected: group == null,
                          onSelected: (_) => setState(() => group = null),
                        ),
                        for (final item in PlaceGroup.values)
                          ChoiceChip(
                            label: Text(item.label),
                            selected: group == item,
                            onSelected: (_) => setState(() => group = item),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final category in PlaceCategory.values)
                          FilterChip(
                            label: Text(category.label),
                            selected: categories.contains(category),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                categories.add(category);
                              } else {
                                categories.remove(category);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (_, box) {
                        final width = box.maxWidth < 650
                            ? box.maxWidth
                            : (box.maxWidth - 24) / 3;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: width,
                              child: DropdownButtonFormField<TravelSort>(
                                key: ValueKey(sort),
                                initialValue: sort,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Sort by',
                                ),
                                items: TravelSort.values
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (s) => setState(() {
                                  sort = s!;
                                  if ((s == TravelSort.priceLow ||
                                          s == TravelSort.priceHigh) &&
                                      currency == 'All') {
                                    currency = 'INR';
                                  }
                                }),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: DropdownButtonFormField<String>(
                                key: ValueKey(currency),
                                initialValue: currency,
                                decoration: const InputDecoration(
                                  labelText: 'Budget currency',
                                ),
                                items: ['All', 'INR', 'USD']
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (c) => setState(() => currency = c!),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: TextField(
                                controller: maximum,
                                enabled: currency != 'All',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: 'Max daily place budget',
                                  helperText: currency == 'All'
                                      ? 'Choose INR or USD first'
                                      : 'Per traveler • $currency',
                                  errorText:
                                      maximum.text.isNotEmpty && limit == null
                                      ? 'Enter a nonnegative number'
                                      : null,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('Hide visited places'),
                          selected: hideVisited,
                          onSelected: (v) => setState(() => hideVisited = v),
                        ),
                        if (!widget.wishlistOnly)
                          FilterChip(
                            label: const Text('Hot package deals'),
                            selected: hotOnly,
                            onSelected: (v) => setState(() => hotOnly = v),
                          ),
                        TextButton(
                          onPressed: reset,
                          child: const Text('Reset filters'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Recommendations use your saved categories, sample ratings and visit history. Place groups are curated catalogue tags.',
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
              Text(
                'Places (${places.length})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (places.isEmpty)
                EmptyTravelState(
                  title: 'No places found',
                  message: 'Try a different search or clear a few filters.',
                  icon: Icons.search_off_rounded,
                  action: 'Reset filters',
                  onAction: reset,
                ),
              LayoutBuilder(
                builder: (_, box) {
                  final columns = box.maxWidth < 500
                      ? 1
                      : box.maxWidth < 800
                      ? 2
                      : 3;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: places.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: destinationCardExtent(context),
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                    ),
                    itemBuilder: (_, index) {
                      final place = places[index];
                      return DestinationCard(
                        width: null,
                        destination: place.copyWith(
                          isFavorite: favorites.contains(place.id),
                        ),
                        onFavoriteTap: () =>
                            toggleFavorite(context, ref, place.id),
                        onTap: () => pushAppScreen<void>(
                          context,
                          DestinationDetailsScreen(place: place),
                        ),
                      );
                    },
                  );
                },
              ),
              if (!widget.wishlistOnly) ...[
                const SizedBox(height: 28),
                Text(
                  'Ready-made itineraries (${packages.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Open a package to see its day plan, customize your own copy or request a booking. The daily place budget filter applies to places only.',
                ),
                if (packages.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'No matching packages. Clear the place group to see packages.',
                    ),
                  ),
                for (final package in packages)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: PackageCard(
                      package: package,
                      onTap: () => showPackage(context, package),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.wishlistOnly ? 'Wishlist' : 'Discover'),
      ),
      body: body,
    );
  }
}
