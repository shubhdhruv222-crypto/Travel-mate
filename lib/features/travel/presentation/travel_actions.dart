import '../../../core/router/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend_widgets.dart';
import '../../../core/widgets/travel_ui.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../home/domain/models/package_model.dart';
import '../data/travel_repository.dart';
import '../domain/travel_preferences.dart';
import '../../planner/presentation/itinerary_editor_screen.dart';

final favoriteWritesProvider = StateProvider<Set<String>>((ref) => <String>{});

Future<void> toggleFavorite(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  final uid = ref.read(currentUserProvider)?.uid;
  if (uid == null || ref.read(favoriteWritesProvider).contains(id)) return;
  final writes = ref.read(favoriteWritesProvider.notifier);
  final repository = ref.read(travelRepositoryProvider);
  writes.state = {...writes.state, id};
  try {
    await runAction(context, () => repository.toggleFavorite(uid, id));
  } finally {
    writes.state = {...writes.state}..remove(id);
  }
}

void showPackage(BuildContext context, PackageModel package) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BookingSheet(package: package),
  );
}

class BookingSheet extends ConsumerStatefulWidget {
  const BookingSheet({super.key, required this.package});
  final PackageModel package;
  @override
  ConsumerState<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<BookingSheet> {
  int travelers = 1;
  DateTime? departure;
  bool busy = false;
  String? requestId;
  String? error;
  bool attempted = false;
  Future<void> _book() async {
    if (busy) return;
    if (departure == null) {
      setState(() => error = 'Choose a departure date.');
      return;
    }
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    final repo = ref.read(travelRepositoryProvider);
    requestId ??= repo.newBookingId(uid);
    setState(() {
      busy = true;
      attempted = true;
      error = null;
    });
    try {
      await repo.requestBooking(
        uid: uid,
        requestId: requestId!,
        package: widget.package,
        departure: departure!,
        travelers: travelers,
      );
      if (!mounted) return;
      showMessage(context, 'Booking request saved. No payment has been taken.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = backendMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.package;
    return PopScope(
      canPop: !busy,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: TravelImage(
                url: p.imageUrl,
                width: double.infinity,
                height: 180,
              ),
            ),
            const SizedBox(height: 20),
            Text(p.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('${p.destination} • ${p.durationLabel}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final included in p.includes)
                  InfoPill(icon: Icons.check_circle_outline, label: included),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${money(p.pricePerPerson, p.currency)} per person',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (p.dayPlan.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Ready-made day-by-day itinerary'),
                children: [
                  for (final day in p.dayPlan)
                    ListTile(
                      title: Text('Day ${day.day}: ${day.title}'),
                      subtitle: Text(day.activities.join('\n')),
                    ),
                ],
              ),
            OutlinedButton.icon(
              clipBehavior: Clip.antiAlias,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
              ),
              onPressed: busy
                  ? null
                  : () {
                      final navigationContext = Navigator.of(context).context;
                      Navigator.pop(context);
                      pushAppScreen<void>(
                        navigationContext,
                        ItineraryEditorScreen(package: p),
                      );
                    },
              icon: const Icon(Icons.edit_calendar),
              label: const Text('Customize as my itinerary'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Departure date'),
              subtitle: Text(
                departure == null
                    ? 'Select a date'
                    : '${departure!.day}/${departure!.month}/${departure!.year}',
              ),
              trailing: const Icon(Icons.calendar_month),
              onTap: busy || attempted
                  ? null
                  : () async {
                      final now = DateTime.now();
                      final tomorrow = DateTime(
                        now.year,
                        now.month,
                        now.day + 1,
                      );
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: departure ?? tomorrow,
                        firstDate: tomorrow,
                        lastDate: tomorrow.add(const Duration(days: 364)),
                      );
                      if (picked != null && mounted) {
                        setState(() => departure = picked);
                      }
                    },
            ),
            Row(
              children: [
                const Expanded(child: Text('Travelers')),
                IconButton(
                  onPressed: busy || attempted || travelers == 1
                      ? null
                      : () => setState(() => travelers--),
                  tooltip: 'Remove traveler',
                  icon: const Icon(Icons.remove),
                ),
                Text('$travelers'),
                IconButton(
                  onPressed: busy || attempted || travelers == 10
                      ? null
                      : () => setState(() => travelers++),
                  tooltip: 'Add traveler',
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Text(
              'Total estimate: ${money(p.pricePerPerson * travelers, p.currency)}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const Text(
              'This saves a travel request. It does not reserve flights or hotels, confirm availability, or process payment.',
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                clipBehavior: Clip.antiAlias,
                style: ElevatedButton.styleFrom(
                  elevation: 2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                ),
                onPressed: busy ? null : _book,
                child: Text(
                  busy
                      ? 'Saving…'
                      : attempted
                      ? 'Retry same request'
                      : 'Request booking',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
