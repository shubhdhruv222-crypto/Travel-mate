import 'package:flutter/material.dart';
import 'widgets/planner_form_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend_widgets.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../home/domain/models/destination_model.dart';
import '../../home/domain/models/package_model.dart';
import '../../travel/data/travel_repository.dart';
import '../../travel/domain/travel_preferences.dart';
import '../data/planner_repository.dart';
import '../domain/itinerary_model.dart';

class ItineraryEditorScreen extends ConsumerStatefulWidget {
  const ItineraryEditorScreen({
    super.key,
    this.tripId,
    this.package,
    this.place,
  });
  final String? tripId;
  final PackageModel? package;
  final DestinationModel? place;
  @override
  ConsumerState<ItineraryEditorScreen> createState() => _ItineraryEditorState();
}

class _ItineraryEditorState extends ConsumerState<ItineraryEditorScreen> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(), destination = TextEditingController();
  final days = TextEditingController(), people = TextEditingController();
  final budget = TextEditingController(), base = TextEditingController();
  final transport = TextEditingController(), food = TextEditingController();
  Itinerary? initial;
  DateTime date = DateTime.now().add(const Duration(days: 1));
  String currency = 'INR', style = 'solo', status = 'planned';
  List<TripStop> stops = [];
  bool loading = true, busy = false, dirty = false, allowExit = false;
  String? error;
  int currencyFieldVersion = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) {
      setState(() {
        loading = false;
        error = 'Please sign in again.';
      });
      return;
    }
    try {
      final repo = ref.read(plannerRepositoryProvider);
      final id = widget.tripId ?? repo.newId(uid);
      final trip = widget.tripId != null
          ? await repo.load(uid, id)
          : widget.package != null
          ? itineraryFromPackage(id, widget.package!, date)
          : widget.place != null
          ? itineraryForPlace(id, widget.place!, date)
          : Itinerary(id: id, title: '', destination: '', startDate: date);
      if (!mounted) return;
      initial = trip;
      title.text = trip.title;
      destination.text = trip.destination;
      days.text = '${trip.dayCount}';
      people.text = '${trip.travelers}';
      budget.text = '${trip.budget}';
      base.text = '${trip.baseCost}';
      transport.text = '${trip.transportCost}';
      food.text = '${trip.foodCost}';
      setState(() {
        date = trip.startDate;
        currency = trip.currency;
        style = trip.travelStyle;
        status = trip.status;
        stops = [...trip.stops];
        loading = false;
        error = null;
        dirty = widget.package != null || widget.place != null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = backendMessage(e);
        });
      }
    }
  }

  @override
  void dispose() {
    for (final controller in [
      title,
      destination,
      days,
      people,
      budget,
      base,
      transport,
      food,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  double amount(TextEditingController c) {
    final n = double.tryParse(c.text);
    return n != null && n.isFinite ? n : 0;
  }

  Itinerary draft() => Itinerary(
    id: initial!.id,
    title: title.text,
    destination: destination.text,
    startDate: date,
    dayCount: int.tryParse(days.text) ?? 0,
    travelers: int.tryParse(people.text) ?? 0,
    budget: amount(budget),
    currency: currency,
    travelStyle: style,
    status: status,
    packageId: initial!.packageId,
    baseCost: amount(base),
    transportCost: amount(transport),
    foodCost: amount(food),
    revision: initial!.revision,
    stops: [...stops],
  );
  Future<bool> _confirmExit() async {
    if (busy) return false;
    if (!dirty) return true;
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Discard unsaved changes?'),
            content: const Text(
              'Your last saved itinerary will remain available.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Keep editing'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Discard'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _leave() async {
    if (await _confirmExit() && mounted) {
      setState(() => allowExit = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> _save() async {
    if (busy || initial == null || !form.currentState!.validate()) return;
    final trip = draft(), uid = ref.read(currentUserProvider)?.uid;
    final validation = trip.validate();
    if (validation != null) {
      setState(() => error = validation);
      return;
    }
    if (uid == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(plannerRepositoryProvider).save(uid, trip);
      if (!mounted) return;
      setState(() {
        busy = false;
        dirty = false;
        allowExit = true;
      });
      showMessage(context, 'Itinerary saved.');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = backendMessage(e);
        });
      }
    }
  }

  Future<void> _currency(String value) async {
    if (value == currency) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Reset amounts for the new currency?'),
        content: const Text(
          'Budget and all estimates will reset to zero. Enter new amounts; this app does not convert exchange rates.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep currency'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Reset amounts'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() {
        currency = value;
        dirty = true;
        for (final c in [budget, base, transport, food]) {
          c.text = '0';
        }
        stops = stops.map((s) => s.copyWith(costPerPerson: 0)).toList();
      });
    }
    if (mounted) setState(() => currencyFieldVersion++);
  }

  Future<void> _editStop([TripStop? stop]) async {
    if (stops.length >= 60 && stop == null) {
      showMessage(context, 'You can add up to 60 stops.');
      return;
    }
    final count = (int.tryParse(days.text) ?? 3).clamp(1, 30);
    final ordered = draft().orderedStops;
    final last = ordered.isEmpty ? null : ordered.last;
    final day = last == null
        ? 1
        : last.endMinutes + 150 <= 1440
        ? last.day.clamp(1, count)
        : (last.day + 1).clamp(1, count);
    final start =
        last != null && day == last.day && last.endMinutes + 150 <= 1440
        ? last.endMinutes + 30
        : 540;
    final value = await showDialog<TripStop>(
      context: context,
      builder: (_) => StopDialog(
        initial:
            stop ??
            TripStop(
              id: 'stop_${DateTime.now().microsecondsSinceEpoch}',
              day: day,
              name: '',
              startMinutes: start,
            ),
        dayCount: count,
        currency: currency,
        places: ref.read(destinationsProvider).valueOrNull ?? [],
      ),
    );
    if (value != null && mounted) {
      setState(() {
        stops = [...stops.where((s) => s.id != value.id), value];
        dirty = true;
      });
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool integer = false,
    int? maximum,
    bool numeric = false,
    int? length,
  }) => PlannerFieldLabel(
    label: label,
    child: Semantics(
      label: label,
      child: TextFormField(
        controller: controller,
        enabled: !busy,
        maxLength: length,
        keyboardType: numeric || integer
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: plannerFieldDecoration(
          context,
          hint: numeric
              ? '0.00'
              : integer
              ? 'Enter a number'
              : controller == title
              ? 'e.g. A week in Goa'
              : 'City, region or country',
        ),
        validator: (value) {
          if (integer) {
            final n = int.tryParse(value ?? '');
            return n == null || n < 1 || n > maximum!
                ? 'Enter 1–$maximum'
                : null;
          }
          if (numeric) {
            final n = double.tryParse(value ?? '');
            return n == null || !n.isFinite || n < 0 || n > 10000000
                ? 'Enter a valid nonnegative amount'
                : null;
          }
          return (value ?? '').trim().length < 2
              ? 'Enter at least 2 characters'
              : null;
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final current = initial == null ? null : draft();
    return PopScope(
      canPop: allowExit || (!busy && !dirty),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            widget.tripId == null ? 'Create itinerary' : 'Edit itinerary',
          ),
          leading: IconButton(
            onPressed: busy ? null : _leave,
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            TextButton(
              onPressed: loading || busy || initial == null ? null : _save,
              child: Text(busy ? 'Saving…' : 'Save'),
            ),
          ],
        ),
        body: loading
            ? const Center(child: BackendStatus())
            : initial == null
            ? Center(
                child: BackendStatus(message: error, onRetry: _load),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      PlannerFormCard(
                        child: Form(
                          key: form,
                          onChanged: () {
                            if (!loading) setState(() => dirty = true);
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trip basics',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Give your journey a name and choose your dates.',
                              ),
                              const SizedBox(height: 24),
                              _field(title, 'Trip title', length: 80),
                              const SizedBox(height: 16),
                              _field(
                                destination,
                                'Where are you going?',
                                length: 150,
                              ),
                              const SizedBox(height: 16),
                              PlannerDateField(
                                child: ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.calendar_month),
                                  title: const Text('Start date'),
                                  subtitle: Text(shortDate(date)),
                                  trailing: const Icon(Icons.edit_calendar),
                                  onTap: busy
                                      ? null
                                      : () async {
                                          final picked = await showDatePicker(
                                            context: context,
                                            initialDate: date,
                                            firstDate: DateTime(2000),
                                            lastDate: DateTime(2099, 12, 31),
                                          );
                                          if (picked != null && mounted) {
                                            setState(() {
                                              date = picked;
                                              dirty = true;
                                            });
                                          }
                                        },
                                ),
                              ),
                              PlannerDateField(
                                child: ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.event_available_outlined,
                                  ),
                                  title: const Text('End date'),
                                  subtitle: Text(
                                    shortDate(
                                      DateTime(
                                        date.year,
                                        date.month,
                                        date.day +
                                            (int.tryParse(days.text) ?? 1)
                                                .clamp(1, 30) -
                                            1,
                                      ),
                                    ),
                                  ),
                                  trailing: const Icon(Icons.edit_calendar),
                                  onTap: busy
                                      ? null
                                      : () async {
                                          final start = DateTime(
                                            date.year,
                                            date.month,
                                            date.day,
                                          );
                                          final picked = await showDatePicker(
                                            context: context,
                                            initialDate: start.add(
                                              Duration(
                                                days:
                                                    (int.tryParse(days.text) ??
                                                            1)
                                                        .clamp(1, 30) -
                                                    1,
                                              ),
                                            ),
                                            firstDate: start,
                                            lastDate: start.add(
                                              const Duration(days: 29),
                                            ),
                                          );
                                          if (picked != null && mounted) {
                                            setState(() {
                                              days.text =
                                                  '${DateTime.utc(picked.year, picked.month, picked.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays + 1}';
                                              dirty = true;
                                            });
                                          }
                                        },
                                ),
                              ),
                              LayoutBuilder(
                                builder: (context, box) {
                                  final width = box.maxWidth < 550
                                      ? box.maxWidth
                                      : (box.maxWidth - 16) / 2;
                                  return Wrap(
                                    spacing: 16,
                                    runSpacing: 16,
                                    children: [
                                      SizedBox(
                                        width: width,
                                        child: _field(
                                          days,
                                          'Days (up to 30)',
                                          integer: true,
                                          maximum: 30,
                                        ),
                                      ),
                                      SizedBox(
                                        width: width,
                                        child: _field(
                                          people,
                                          'Travelers (up to 20)',
                                          integer: true,
                                          maximum: 20,
                                        ),
                                      ),
                                      SizedBox(
                                        width: width,
                                        child: PlannerChoiceGroup(
                                          label: 'Who is traveling?',
                                          options: const {
                                            'solo': 'Solo',
                                            'couple': 'Couple',
                                            'friends': 'Friends',
                                            'family': 'Family',
                                            'other': 'Other',
                                          },
                                          value: style,
                                          onChanged: busy
                                              ? null
                                              : (s) => setState(() {
                                                  style = s;
                                                  dirty = true;
                                                }),
                                        ),
                                      ),
                                      SizedBox(
                                        width: width,
                                        child: PlannerFieldLabel(
                                          label: 'Budget currency',
                                          child: DropdownButtonFormField<String>(
                                            isExpanded: true,
                                            key: ValueKey(
                                              '$currency/$currencyFieldVersion',
                                            ),
                                            initialValue: currency,
                                            decoration: plannerFieldDecoration(
                                              context,
                                              hint: 'Select currency',
                                            ),
                                            items: ['INR', 'USD']
                                                .map(
                                                  (s) => DropdownMenuItem(
                                                    value: s,
                                                    child: Text(s),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: busy
                                                ? null
                                                : (s) => _currency(s!),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: width,
                                        child: _field(
                                          budget,
                                          'Budget for the whole group',
                                          numeric: true,
                                        ),
                                      ),
                                      SizedBox(
                                        width: width,
                                        child: PlannerChoiceGroup(
                                          label: 'Trip status',
                                          options: const {
                                            'planned': 'Planned',
                                            'completed': 'Completed',
                                          },
                                          value: status,
                                          onChanged: busy
                                              ? null
                                              : (s) => setState(() {
                                                  status = s;
                                                  dirty = true;
                                                }),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 24),
                              const Divider(height: 32),
                              Text(
                                'Estimated costs per traveler',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Enter costs for the whole trip. Activity costs are added from your stops.',
                              ),
                              const SizedBox(height: 16),
                              _field(
                                base,
                                'Accommodation / package base',
                                numeric: true,
                              ),
                              const SizedBox(height: 16),
                              _field(
                                transport,
                                'Travel and local transport',
                                numeric: true,
                              ),
                              const SizedBox(height: 16),
                              _field(
                                food,
                                'Food and other expenses',
                                numeric: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Group estimate: ${money(current!.totalEstimate, currency)}',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                current.budgetRemaining < 0
                                    ? 'Over budget by ${money(-current.budgetRemaining, currency)}'
                                    : 'Budget remaining: ${money(current.budgetRemaining, currency)}',
                                style: TextStyle(
                                  color: current.budgetRemaining < 0
                                      ? Theme.of(context).colorScheme.error
                                      : Theme.of(context).colorScheme.secondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Planning estimates only. Add your own current prices and leave time for travel between stops.',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Day-by-day plan',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          FilledButton.icon(
                            style: itineraryActionStyle(context),
                            clipBehavior: Clip.antiAlias,
                            onPressed: busy ? null : () => _editStop(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add stop'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (stops.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'Add a place or your own activity. Choose the day, start time, duration and cost.',
                            ),
                          ),
                        ),
                      for (final entry in current.orderedStops)
                        Card(
                          child: ListTile(
                            leading: CircleAvatar(child: Text('${entry.day}')),
                            title: Text(entry.name),
                            subtitle: Text(
                              '${clockTime(entry.startMinutes)}–${clockTime(entry.endMinutes)} • ${money(entry.costPerPerson, currency)} / person\n${entry.location}${entry.note.isEmpty ? '' : '\n${entry.note}'}',
                            ),
                            isThreeLine: true,
                            onTap: busy ? null : () => _editStop(entry),
                            trailing: IconButton(
                              tooltip: 'Remove stop',
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      stops.removeWhere(
                                        (s) => s.id == entry.id,
                                      );
                                      dirty = true;
                                    }),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ),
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
                      const SizedBox(height: 16),
                      FilledButton(
                        style: itineraryActionStyle(context),
                        clipBehavior: Clip.antiAlias,
                        onPressed: busy ? null : _save,
                        child: Text(busy ? 'Saving…' : 'Save itinerary'),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class StopDialog extends StatefulWidget {
  const StopDialog({
    super.key,
    required this.initial,
    required this.dayCount,
    required this.currency,
    required this.places,
  });
  final TripStop initial;
  final int dayCount;
  final String currency;
  final List<DestinationModel> places;
  @override
  State<StopDialog> createState() => _StopDialogState();
}

class _StopDialogState extends State<StopDialog> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.initial.name);
  late final location = TextEditingController(text: widget.initial.location);
  late final duration = TextEditingController(
    text: '${widget.initial.durationMinutes}',
  );
  late final cost = TextEditingController(
    text: '${widget.initial.costPerPerson}',
  );
  late final note = TextEditingController(text: widget.initial.note);
  late int day = widget.initial.day.clamp(1, widget.dayCount);
  late int start = widget.initial.startMinutes;
  late String destinationId = widget.initial.destinationId;
  String? error;
  @override
  void dispose() {
    for (final c in [name, location, duration, cost, note]) {
      c.dispose();
    }
    super.dispose();
  }

  void save() {
    if (!form.currentState!.validate()) return;
    final minutes = int.parse(duration.text), amount = double.parse(cost.text);
    if (start + minutes > 1440) {
      setState(() => error = 'This stop must finish by midnight.');
      return;
    }
    Navigator.pop(
      context,
      TripStop(
        id: widget.initial.id,
        day: day,
        name: name.text.trim(),
        location: location.text.trim(),
        destinationId: destinationId,
        startMinutes: start,
        durationMinutes: minutes,
        costPerPerson: amount,
        note: note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Plan a stop'),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.places.isNotEmpty)
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Choose a catalogue place (optional)',
                  ),
                  isExpanded: true,
                  items: widget.places
                      .map(
                        (p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            p.location,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    final p = widget.places.firstWhere((p) => p.id == id);
                    name.text = p.name;
                    location.text = p.location;
                    setState(() {
                      destinationId = p.id;
                      duration.text = '${p.suggestedMinutes}';
                    });
                  },
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: name,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Place or activity name',
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a name' : null,
              ),
              TextFormField(
                controller: location,
                maxLength: 150,
                decoration: const InputDecoration(labelText: 'Location / area'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: day,
                decoration: const InputDecoration(labelText: 'Day'),
                items: List.generate(
                  widget.dayCount,
                  (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text('Day ${i + 1}'),
                  ),
                ),
                onChanged: (v) => setState(() => day = v!),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start time'),
                subtitle: Text(clockTime(start)),
                trailing: const Icon(Icons.schedule),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: start ~/ 60,
                      minute: start % 60,
                    ),
                  );
                  if (t != null && mounted) {
                    setState(() => start = t.hour * 60 + t.minute);
                  }
                },
              ),
              TextFormField(
                controller: duration,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Time at this stop (minutes)',
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null || n < 15 || n > 1440
                      ? 'Enter 15–1440 minutes'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: cost,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Estimated cost per person (${widget.currency})',
                ),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  return n == null || !n.isFinite || n < 0 || n > 10000000
                      ? 'Enter a valid cost'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: note,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes / travel buffer',
                ),
              ),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        style: itineraryActionStyle(context),
        clipBehavior: Clip.antiAlias,
        onPressed: save,
        child: const Text('Save stop'),
      ),
    ],
  );
}
