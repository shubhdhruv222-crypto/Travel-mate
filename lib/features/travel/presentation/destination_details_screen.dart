import '../../../core/router/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/backend/backend_widgets.dart';
import '../../../core/widgets/travel_ui.dart';
import '../../../core/widgets/destination_gallery.dart';
import '../../home/domain/models/destination_model.dart';
import '../../home/presentation/widgets/destination_card.dart';
import '../../planner/presentation/itinerary_editor_screen.dart';
import '../data/travel_repository.dart';
import '../data/destination_photos.dart';
import '../data/visited_repository.dart';
import '../domain/travel_preferences.dart';
import 'recent_places_provider.dart';
import 'travel_actions.dart';
import 'visit_dialog.dart';

class DestinationDetailsScreen extends ConsumerStatefulWidget {
  const DestinationDetailsScreen({
    super.key,
    required this.place,
    this.heroTag,
  });
  final DestinationModel place;
  final String? heroTag;
  @override
  ConsumerState<DestinationDetailsScreen> createState() => _DetailsState();
}

class _DetailsState extends ConsumerState<DestinationDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(recentPlacesProvider.notifier).viewed(widget.place.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final scheme = Theme.of(context).colorScheme;
    final favorites = ref.watch(wishlistProvider);
    final visits = ref.watch(visitedProvider);
    final record = visits.valueOrNull
        ?.where((v) => v.id == place.id)
        .firstOrNull;
    final saved = favorites.valueOrNull?.contains(place.id) ?? false;
    final saving = ref.watch(favoriteWritesProvider).contains(place.id);
    final related =
        ref
            .watch(destinationsProvider)
            .valueOrNull
            ?.where(
              (p) =>
                  p.id != place.id &&
                  p.categories.any(place.categories.contains),
            )
            .take(6)
            .toList() ??
        [];

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => pushAppScreen<void>(
                    context,
                    ItineraryEditorScreen(place: place),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add to trip'),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                tooltip: saved
                    ? 'Remove from saved places'
                    : 'Save destination',
                onPressed: favorites.isLoading || favorites.hasError || saving
                    ? null
                    : () => toggleFavorite(context, ref, place.id),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    saved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey(saved),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 310,
            pinned: true,
            leading: Padding(
              padding: const EdgeInsets.all(4),
              child: IconButton.filledTonal(
                tooltip: 'Back',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: IconButton.filledTonal(
                  tooltip: 'Copy destination info',
                  icon: const Icon(Icons.ios_share_rounded),
                  onPressed: () => runAction(
                    context,
                    () => Clipboard.setData(
                      ClipboardData(
                        text:
                            '${place.location}\n${place.description}\n${place.budgetPerDay > 0 ? 'Estimated daily budget: ${money(place.budgetPerDay, place.budgetCurrency)}' : ''}',
                      ),
                    ),
                    success: 'Destination info copied.',
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  DestinationGallery(
                    images: place.galleryImages,
                    label: place.name,
                    heroTag: widget.heroTag,
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x2217243B),
                            Colors.transparent,
                            Color(0xBB17243B),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 62,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          place.country,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          InfoPill(
                            icon: Icons.star_rounded,
                            label:
                                '${place.rating.toStringAsFixed(1)} · ${place.reviewCount} catalogue reviews',
                          ),
                          InfoPill(
                            icon: Icons.explore_outlined,
                            label: place.group.label,
                          ),
                          for (final category in place.categories)
                            Chip(label: Text(category.label)),
                        ],
                      ),
                      const SectionTitle(title: 'A place worth a detour'),
                      if (place.region.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            place.region,
                            style: TextStyle(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      Text(
                        place.description.isEmpty
                            ? 'Create a personal itinerary around this destination and add the activities you want to experience.'
                            : place.description,
                      ),
                      const SectionTitle(title: 'Before you go'),
                      Card(
                        child: Column(
                          children: [
                            if (place.budgetPerDay > 0)
                              ListTile(
                                leading: Icon(
                                  Icons.wallet_outlined,
                                  color: scheme.primary,
                                ),
                                title: const Text('Estimated daily budget'),
                                subtitle: Text(
                                  '${money(place.budgetPerDay, place.budgetCurrency)} per traveler',
                                ),
                              ),
                            if (place.bestSeason.isNotEmpty)
                              ListTile(
                                leading: Icon(
                                  Icons.wb_sunny_outlined,
                                  color: scheme.primary,
                                ),
                                title: const Text('Best time to visit'),
                                subtitle: Text(place.bestSeason),
                              ),
                            ListTile(
                              leading: Icon(
                                Icons.schedule_rounded,
                                color: scheme.primary,
                              ),
                              title: const Text(
                                'Suggested time at your first stop',
                              ),
                              subtitle: Text(
                                '${place.suggestedMinutes} minutes',
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final section in [
                        ('Highlights', place.highlights),
                        ('Attractions', place.attractions),
                        ('Things to do', place.activities),
                        ('Travel tips', place.travelTips),
                      ])
                        if (section.$2.isNotEmpty) ...[
                          SectionTitle(title: section.$1),
                          for (final item in section.$2)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 20,
                                    color: scheme.secondary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(item)),
                                ],
                              ),
                            ),
                        ],
                      const SizedBox(height: 16),
                      Text(
                        'Catalogue ratings and costs are sample estimates. Check local travel information before your trip.',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (photosForDestination(
                        place.name,
                        place.country,
                      ).isNotEmpty)
                        TextButton.icon(
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Photo credits'),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Destination photos'),
                              content: SizedBox(
                                width: 480,
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        'Photos are resized and cropped to fit the gallery.',
                                      ),
                                      for (final photo in photosForDestination(
                                        place.name,
                                        place.country,
                                      )) ...[
                                        const SizedBox(height: 16),
                                        Text(
                                          photo.title,
                                          style: Theme.of(
                                            c,
                                          ).textTheme.titleSmall,
                                        ),
                                        Text(photo.credit),
                                        SelectableText(photo.source),
                                        SelectableText(photo.license),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(c),
                                  child: const Text('Close'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SectionTitle(title: 'Keep the memory'),
                      Card(
                        child: ListTile(
                          leading: Icon(
                            record == null
                                ? Icons.beenhere_outlined
                                : Icons.check_circle_rounded,
                            color: scheme.secondary,
                          ),
                          title: Text(
                            record == null
                                ? 'Have you been here?'
                                : 'Part of your travel story',
                          ),
                          subtitle: Text(
                            record == null
                                ? 'Record a visit, rating and memory.'
                                : 'Visited ${shortDate(record.date)}${record.rating > 0 ? ' · ${record.rating}/5' : ''}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: visits.isLoading || visits.hasError
                              ? null
                              : () => editVisit(context, place, record),
                        ),
                      ),
                      if (favorites.hasError)
                        BackendStatus(
                          error: favorites.error,
                          onRetry: () => ref.invalidate(wishlistProvider),
                        ),
                      if (visits.hasError)
                        BackendStatus(
                          error: visits.error,
                          onRetry: () => ref.invalidate(visitedProvider),
                        ),
                      if (related.isNotEmpty) ...[
                        const SectionTitle(title: 'More places with your vibe'),
                        SizedBox(
                          height: destinationCardExtent(context),
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: related.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 14),
                            itemBuilder: (_, i) => DestinationCard(
                              destination: related[i].copyWith(
                                isFavorite:
                                    favorites.valueOrNull?.contains(
                                      related[i].id,
                                    ) ??
                                    false,
                              ),
                              onFavoriteTap:
                                  favorites.isLoading || favorites.hasError
                                  ? null
                                  : () => toggleFavorite(
                                      context,
                                      ref,
                                      related[i].id,
                                    ),
                              onTap: () => pushAppScreen<void>(
                                context,
                                DestinationDetailsScreen(place: related[i]),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
