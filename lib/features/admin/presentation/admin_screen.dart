import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/backend/backend_widgets.dart';
import '../../../core/backend/firebase_providers.dart';
import '../../travel/domain/travel_preferences.dart';
import '../data/admin_repository.dart';
import 'listing_editor.dart';
import 'admin_booking_card.dart';
import 'admin_user_records.dart';
import 'admin_dashboard.dart';
import '../domain/admin_work.dart';
import '../../auth/presentation/providers/auth_notifier.dart';
import '../../auth/presentation/providers/auth_state.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key, this.initialSection = 'overview'});
  final String initialSection;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(adminAccessProvider)
      .when(
        skipLoadingOnRefresh: false,
        skipLoadingOnReload: false,
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (error, _) => Scaffold(
          appBar: AppBar(title: const Text('Admin panel')),
          body: Center(
            child: BackendStatus(
              error: error,
              onRetry: () => ref.invalidate(adminAccessProvider),
            ),
          ),
        ),
        data: (allowed) => allowed
            ? _AdminWorkspace(initialSection: initialSection)
            : Scaffold(
                appBar: AppBar(title: const Text('Admin access required')),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.admin_panel_settings_outlined,
                          size: 56,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Sign in with your administrator account to manage TravelMate.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => context.go('/home?tab=profile'),
                          child: const Text('Back to your account'),
                        ),
                        TextButton(
                          onPressed: () async {
                            await runAction(context, () async {
                              await ref
                                  .read(firebaseAuthProvider)
                                  .currentUser
                                  ?.getIdTokenResult(true);
                              ref.invalidate(adminAccessProvider);
                            });
                          },
                          child: const Text('Refresh access'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      );
}

class _AdminWorkspace extends ConsumerStatefulWidget {
  const _AdminWorkspace({required this.initialSection});
  final String initialSection;
  @override
  ConsumerState<_AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends ConsumerState<_AdminWorkspace> {
  int tab = 0;
  String search = '', status = 'All', sort = 'name';
  final searchController = TextEditingController();
  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  bool bulking = false;
  final selected = <String>{};
  final pending = <String>{};
  static const sections = [
    'Overview',
    'Destinations',
    'Packages',
    'Bookings',
    'Users',
  ];
  static const keys = ['', 'destinations', 'packages', 'bookings', 'users'];
  Future<void> edit(String section, [AdminRecord? row]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ListingEditor(section: section, record: row),
      ),
    );
  }

  Future<bool> confirm(String title, String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> action(
    AdminRecord row,
    Future<void> Function() operation,
  ) async {
    if (pending.contains(row.reference.path)) return;
    setState(() => pending.add(row.reference.path));
    await runAction(context, operation, success: 'Changes saved.');
    if (mounted) setState(() => pending.remove(row.reference.path));
  }

  static const icons = [
    Icons.space_dashboard_outlined,
    Icons.explore_outlined,
    Icons.luggage_outlined,
    Icons.fact_check_outlined,
    Icons.people_outline,
  ];
  int sectionIndex(String key) =>
      key == 'overview' ? 0 : keys.indexOf(key).clamp(0, keys.length - 1);
  @override
  void initState() {
    super.initState();
    tab = sectionIndex(widget.initialSection);
    sort = tab == 3 ? 'departure' : 'name';
  }

  @override
  void didUpdateWidget(covariant _AdminWorkspace old) {
    super.didUpdateWidget(old);
    final next = sectionIndex(widget.initialSection);
    if (next != tab) {
      tab = next;
      search = '';
      searchController.clear();
      status = 'All';
      sort = next == 3 ? 'departure' : 'name';
      selected.clear();
    }
  }

  void select(int next, {String filter = 'All'}) {
    setState(() {
      tab = next;
      search = '';
      searchController.clear();
      status = filter;
      sort = next == 3 ? 'departure' : 'name';
      selected.clear();
    });
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(
        Uri(
          path: '/admin',
          queryParameters: next == 0 ? null : {'section': keys[next]},
        ).toString(),
      );
    }
  }

  void toggle(AdminRecord row, bool chosen) {
    if (chosen && selected.length >= 100) {
      showMessage(context, 'Select at most 100 listings at a time.');
      return;
    }
    setState(() {
      if (chosen) {
        selected.add(row.reference.path);
      } else {
        selected.remove(row.reference.path);
      }
    });
  }

  void refresh() {
    for (final section in [
      'destinations',
      'packages',
      'bookings',
      'users',
      'activity',
    ]) {
      ref.invalidate(adminRecordsProvider(section));
    }
  }

  Future<void> bulk(List<AdminRecord> all, bool published) async {
    final chosen = all
        .where((r) => selected.contains(r.reference.path))
        .toList();
    if (chosen.isEmpty || bulking) return;
    if (!await confirm(
      '${published ? 'Publish' : 'Archive'} ${chosen.length} listings?',
      published
          ? 'Selected listings will become visible in Explore.'
          : 'Selected listings will be hidden from Explore. Personal records and bookings stay intact.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => bulking = true);
    var changed = 0;
    final success = await runAction(context, () async {
      changed = await ref
          .read(adminRepositoryProvider)
          .setPublished(chosen, published);
    });
    if (mounted) {
      setState(() {
        bulking = false;
        if (success) selected.clear();
      });
      if (success) showMessage(context, 'Updated $changed listings.');
    }
  }

  Future<void> signOut() async {
    await ref.read(authNotifierProvider.notifier).signOut();
    if (!mounted) return;
    final state = ref.read(authNotifierProvider);
    if (state is AuthError) {
      showMessage(context, state.message);
    } else {
      GoRouter.maybeOf(context)?.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = Theme.of(context).colorScheme;
    final rows = tab == 0 ? null : ref.watch(adminRecordsProvider(keys[tab]));
    return Theme(
      data: theme.copyWith(
        cardTheme: theme.cardTheme.copyWith(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('TravelMate Admin'),
          leading: IconButton(
            tooltip: 'View travel app',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go('/home?tab=profile'),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh data',
              icon: const Icon(Icons.refresh),
              onPressed: refresh,
            ),
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: ref.watch(authNotifierProvider) is AuthLoading
                  ? null
                  : signOut,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 1000;
            final content = Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: tab == 0
                    ? AdminDashboard(
                        onSection: (index, filter) =>
                            select(index, filter: filter),
                        onAdd: (section) => edit(section),
                      )
                    : _listingBody(rows!),
              ),
            );
            if (!wide) {
              return Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Row(
                      children: [
                        for (var i = 0; i < sections.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              avatar: Icon(icons[i], size: 18),
                              label: Text(sections[i]),
                              selected: tab == i,
                              onSelected: (_) => select(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(child: content),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 228,
                  color: const Color(0xFF111E34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CONTROL CENTRE',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Admin workspace',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      for (var i = 0; i < sections.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: tab == i
                                ? const Color(0xFF244470)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => select(i),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Icon(
                                      icons[i],
                                      size: 21,
                                      color: tab == i
                                          ? Colors.white
                                          : Colors.white60,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        sections[i],
                                        style: TextStyle(
                                          color: tab == i
                                              ? Colors.white
                                              : Colors.white70,
                                          fontWeight: tab == i
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 18,
                              color: Color(0xFF8AD9C4),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Admin access verified',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: content),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _listingBody(AsyncValue<List<AdminRecord>> rows) {
    final catalogue = tab == 1 || tab == 2;
    final options = <String, String>{
      'name': 'Name A–Z',
      'nameDesc': 'Name Z–A',
      if (catalogue) ...{
        'rating': 'Highest rating',
        'priceLow': 'INR estimate: low to high',
        'priceHigh': 'INR estimate: high to low',
      },
      if (tab == 3) 'departure': 'Earliest departure',
    };
    final filters = tab == 3
        ? <String, String>{
            'All': 'All requests',
            'requested': 'Awaiting review',
            'approved': 'Approved',
            'rejected': 'Declined',
            'cancelled': 'Cancelled',
          }
        : <String, String>{
            'All': 'All listings',
            'published': 'Published',
            'inactive': 'Inactive',
            if (tab == 2) 'hot': 'Hot deals',
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'MANAGEMENT / ${sections[tab].toUpperCase()}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  Text(
                    sections[tab],
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (catalogue)
                    FilledButton.icon(
                      onPressed: bulking ? null : () => edit(keys[tab]),
                      icon: const Icon(Icons.add),
                      label: Text(tab == 1 ? 'Add destination' : 'Add package'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, box) {
                  final searchField = TextField(
                    controller: searchController,
                    key: ValueKey(tab),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: tab == 4
                          ? 'Search names, email, phone or cities'
                          : 'Search titles, destinations or IDs',
                    ),
                    onChanged: (v) => setState(() {
                      search = v.trim().toLowerCase();
                      selected.clear();
                    }),
                  );
                  final sortField = DropdownButtonFormField<String>(
                    key: ValueKey('$tab/$sort'),
                    initialValue: sort,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Sort by'),
                    items: options.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(
                              e.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => sort = v!),
                  );
                  return box.maxWidth < 620
                      ? Column(
                          children: [
                            searchField,
                            const SizedBox(height: 12),
                            sortField,
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: searchField),
                            const SizedBox(width: 12),
                            SizedBox(width: 260, child: sortField),
                          ],
                        );
                },
              ),
              if (tab != 4)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: filters.entries
                        .map(
                          (e) => ChoiceChip(
                            label: Text(e.value),
                            selected: status == e.key,
                            onSelected: (_) => setState(() {
                              status = e.key;
                              selected.clear();
                            }),
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: rows.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: BackendStatus(
                error: e,
                onRetry: () => ref.invalidate(adminRecordsProvider(keys[tab])),
              ),
            ),
            data: (all) {
              final visible = filterAdminRecords(
                all,
                section: keys[tab],
                query: search,
                status: status,
                sort: sort,
              );
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${visible.length} ${visible.length == 1 ? 'record' : 'records'}',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        if (catalogue) ...[
                          TextButton(
                            onPressed: bulking
                                ? null
                                : () => setState(() {
                                    if (selected.isNotEmpty) {
                                      selected.clear();
                                    } else {
                                      selected.addAll(
                                        visible
                                            .take(100)
                                            .map((r) => r.reference.path),
                                      );
                                    }
                                  }),
                            child: Text(
                              selected.isEmpty
                                  ? 'Select visible'
                                  : 'Clear selection',
                            ),
                          ),
                          if (selected.isNotEmpty) ...[
                            Text('${selected.length} selected'),
                            OutlinedButton.icon(
                              onPressed: bulking || pending.isNotEmpty
                                  ? null
                                  : () => bulk(all, true),
                              icon: const Icon(
                                Icons.publish_outlined,
                                size: 18,
                              ),
                              label: const Text('Publish selected'),
                            ),
                            OutlinedButton.icon(
                              onPressed: bulking || pending.isNotEmpty
                                  ? null
                                  : () => bulk(all, false),
                              icon: const Icon(
                                Icons.archive_outlined,
                                size: 18,
                              ),
                              label: const Text('Archive selected'),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  if (bulking) const LinearProgressIndicator(),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.search_off, size: 40),
                                const SizedBox(height: 12),
                                const Text('No matching records.'),
                                if (search.isNotEmpty || status != 'All')
                                  TextButton(
                                    onPressed: () => setState(() {
                                      search = '';
                                      searchController.clear();
                                      status = 'All';
                                      selected.clear();
                                    }),
                                    child: const Text('Clear filters'),
                                  ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            itemCount: visible.length,
                            itemBuilder: (_, i) => record(visible[i]),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget record(AdminRecord row) {
    if (tab == 3) {
      return AdminBookingCard(key: ValueKey(row.reference.path), record: row);
    }
    final d = row.data;
    final busy = bulking || pending.contains(row.reference.path);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (tab == 1 || tab == 2)
                  Checkbox(
                    value: selected.contains(row.reference.path),
                    onChanged: busy ? null : (v) => toggle(row, v == true),
                  ),
                Expanded(
                  child: Text(
                    row.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(
              'ID: ${row.id}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (tab == 1 || tab == 2) ...[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  Chip(
                    label: Text(d['active'] == true ? 'Published' : 'Inactive'),
                  ),
                  if (tab == 2 && d['isHot'] == true)
                    const Chip(label: Text('Hot deal')),
                  for (final c in (d['categories'] as List? ?? []))
                    Chip(label: Text(c.toString())),
                ],
              ),
              Text(
                tab == 2
                    ? '${d['destination']} • ${d['durationDays']} days • ${money((d['pricePerPerson'] as num?) ?? 0, d['currency'] as String? ?? 'INR')} / person'
                    : '${d['country']} • ${d['group']} • ${money((d['budgetPerDay'] as num?) ?? 0, d['budgetCurrency'] as String? ?? 'INR')} / day',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => edit(keys[tab], row),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (await confirm(
                              d['active'] == true
                                  ? 'Archive listing?'
                                  : 'Publish listing?',
                              d['active'] == true
                                  ? 'This hides the listing from Explore. Existing user records stay intact.'
                                  : 'Make this listing visible in Explore?',
                            )) {
                              if (!mounted) return;
                              await action(row, () async {
                                await ref
                                    .read(adminRepositoryProvider)
                                    .setPublished([row], d['active'] != true);
                              });
                            }
                          },
                    child: Text(d['active'] == true ? 'Archive' : 'Publish'),
                  ),
                  if (d['active'] != true)
                    TextButton.icon(
                      onPressed: busy
                          ? null
                          : () async {
                              if (await confirm(
                                'Delete inactive listing?',
                                'This permanently deletes the catalogue listing. Existing bookings and personal records are kept.',
                              )) {
                                if (!mounted) return;
                                await action(
                                  row,
                                  () => ref
                                      .read(adminRepositoryProvider)
                                      .deleteListing(row),
                                );
                              }
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                ],
              ),
            ] else ...[
              if ((d['email']?.toString() ?? '').isNotEmpty)
                Text(d['email'].toString()),
              Text('City: ${d['city'] ?? '—'} • Phone: ${d['phone'] ?? '—'}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => editProfile(row),
                    child: const Text('Edit profile'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => AdminUserRecordsScreen(user: row),
                      ),
                    ),
                    child: const Text('View trips & activity'),
                  ),
                  for (final entry in const {
                    'bookings': 'Bookings',
                    'wishlist': 'Wishlist',
                  }.entries)
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => AdminUserRecordsScreen(
                            user: row,
                            initialSection: entry.key,
                          ),
                        ),
                      ),
                      child: Text(entry.value),
                    ),
                ],
              ),
            ],
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  Future<void> editProfile(AdminRecord row) async {
    final name = TextEditingController(text: row.title),
        phone = TextEditingController(text: row.data['phone'] as String? ?? ''),
        city = TextEditingController(text: row.data['city'] as String? ?? '');
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: const Text('Edit user profile'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: form,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                      ),
                      validator: (v) => (v ?? '').trim().length < 2
                          ? 'Enter at least two characters'
                          : null,
                    ),
                    TextFormField(
                      controller: phone,
                      maxLength: 30,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    TextFormField(
                      controller: city,
                      maxLength: 100,
                      decoration: const InputDecoration(labelText: 'City'),
                    ),
                    if (error != null) Text(error!),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      update(() => saving = true);
                      try {
                        await ref
                            .read(adminRepositoryProvider)
                            .updateProfile(
                              row,
                              name: name.text,
                              phone: phone.text,
                              city: city.text,
                            );
                        if (dialog.mounted) Navigator.pop(dialog);
                      } catch (e) {
                        if (dialog.mounted) {
                          update(() {
                            saving = false;
                            error = backendMessage(e);
                          });
                        }
                      }
                    },
              child: Text(saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
    // Controllers remain alive through the route's dismissal animation.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
    phone.dispose();
    city.dispose();
  }
}
