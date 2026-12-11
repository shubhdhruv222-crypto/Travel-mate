import 'package:flutter/material.dart';
import '../../../../core/widgets/travel_ui.dart';
import '../../domain/models/package_model.dart';

class PackageCard extends StatelessWidget {
  const PackageCard({super.key, required this.package, this.onTap});
  final PackageModel package;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 560;
          final image = Stack(
            children: [
              TravelImage(
                url: package.imageUrl,
                height: wide ? 200 : 170,
                width: wide ? 200 : double.infinity,
              ),
              if (package.isHot)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE617243B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Featured plan',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
            ],
          );
          final content = Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  package.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  package.destination,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    InfoPill(
                      icon: Icons.calendar_today_outlined,
                      label: '${package.durationDays} days',
                    ),
                    InfoPill(
                      icon: Icons.star_rounded,
                      label: package.rating.toStringAsFixed(1),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${package.formattedPrice} ${package.currency} / person',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: onTap,
                      child: const Text('View plan'),
                    ),
                  ],
                ),
              ],
            ),
          );
          return wide
              ? Row(
                  children: [
                    image,
                    Expanded(child: content),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [image, content],
                );
        },
      ),
    ),
  );
}
