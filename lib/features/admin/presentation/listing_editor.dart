import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/backend/backend_widgets.dart';
import '../../travel/domain/travel_preferences.dart';
import '../../travel/data/travel_repository.dart';
import '../data/admin_repository.dart';

class ListingEditor extends ConsumerStatefulWidget {
  const ListingEditor({super.key, required this.section, this.record});
  final String section;
  final AdminRecord? record;
  @override
  ConsumerState<ListingEditor> createState() => _ListingEditorState();
}

class _ListingEditorState extends ConsumerState<ListingEditor> {
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  final categories = <PlaceCategory>{};
  bool active = true, hot = false, busy = false;
  String group = 'popular';
  String? error;
  bool get package => widget.section == 'packages';
  TextEditingController field(String key) =>
      fields.putIfAbsent(key, () => TextEditingController());
  @override
  void initState() {
    super.initState();
    final d = widget.record?.data ?? <String, dynamic>{};
    for (final key in [
      'name',
      'country',
      'region',
      'description',
      'imageUrl',
      'title',
      'destination',
      'bestSeason',
    ]) {
      field(key).text = (d[key] ?? '').toString();
    }
    field('id').text = widget.record?.id ?? '';
    for (final entry in {
      'rating': 4.5,
      'reviewCount': 0,
      'budgetPerDay': 1500,
      'suggestedMinutes': 120,
      'popularity': 0,
      'pricePerPerson': 5000,
      'durationDays': 2,
    }.entries) {
      field(entry.key).text = (d[entry.key] ?? entry.value).toString();
    }
    if (widget.record != null) {
      try {
        field('imageUrl').text = package
            ? packageFromData(widget.record!.id, d).imageUrl
            : destinationFromData(widget.record!.id, d).imageUrl;
      } catch (_) {
        /* Older incomplete records can be repaired in this form. */
      }
    }
    for (final key in [
      'includes',
      'imageUrls',
      'highlights',
      'attractions',
      'activities',
      'travelTips',
    ]) {
      field(key).text = (d[key] as List? ?? []).join('\n');
    }
    field('dayPlan').text = (d['dayPlan'] as List? ?? [])
        .map(
          (row) =>
              '${row['title']} | ${(row['activities'] as List).join('; ')}',
        )
        .join('\n');
    final oldCurrency = d[package ? 'currency' : 'budgetCurrency'];
    if (oldCurrency == 'USD') {
      final key = package ? 'pricePerPerson' : 'budgetPerDay';
      field(key).text = ((double.tryParse(field(key).text) ?? 0) * 85)
          .toStringAsFixed(2);
    }
    if (!package && widget.record != null && d['customImage'] != true) {
      try {
        field('imageUrls').text = destinationFromData(
          widget.record!.id,
          d,
        ).imageUrls.join('\n');
      } catch (_) {
        /* Repair incomplete legacy records without losing the form. */
      }
    }
    active = d['active'] != false;
    hot = d['isHot'] == true;
    group = d['group'] as String? ?? 'popular';
    if (!PlaceGroup.values.any((g) => g.name == group)) group = 'popular';
    categories.addAll(
      PlaceCategory.values.where(
        (c) => (d['categories'] as List? ?? []).contains(c.name),
      ),
    );
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> lines(String key) => field(
    key,
  ).text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  double number(String key) => double.parse(field(key).text);
  Widget input(
    String key,
    String label, {
    bool numeric = false,
    bool integer = false,
    int maxLines = 1,
    bool optional = false,
    double min = 0,
    double max = 100000000,
    int? maxLength,
  }) => TextFormField(
    controller: field(key),
    enabled: !busy && !(key == 'id' && widget.record != null),
    maxLines: maxLines,
    maxLength: maxLength,
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: maxLines > 1,
    ),
    validator: (v) {
      final text = (v ?? '').trim();
      if (text.isEmpty) return optional ? null : 'Enter $label';
      if (key == 'id' && !RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(text)) {
        return 'Use 1–80 letters, numbers, hyphens or underscores';
      }
      if ((key == 'imageUrl' || key == 'imageUrls') &&
          !text
              .split('\n')
              .every((s) => Uri.tryParse(s.trim())?.scheme == 'https')) {
        return 'Use HTTPS image URLs';
      }
      if (numeric) {
        final n = double.tryParse(text);
        if (n == null ||
            !n.isFinite ||
            n < min ||
            n > max ||
            (integer && n != n.roundToDouble())) {
          return integer
              ? 'Enter a whole number from $min to $max'
              : 'Enter a number from $min to $max';
        }
      }
      return null;
    },
  );
  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    if (package &&
        (lines('includes').isEmpty || lines('includes').length > 20)) {
      setState(() => error = 'Enter 1–20 inclusions.');
      return;
    }
    if (categories.isEmpty) {
      setState(() => error = 'Select at least one category.');
      return;
    }
    final data = <String, dynamic>{
      'imageUrl': field('imageUrl').text.trim(),
      'customImage': true,
      'rating': number('rating'),
      'active': active,
      'categories': categories.map((c) => c.name).toList(),
    };
    if (package) {
      final plan = <Map<String, dynamic>>[];
      for (final line in lines('dayPlan')) {
        final split = line.split('|');
        final activities = split.length == 2
            ? split[1]
                  .split(';')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList()
            : <String>[];
        if (split.length != 2 ||
            split.first.trim().isEmpty ||
            split.first.trim().length > 120 ||
            activities.isEmpty ||
            activities.length > 4 ||
            activities.any((s) => s.length > 120)) {
          setState(
            () => error =
                'Each day needs: Day title | Activity one; Activity two (1–4 activities, up to 120 characters each).',
          );
          return;
        }
        plan.add({
          'day': plan.length + 1,
          'title': split.first.trim(),
          'activities': activities,
        });
      }
      if (plan.length != number('durationDays').toInt() ||
          plan.fold<int>(0, (n, d) => n + (d['activities'] as List).length) >
              60) {
        setState(
          () => error =
              'Add one day-plan line per trip day, with at most 60 activities in total.',
        );
        return;
      }
      data.addAll({
        'title': field('title').text.trim(),
        'destination': field('destination').text.trim(),
        'pricePerPerson': number('pricePerPerson'),
        'currency': 'INR',
        'durationDays': number('durationDays').toInt(),
        'includes': lines('includes'),
        'isHot': hot,
        'dayPlan': plan,
      });
    } else {
      data.addAll({
        'name': field('name').text.trim(),
        'country': field('country').text.trim(),
        'region': field('region').text.trim(),
        'description': field('description').text.trim(),
        'bestSeason': field('bestSeason').text.trim(),
        'group': group,
        'budgetPerDay': number('budgetPerDay'),
        'budgetCurrency': 'INR',
        'reviewCount': number('reviewCount').toInt(),
        'suggestedMinutes': number('suggestedMinutes').toInt(),
        'popularity': number('popularity').toInt(),
      });
      for (final key in [
        'imageUrls',
        'highlights',
        'attractions',
        'activities',
        'travelTips',
      ]) {
        data[key] = lines(key);
      }
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .saveListing(
            widget.section,
            field('id').text.trim(),
            data,
            create: widget.record == null,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = backendMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        '${widget.record == null ? 'Add' : 'Edit'} ${package ? 'package' : 'destination'}',
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Catalogue details',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Published listings appear immediately in Explore. Inactive listings stay available here for editing.',
              ),
              const SizedBox(height: 24),
              if ((widget.record?.data[package
                      ? 'currency'
                      : 'budgetCurrency']) ==
                  'USD')
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Legacy USD amount converted using the sample rate ₹85 per USD. Review the INR amount before saving.',
                  ),
                ),
              ...[
                input('id', 'Listing ID', maxLength: 80),
                if (package) ...[
                  input('title', 'Package title', maxLength: 120),
                  input('destination', 'Destination', maxLength: 150),
                ] else ...[
                  input('name', 'Place name', maxLength: 120),
                  input('country', 'Country', maxLength: 100),
                  input('region', 'Region', optional: true, maxLength: 100),
                  input(
                    'description',
                    'Description',
                    maxLines: 3,
                    maxLength: 2000,
                  ),
                ],
                input('imageUrl', 'Cover photo HTTPS URL'),
                input('rating', 'Sample rating (0–5)', numeric: true, max: 5),
                if (package) ...[
                  input(
                    'pricePerPerson',
                    'Price per traveler (INR)',
                    numeric: true,
                    min: 1,
                  ),
                  input(
                    'durationDays',
                    'Number of days',
                    numeric: true,
                    integer: true,
                    min: 1,
                    max: 30,
                  ),
                  input('includes', 'Inclusions (one per line)', maxLines: 3),
                  input(
                    'dayPlan',
                    'Day plans (one line per day: Title | Activity; Activity)',
                    maxLines: 6,
                  ),
                ] else ...[
                  input(
                    'budgetPerDay',
                    'Daily budget per traveler (INR)',
                    numeric: true,
                  ),
                  input(
                    'reviewCount',
                    'Sample review count',
                    numeric: true,
                    integer: true,
                    max: 10000000,
                  ),
                  input(
                    'popularity',
                    'Popularity score',
                    numeric: true,
                    integer: true,
                    max: 10000000,
                  ),
                  input(
                    'suggestedMinutes',
                    'Suggested visit duration (minutes)',
                    numeric: true,
                    integer: true,
                    min: 15,
                    max: 600,
                  ),
                  input('bestSeason', 'Best season', optional: true),
                  input(
                    'imageUrls',
                    'Gallery HTTPS URLs (one per line)',
                    optional: true,
                    maxLines: 3,
                  ),
                  for (final key in [
                    'highlights',
                    'attractions',
                    'activities',
                    'travelTips',
                  ])
                    input(
                      key,
                      '${key == 'travelTips' ? 'Travel tips' : key} (one per line)',
                      optional: true,
                      maxLines: 3,
                    ),
                  DropdownButtonFormField<String>(
                    initialValue: group,
                    decoration: const InputDecoration(labelText: 'Place group'),
                    items: PlaceGroup.values
                        .map(
                          (g) => DropdownMenuItem(
                            value: g.name,
                            child: Text(g.label),
                          ),
                        )
                        .toList(),
                    onChanged: busy ? null : (v) => setState(() => group = v!),
                  ),
                ],
              ].expand((w) => [w, const SizedBox(height: 16)]),
              Text(
                'Categories',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: PlaceCategory.values
                    .map(
                      (c) => FilterChip(
                        label: Text(c.label),
                        selected: categories.contains(c),
                        onSelected: busy
                            ? null
                            : (selected) => setState(() {
                                if (selected) {
                                  categories.add(c);
                                } else {
                                  categories.remove(c);
                                }
                              }),
                      ),
                    )
                    .toList(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Published / active'),
                value: active,
                onChanged: busy ? null : (v) => setState(() => active = v),
              ),
              if (package)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hot deal'),
                  value: hot,
                  onChanged: busy ? null : (v) => setState(() => hot = v),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton.icon(
                onPressed: busy ? null : save,
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(busy ? 'Saving…' : 'Save listing'),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    ),
  );
}
