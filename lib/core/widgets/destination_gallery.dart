import 'dart:async';
import 'package:flutter/material.dart';
import 'travel_ui.dart';

/// Uses catalogue photos only. Older records can keep their single imageUrl.
class DestinationGallery extends StatefulWidget {
  const DestinationGallery({
    super.key,
    required this.images,
    required this.label,
    this.heroTag,
  });
  final List<String> images;
  final String label;
  final String? heroTag;

  @override
  State<DestinationGallery> createState() => _DestinationGalleryState();
}

class _DestinationGalleryState extends State<DestinationGallery>
    with WidgetsBindingObserver {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;
  bool _touching = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          _touching ||
          !_foreground ||
          widget.images.length < 2 ||
          !_controller.hasClients ||
          MediaQuery.of(context).disableAnimations ||
          !TickerMode.valuesOf(context).enabled ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      _goTo((_index + 1) % widget.images.length);
    });
  }

  void _goTo(int page) => _controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeInOut,
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images.isEmpty ? [''] : widget.images;
    return Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerDown: (_) => _touching = true,
          onPointerUp: (_) => _touching = false,
          onPointerCancel: (_) => _touching = false,
          child: PageView.builder(
            controller: _controller,
            itemCount: images.length,
            onPageChanged: (value) => setState(() => _index = value),
            itemBuilder: (_, i) {
              final image = Semantics(
                label: '${widget.label}, photo ${i + 1} of ${images.length}',
                image: true,
                child: TravelImage(url: images[i], width: double.infinity),
              );
              return i == 0 && widget.heroTag != null
                  ? Hero(tag: widget.heroTag!, child: image)
                  : image;
            },
          ),
        ),
        if (images.length > 1)
          Positioned(
            left: 16,
            right: 16,
            bottom: 8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Previous photo',
                  onPressed: () =>
                      _goTo((_index - 1 + images.length) % images.length),
                  icon: const Icon(Icons.chevron_left),
                ),
                const SizedBox(width: 8),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      '${_index + 1} / ${images.length}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Next photo',
                  onPressed: () => _goTo((_index + 1) % images.length),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
