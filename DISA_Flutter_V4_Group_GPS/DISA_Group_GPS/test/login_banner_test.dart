import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:swr/disa_api.dart';
import 'package:swr/landscapes.dart';
import 'package:swr/main.dart';

final _slideshow = find.byType(LandscapeSlideshow);

Finder _photo(String name) => find.descendant(
  of: _slideshow,
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName ==
            'assets/login_landscapes/$name.jpg',
  ),
);

Future<void> _openLogin(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 850);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final api = DisaApi(client: MockClient((_) => throw StateError('Offline')));
  addTearDown(api.close);
  await tester.pumpWidget(DisaApp(api: api));
}

class _MissingLandscapeBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    if (key == 'assets/login_landscapes/ha_long.jpg') {
      throw FlutterError('Missing landscape');
    }
    return rootBundle.load(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('The login banner crossfades above the existing form', (
    tester,
  ) async {
    await _openLogin(tester);
    final bounds = tester.getRect(_slideshow);
    final emailField = find.byType(TextField).first;
    final formTop = tester.getTopLeft(emailField);
    expect(bounds.bottom, lessThan(formTop.dy));
    expect(find.text('DISA'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(_photo('ha_long'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 5400));
    expect(_photo('trang_an'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_photo('ha_long'), findsOneWidget);
    expect(_photo('trang_an'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 350));
    final fade = tester.widget<FadeTransition>(
      find.descendant(of: _slideshow, matching: find.byType(FadeTransition)),
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));

    await tester.pump(const Duration(milliseconds: 500));
    expect(_photo('ha_long'), findsNothing);
    expect(_photo('trang_an'), findsOneWidget);
    expect(tester.getRect(_slideshow), bounds);
    expect(tester.getTopLeft(emailField), formTop);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Registration continues the same rotating banner', (
    tester,
  ) async {
    await _openLogin(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Tạo tài khoản mới'));
    await tester.pump();
    expect(find.text('Quay lại đăng nhập'), findsOneWidget);
    expect(_photo('ha_long'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2500));
    expect(_photo('trang_an'), findsOneWidget);
  });

  testWidgets(
    'The slideshow pauses in the background and behind another route',
    (tester) async {
      await _openLogin(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 6));
      expect(_photo('ha_long'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 750));
      expect(_photo('trang_an'), findsOneWidget);
      final navigator = Navigator.of(tester.element(_slideshow));
      navigator.push<void>(MaterialPageRoute(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 6));
      navigator.pop();
      await tester.pumpAndSettle();
      expect(_photo('trang_an'), findsOneWidget);
      expect(_photo('mu_cang_chai'), findsNothing);
    },
  );

  testWidgets('Reduced motion keeps the lead photo on the login screen', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _openLogin(tester);
    await tester.pump(const Duration(seconds: 12));
    expect(_photo('ha_long'), findsOneWidget);
    expect(_photo('trang_an'), findsNothing);
  });

  testWidgets('A failed login photo uses the offline illustration', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultAssetBundle(
          bundle: _MissingLandscapeBundle(),
          child: const LandscapeSlideshow(fallback: TravelArt()),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(TravelArt), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('All 11 login photos can be decoded from the bundled assets', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final photos = manifest.listAssets().where(
      (asset) =>
          asset.startsWith('assets/login_landscapes/') &&
          asset.endsWith('.jpg'),
    );
    expect(photos, hasLength(11));
    for (final asset in photos) {
      final bytes = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        targetWidth: 128,
      );
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(frame.image.height), reason: asset);
      frame.image.dispose();
      codec.dispose();
    }
  });
}
