import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend_widgets.dart';
import '../../../core/widgets/travel_ui.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../home/domain/models/destination_model.dart';
import '../data/travel_repository.dart';
import '../data/visited_repository.dart';
import '../domain/travel_preferences.dart';
import 'visit_dialog.dart';

class VisitedPlacesScreen extends ConsumerStatefulWidget {
  const VisitedPlacesScreen({super.key});
  @override
  ConsumerState<VisitedPlacesScreen> createState() => _VisitedPlacesState();
}

class _VisitedPlacesState extends ConsumerState<VisitedPlacesScreen> {
  String query = '';
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  final removing = <String>{};
  Future<void> remove(VisitRecord visit) async {
    if (removing.contains(visit.id)) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remove visit?'),
        content: Text(visit.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep visit'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    setState(() => removing.add(visit.id));
    await runAction(
      context,
      () => ref.read(visitedRepositoryProvider).remove(uid, visit.id),
    );
    if (mounted) setState(() => removing.remove(visit.id));
  }

  @override
  Widget build(BuildContext context) {
    final visits = ref.watch(visitedProvider);
    final places = ref.watch(destinationsProvider).valueOrNull ?? [];
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Visited places')),
      body: visits.when(
        loading: () => const Center(child: BackendStatus()),
        error: (e, stack) => Center(
          child: BackendStatus(
            error: e,
            onRetry: () => ref.invalidate(visitedProvider),
          ),
        ),
        data: (records) {
          final visible = records
              .where(
                (r) => '${r.name} ${r.country} ${r.note}'
                    .toLowerCase()
                    .contains(query),
              )
              .toList();
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    '${records.length} places • ${records.map((v) => v.country).toSet().length} countries',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Search your visits',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _search.clear();
                                setState(() => query = '');
                              },
                            ),
                    ),
                    onChanged: (s) =>
                        setState(() => query = s.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 16),
                  if (visible.isEmpty)
                    const EmptyTravelState(
                      icon: Icons.beenhere_outlined,
                      title: 'Collect places, keep memories',
                      message:
                          'Open a destination to record your visit, or try another search.',
                    ),
                  for (final visit in visible)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.place_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    visit.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                ),
                              ],
                            ),
                            Text('${visit.country} • ${shortDate(visit.date)}'),
                            if (visit.rating > 0)
                              Text('Your rating: ${visit.rating}/5'),
                            if (visit.note.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Text(visit.note),
                              ),
                            if (visit.spent > 0)
                              Text(
                                'Spent: ${money(visit.spent, visit.currency)}',
                              ),
                            Wrap(
                              children: [
                                TextButton.icon(
                                  onPressed: () {
                                    final match = places
                                        .where((p) => p.id == visit.id)
                                        .firstOrNull;
                                    final place =
                                        match ??
                                        DestinationModel(
                                          id: visit.id,
                                          name: visit.name,
                                          country: visit.country,
                                          imageUrl: '',
                                          rating: 0,
                                          reviewCount: 0,
                                          budgetCurrency: visit.currency,
                                        );
                                    editVisit(context, place, visit);
                                  },
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit visit'),
                                ),
                                TextButton.icon(
                                  onPressed: removing.contains(visit.id)
                                      ? null
                                      : () => remove(visit),
                                  icon: const Icon(Icons.delete_outline),
                                  label: Text(
                                    removing.contains(visit.id)
                                        ? 'Removing…'
                                        : 'Remove',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
