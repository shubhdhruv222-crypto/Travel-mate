enum PlaceCategory {
  mountains('Mountains'),
  trekking('Trekking'),
  sightseeing('Sightseeing'),
  beach('Beach'),
  river('River'),
  heritage('Heritage'),
  wildlife('Wildlife'),
  city('City'),
  food('Food');

  const PlaceCategory(this.label);
  final String label;
}

enum PlaceGroup {
  popular('Popular / hot spots'),
  underrated('Underrated'),
  hiddenGem('Hidden gems');

  const PlaceGroup(this.label);
  final String label;
}

enum TravelSort {
  recommended('Recommended'),
  rating('Highest rated'),
  popular('Most popular'),
  priceLow('Budget: low to high'),
  priceHigh('Budget: high to low'),
  name('Name A–Z');

  const TravelSort(this.label);
  final String label;
}

String money(num amount, String currency) =>
    '${currency == 'INR' ? '₹' : '\$'}${amount.toStringAsFixed(0)} $currency';
String shortDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
String clockTime(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
