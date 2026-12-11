import 'dart:async';

import 'package:flutter/material.dart';

class Landscape {
  const Landscape(this.name, this.detail, this._fileName);

  final String name, detail, _fileName;

  String get asset => 'assets/login_landscapes/$_fileName.jpg';
}

const vietnamLandscapes = [
  Landscape('Vịnh Hạ Long', 'Quảng Ninh', 'ha_long'),
  Landscape('Tràng An', 'Ninh Bình', 'trang_an'),
  Landscape('Mù Cang Chải', 'Ruộng bậc thang', 'mu_cang_chai'),
  Landscape('Hà Giang', 'Đèo Mã Pì Lèng', 'ha_giang'),
  Landscape('Huế', 'Đại Nội', 'hue'),
  Landscape('Phong Nha', 'Cửa động Phong Nha', 'phong_nha'),
  Landscape('Phố cổ Hội An', 'Sông Thu Bồn', 'hoi_an'),
  Landscape('Quy Nhơn', 'Bãi Kỳ Co', 'quy_nhon'),
  Landscape('Đà Lạt', 'Hồ Xuân Hương', 'da_lat'),
  Landscape('Cần Thơ', 'Chợ nổi Cái Răng', 'can_tho'),
  Landscape('Phú Quốc', 'Bãi Sao', 'phu_quoc'),
];

class LandscapeImage extends StatelessWidget {
  const LandscapeImage({
    super.key,
    required this.landscape,
    required this.fallback,
    this.cacheWidth,
  });

  final Landscape landscape;
  final Widget fallback;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) => Image.asset(
    landscape.asset,
    fit: BoxFit.cover,
    alignment: const Alignment(0, .25),
    cacheWidth: cacheWidth,
    excludeFromSemantics: true,
    frameBuilder: (_, child, frame, loaded) =>
        frame != null || loaded ? child : fallback,
    errorBuilder: (_, _, _) => fallback,
  );
}

class LandscapeSlideshow extends StatefulWidget {
  const LandscapeSlideshow({super.key, required this.fallback});

  final Widget fallback;

  @override
  State<LandscapeSlideshow> createState() => _LandscapeSlideshowState();
}

class _LandscapeSlideshowState extends State<LandscapeSlideshow>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _interval = Duration(milliseconds: 5500);

  late final AnimationController _fade;
  late final Animation<double> _opacity;
  Timer? _timer;
  int _current = 0;
  int? _previous;
  late bool _foreground;
  bool _currentRoute = true;
  bool _reduceMotion = false;

  int get _next => (_current + 1) % vietnamLandscapes.length;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    final lifecycle = binding.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    binding.addObserver(this);
    _fade =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 700),
          value: 1,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && _previous != null) {
            setState(() => _previous = null);
          }
        });
    _opacity = _fade.drive(CurveTween(curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    _reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    _syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMotion();
  }

  void _syncMotion() {
    if (!_foreground || !_currentRoute || _reduceMotion) {
      _timer?.cancel();
      _timer = null;
      _fade.stop();
      if (_reduceMotion) {
        _previous = null;
        _current = 0;
        _fade.value = 1;
      }
      return;
    }
    if (_timer != null) return;
    if (_previous != null) _fade.forward();
    _preloadNext();
    _timer = Timer.periodic(_interval, (_) {
      setState(() {
        _previous = _current;
        _current = _next;
      });
      _fade.forward(from: 0);
      _preloadNext();
    });
  }

  void _preloadNext() {
    unawaited(
      precacheImage(
        AssetImage(vietnamLandscapes[_next].asset),
        context,
        onError: (_, _) {},
      ),
    );
  }

  Widget _photo(int index) => LandscapeImage(
    landscape: vietnamLandscapes[index],
    fallback: widget.fallback,
  );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_previous case final previous?)
        KeyedSubtree(key: ValueKey(previous), child: _photo(previous)),
      FadeTransition(
        key: ValueKey(_current),
        opacity: _opacity,
        child: _photo(_current),
      ),
    ],
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _fade.dispose();
    super.dispose();
  }
}
