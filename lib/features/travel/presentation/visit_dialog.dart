import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend_widgets.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../home/domain/models/destination_model.dart';
import '../data/visited_repository.dart';
import '../domain/travel_preferences.dart';

Future<void> editVisit(
  BuildContext context,
  DestinationModel place, [
  VisitRecord? old,
]) => showDialog<void>(
  context: context,
  builder: (_) => VisitDialog(place: place, existing: old),
);

class VisitDialog extends ConsumerStatefulWidget {
  const VisitDialog({super.key, required this.place, this.existing});
  final DestinationModel place;
  final VisitRecord? existing;
  @override
  ConsumerState<VisitDialog> createState() => _VisitDialogState();
}

class _VisitDialogState extends ConsumerState<VisitDialog> {
  final form = GlobalKey<FormState>();
  late final note = TextEditingController(text: widget.existing?.note ?? '');
  late final spent = TextEditingController(
    text: '${widget.existing?.spent ?? 0}',
  );
  late DateTime date =
      widget.existing?.date ??
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  late int rating = widget.existing?.rating ?? 0;
  late String currency =
      widget.existing?.currency ?? widget.place.budgetCurrency;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    note.dispose();
    spent.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(visitedRepositoryProvider)
          .save(
            uid,
            widget.place,
            VisitRecord(
              id: widget.place.id,
              name: widget.place.name,
              country: widget.place.country,
              date: date,
              rating: rating,
              note: note.text,
              spent: double.parse(spent.text),
              currency: currency,
            ),
          );
      if (mounted) {
        showMessage(context, 'Visit saved.');
        Navigator.pop(context);
      }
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
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text('Visited ${widget.place.name}'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Visit date'),
                  subtitle: Text(shortDate(date)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: busy
                      ? null
                      : () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: date,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null && mounted) {
                            setState(() => date = picked);
                          }
                        },
                ),
                DropdownButtonFormField<int>(
                  initialValue: rating,
                  decoration: const InputDecoration(labelText: 'Your rating'),
                  items: List.generate(
                    6,
                    (i) => DropdownMenuItem(
                      value: i,
                      child: Text(i == 0 ? 'Not rated' : '$i / 5'),
                    ),
                  ),
                  onChanged: busy ? null : (v) => setState(() => rating = v!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: note,
                  enabled: !busy,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Your memory / tips',
                  ),
                ),
                DropdownButtonFormField<String>(
                  initialValue: currency,
                  decoration: const InputDecoration(
                    labelText: 'Amount currency',
                  ),
                  items: ['INR', 'USD']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: busy ? null : (v) => setState(() => currency = v!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: spent,
                  enabled: !busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Total amount spent (optional; 0 if unknown)',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || !n.isFinite || n < 0 || n > 100000000
                        ? 'Enter a valid amount'
                        : null;
                  },
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(error!),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Saving…' : 'Save visit'),
        ),
      ],
    ),
  );
}
