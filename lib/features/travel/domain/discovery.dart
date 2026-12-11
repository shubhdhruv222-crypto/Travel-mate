import '../../home/domain/models/destination_model.dart';
import 'travel_preferences.dart';

List<DestinationModel> discoverPlaces(
  Iterable<DestinationModel> catalogue, {
  String query = '',
  Set<PlaceCategory> categories = const {},
  PlaceGroup? group,
  String? currency,
  double? maxDailyBudget,
  Set<String> wishlist = const {},
  Set<String> visited = const {},
  bool wishlistOnly = false,
  bool hideVisited = false,
  TravelSort sort = TravelSort.recommended,
}) {
  final all = catalogue.toList();
  final interests = all
      .where((p) => wishlist.contains(p.id))
      .expand((p) => p.categories)
      .toSet();
  final normalized = query.trim().toLowerCase();
  final result = all
      .where(
        (p) =>
            (!wishlistOnly || wishlist.contains(p.id)) &&
            (!hideVisited || !visited.contains(p.id)) &&
            (group == null || p.group == group) &&
            (categories.isEmpty || p.categories.any(categories.contains)) &&
            (currency == null || p.budgetCurrency == currency) &&
            (currency == null ||
                maxDailyBudget == null ||
                (p.budgetPerDay > 0 && p.budgetPerDay <= maxDailyBudget)) &&
            '${p.location} ${p.region} ${p.description} ${p.categories.map((c) => c.label).join(' ')}'
                .toLowerCase()
                .contains(normalized),
      )
      .toList();
  double score(DestinationModel p) =>
      p.rating +
      p.categories.where(interests.contains).length * 2 +
      (visited.contains(p.id) ? -5 : 0) +
      (p.group == PlaceGroup.hiddenGem ? 0.3 : 0);
  result.sort((a, b) {
    if ((sort == TravelSort.priceLow || sort == TravelSort.priceHigh) &&
        a.budgetCurrency != b.budgetCurrency) {
      return a.budgetCurrency.compareTo(b.budgetCurrency);
    }
    final order = switch (sort) {
      TravelSort.recommended => score(b).compareTo(score(a)),
      TravelSort.rating => b.rating.compareTo(a.rating),
      TravelSort.popular => b.popularity.compareTo(a.popularity),
      TravelSort.priceLow =>
        (a.budgetPerDay == 0 ? double.infinity : a.budgetPerDay).compareTo(
          b.budgetPerDay == 0 ? double.infinity : b.budgetPerDay,
        ),
      TravelSort.priceHigh => b.budgetPerDay.compareTo(a.budgetPerDay),
      TravelSort.name => a.name.compareTo(b.name),
    };
    return order == 0 ? a.name.compareTo(b.name) : order;
  });
  return result;
}
