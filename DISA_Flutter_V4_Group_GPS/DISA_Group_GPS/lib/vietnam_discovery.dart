import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'landscapes.dart';

const _title = 'Khám phá Việt Nam';

class VietnamDiscoveryStrip extends StatefulWidget {
  const VietnamDiscoveryStrip({
    super.key,
    required this.fallback,
    required this.onOpen,
  });

  final Widget fallback;
  final VoidCallback onOpen;

  @override
  State<VietnamDiscoveryStrip> createState() => _VietnamDiscoveryStripState();
}

class _VietnamDiscoveryStripState extends State<VietnamDiscoveryStrip>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _cardWidth = 240.0;
  static const _gap = 12.0;
  static const _itemExtent = _cardWidth + _gap;
  static const _pixelsPerSecond = 24.0;

  late final ScrollController _scroll;
  late final Ticker _ticker;
  late bool _foreground;
  bool _currentRoute = true;
  bool _reduceMotion = false;
  bool _paused = false;
  final _pointers = <int>{};
  Duration? _lastFrame;

  double get _cycle => _itemExtent * vietnamLandscapes.length;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    final lifecycle = binding.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    binding.addObserver(this);
    _ticker = createTicker(_advance);
    _scroll = ScrollController(
      initialScrollOffset: _cycle,
      onAttach: (position) =>
          position.isScrollingNotifier.addListener(_syncTicker),
      onDetach: (position) =>
          position.isScrollingNotifier.removeListener(_syncTicker),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    _reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  void _syncTicker() {
    final motionAllowed = _foreground && _currentRoute && !_reduceMotion;
    final userIsScrolling =
        _pointers.isNotEmpty ||
        (_scroll.hasClients && _scroll.position.isScrollingNotifier.value);
    if (motionAllowed && !_paused && !userIsScrolling) {
      if (!_ticker.isActive) _ticker.start();
    } else {
      _ticker.stop();
      _lastFrame = null;
    }
  }

  void _advance(Duration elapsed) {
    final previous = _lastFrame;
    _lastFrame = elapsed;
    if (previous == null || !_scroll.hasClients) return;
    final position = _scroll.position;
    if (!position.hasContentDimensions) return;
    final distance =
        _pixelsPerSecond * (elapsed - previous).inMicroseconds / 1000000;
    if (distance == 0) return;

    // Every copy has identical card and gap widths at the join.
    position.jumpTo(_cycle + (position.pixels - distance) % _cycle);
  }

  void _endPointer(PointerEvent event) {
    _pointers.remove(event.pointer);
    _syncTicker();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_scroll.hasClients) {
      _scroll.position.isScrollingNotifier.removeListener(_syncTicker);
    }
    _scroll.dispose();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scrollBehavior = ScrollConfiguration.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                style: const ButtonStyle(
                  alignment: Alignment.centerLeft,
                  padding: WidgetStatePropertyAll(EdgeInsets.zero),
                ),
                onPressed: widget.onOpen,
                child: Text(
                  _title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (!_reduceMotion)
              IconButton(
                tooltip: _paused ? 'Tiếp tục dải ảnh' : 'Tạm dừng dải ảnh',
                onPressed: () {
                  setState(() => _paused = !_paused);
                  _syncTicker();
                },
                icon: Icon(
                  _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                ),
              ),
            IconButton(
              tooltip: 'Xem tất cả ảnh',
              onPressed: widget.onOpen,
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 150 + _captionHeight(context),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final copies = _reduceMotion
                  ? 1
                  : 2 + (constraints.maxWidth / _cycle).ceil();
              return Listener(
                onPointerDown: (event) {
                  _pointers.add(event.pointer);
                  _syncTicker();
                },
                onPointerUp: _endPointer,
                onPointerCancel: _endPointer,
                child: ScrollConfiguration(
                  behavior: scrollBehavior.copyWith(
                    dragDevices: {
                      ...scrollBehavior.dragDevices,
                      PointerDeviceKind.mouse,
                    },
                  ),
                  child: ListView.builder(
                    key: PageStorageKey(
                      _reduceMotion ? 'vietnam-manual' : 'vietnam-strip',
                    ),
                    controller: _reduceMotion ? null : _scroll,
                    scrollDirection: Axis.horizontal,
                    itemExtent: _itemExtent,
                    itemCount: vietnamLandscapes.length * copies,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(right: _gap),
                      child: _LandscapeCard(
                        landscape:
                            vietnamLandscapes[index % vietnamLandscapes.length],
                        fallback: widget.fallback,
                        onTap: widget.onOpen,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class VietnamDiscoveryPage extends StatelessWidget {
  const VietnamDiscoveryPage({
    super.key,
    required this.title,
    required this.header,
    required this.fallback,
  });

  final String title;
  final Widget header, fallback;

  void _showLandscape(BuildContext context, Landscape landscape) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(landscape.name),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 180,
              child: LandscapeImage(landscape: landscape, fallback: fallback),
            ),
            const SizedBox(height: 12),
            Text(landscape.detail),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1060),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = 12.0;
              const padding = 16.0;
              final width = constraints.maxWidth - 2 * padding;
              final textScale = MediaQuery.textScalerOf(context).scale(17) / 17;
              final minCardWidth = math.max(150.0, 145 * textScale);
              final columns = math.max(
                1,
                math.min(4, ((width + gap) / (minCardWidth + gap)).floor()),
              );
              final cardWidth = (width - (columns - 1) * gap) / columns;
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      padding,
                      padding,
                      padding,
                      18,
                    ),
                    sliver: SliverToBoxAdapter(child: header),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      padding,
                      0,
                      padding,
                      padding,
                    ),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: gap,
                        mainAxisSpacing: gap,
                        mainAxisExtent:
                            cardWidth * .66 + _captionHeight(context),
                      ),
                      itemCount: vietnamLandscapes.length,
                      itemBuilder: (context, index) {
                        final landscape = vietnamLandscapes[index];
                        return _LandscapeCard(
                          landscape: landscape,
                          fallback: fallback,
                          onTap: () => _showLandscape(context, landscape),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

double _captionHeight(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context);
  return 24 + 2 * scale.scale(17) + 2 * scale.scale(13);
}

class _LandscapeCard extends StatelessWidget {
  const _LandscapeCard({
    required this.landscape,
    required this.fallback,
    required this.onTap,
  });

  final Landscape landscape;
  final Widget fallback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => LandscapeImage(
              landscape: landscape,
              fallback: fallback,
              cacheWidth: math.max(
                1,
                (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                landscape.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                landscape.detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 13,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}
