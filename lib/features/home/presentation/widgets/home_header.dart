import 'package:flutter/material.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.greeting,
    required this.name,
    required this.search,
    required this.onSearch,
    required this.avatar,
  });
  final String greeting, name;
  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, $name',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Where to next?',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ],
    );
    final field = TextField(
      key: const ValueKey('home-search'),
      controller: search,
      textInputAction: TextInputAction.search,
      onSubmitted: onSearch,
      decoration: InputDecoration(
        hintText: 'Search destinations',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: IconButton(
          tooltip: 'Search',
          icon: const Icon(Icons.arrow_forward_rounded),
          onPressed: () => onSearch(search.text),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 720 &&
            MediaQuery.textScalerOf(context).scale(1) < 1.5) {
          return Row(
            children: [
              SizedBox(width: 260, child: heading),
              const SizedBox(width: 20),
              Expanded(child: field),
              const SizedBox(width: 16),
              avatar,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: field),
                const SizedBox(width: 12),
                avatar,
              ],
            ),
          ],
        );
      },
    );
  }
}
