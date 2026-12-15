import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swr/disa_api.dart';
import 'package:swr/landscapes.dart';
import 'package:swr/main.dart';
import 'package:swr/vietnam_discovery.dart';

final _strip = find.byType(VietnamDiscoveryStrip);
final _stripList = find.descendant(of: _strip, matching: find.byType(ListView));

Finder _assetOnBanner(String fileName) => find.descendant(
  of: find.byType(LandscapeSlideshow),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is LandscapeImage &&
        widget.landscape.asset.endsWith('/$fileName.jpg'),
  ),
);

Future<void> _showDashboard(
  WidgetTester tester, {
  String role = 'Traveler',
  Size size = const Size(390, 850),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final api = DisaApi(
    client: MockClient((_) async => http.Response('[]', 200)),
  );
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      home: Dashboard(
        api: api,
        session: Session({
          'userId': 'traveler-id',
          'fullName': 'Minh Anh',
          'email': 'traveler@example.test',
          'role': role,
          'accessToken': 'test-token',
        }),
        onLogout: () {},
      ),
    ),
  );
  await tester.pump();
}

Future<void> _showDiscovery(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    _strip,
    320,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
}

void main() {
  testWidgets('The welcome banner rotates on every role dashboard', (
    tester,
  ) async {
    for (final role in ['Traveler', 'Partner', 'Manager', 'Admin']) {
      await _showDashboard(tester, role: role);
      expect(find.text('Xin chào, Minh Anh!'), findsOneWidget);
      expect(_assetOnBanner('ha_long'), findsOneWidget);
      final bannerSize = tester.getSize(find.byType(LandscapeSlideshow));

      await tester.pump(const Duration(milliseconds: 5500));
      expect(_assetOnBanner('ha_long'), findsOneWidget);
      expect(_assetOnBanner('trang_an'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 750));
      expect(_assetOnBanner('ha_long'), findsNothing);
      expect(tester.getSize(find.byType(LandscapeSlideshow)), bannerSize);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('Photos move to the right, wrap and stay paused after dragging', (
    tester,
  ) async {
    await _showDashboard(tester);
    await _showDiscovery(tester);
    final list = tester.widget<ListView>(_stripList);
    final scroll = list.controller!;
    final cycle = list.itemExtent! * vietnamLandscapes.length;

    scroll.jumpTo(cycle + 20);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(scroll.offset, closeTo(cycle + 8, .1));

    scroll.jumpTo(cycle + 2);
    await tester.pump(const Duration(milliseconds: 250));
    expect(scroll.offset, closeTo(2 * cycle - 4, .1));

    await tester.tap(find.byTooltip('Tạm dừng dải ảnh'));
    await tester.pump();
    final offsetBeforeDrag = scroll.offset;
    await tester.drag(_stripList, const Offset(-130, 0));
    await tester.pumpAndSettle();
    final offsetAfterDrag = scroll.offset;
    expect(offsetAfterDrag, greaterThan(offsetBeforeDrag));
    await tester.pump(const Duration(seconds: 1));
    expect(scroll.offset, offsetAfterDrag);
    expect(find.byTooltip('Tiếp tục dải ảnh'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tapping a strip photo opens all 11 bundled landscapes', (
    tester,
  ) async {
    await _showDashboard(tester);
    await _showDiscovery(tester);
    final list = tester.widget<ListView>(_stripList);
    final originalOffset = list.itemExtent! * vietnamLandscapes.length;
    list.controller!.jumpTo(originalOffset);
    await tester.pump();
    await tester.tap(find.text('Vịnh Hạ Long').hitTestable().first);
    await tester.pumpAndSettle();

    final page = find.byType(VietnamDiscoveryPage);
    expect(page, findsOneWidget);
    final grid = find.descendant(of: page, matching: find.byType(SliverGrid));
    expect(tester.widget<SliverGrid>(grid).delegate.estimatedChildCount, 11);
    expect(find.widgetWithText(AppBar, 'Khám phá Việt Nam'), findsOneWidget);
    expect(find.text('Vịnh Hạ Long'), findsOneWidget);
    final pageScroll = find.descendant(
      of: page,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Phú Quốc'),
      260,
      scrollable: pageScroll,
    );
    expect(find.text('Bãi Sao'), findsOneWidget);
    expect(
      find.descendant(
        of: page,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is LandscapeImage &&
              widget.landscape.asset.endsWith('/phu_quoc.jpg'),
        ),
      ),
      findsOneWidget,
    );

    final offsetWhileCovered = list.controller!.offset;
    await tester.pump(const Duration(seconds: 2));
    expect(list.controller!.offset, offsetWhileCovered);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(_strip, findsOneWidget);
  });

  testWidgets(
    'The discovery page rotates its banner and shows only the 11 landscapes',
    (tester) async {
      await _showDashboard(tester);
      final placesTile = find.text('Khám phá địa điểm');
      await tester.ensureVisible(placesTile);
      await tester.pump();
      await tester.tap(placesTile);
      await tester.pumpAndSettle();

      final page = find.byType(VietnamDiscoveryPage);
      expect(page, findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Khám phá địa điểm'), findsOneWidget);
      expect(_assetOnBanner('ha_long'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 5500));
      expect(_assetOnBanner('trang_an'), findsOneWidget);
      final photos = find.descendant(
        of: page,
        matching: find.byType(SliverGrid),
      );
      expect(
        tester.widget<SliverGrid>(photos).delegate.estimatedChildCount,
        vietnamLandscapes.length,
      );

      final first = vietnamLandscapes.first;
      await tester.tap(find.text(first.name));
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: dialog, matching: find.text(first.detail)),
        findsOneWidget,
      );
      final image = tester.widget<LandscapeImage>(
        find.descendant(of: dialog, matching: find.byType(LandscapeImage)),
      );
      expect(image.landscape.asset, first.asset);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();

      final pageScroll = find.descendant(
        of: page,
        matching: find.byType(Scrollable),
      );
      final scroll = tester.state<ScrollableState>(pageScroll).position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pump();
      expect(find.text(vietnamLandscapes.last.name), findsOneWidget);
      for (final place in store.places) {
        expect(find.text(place), findsNothing);
      }
    },
  );

  testWidgets(
    'Partner place management lists places from backend API',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 850);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final api = DisaApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response(
              '{"data":{"userId":"partner-id","fullName":"Partner","email":"partner@example.test","role":"Partner","accessToken":"test-token"}}',
              200,
              headers: {'Content-Type': 'application/json; charset=utf-8'},
            );
          }
          if (request.url.path == '/api/partner/places') {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode([
                  {
                    'id': 'p1',
                    'name': 'Cafe Xanh Nguyễn Huệ',
                    'region': 'TP. Hồ Chí Minh',
                    'category': 'Ẩm thực',
                    'moderationStatus': 'Approved',
                  },
                ]),
              ),
              200,
              headers: {'Content-Type': 'application/json; charset=utf-8'},
            );
          }
          if (request.url.path == '/api/partner/vouchers/usage') {
            return http.Response(
              '{"totalVouchers":1,"approvedVouchers":1,"totalRedeemed":0,"totalUsed":0,"recentUsages":[]}',
              200,
              headers: {'Content-Type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response('[]', 200);
        }),
      );
      addTearDown(api.close);
      final session = await api.login('partner@example.test', 'password');
      await tester.pumpWidget(
        MaterialApp(
          home: Dashboard(
            api: api,
            session: session,
            onLogout: () {},
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Quản lý địa điểm'));
      await tester.pumpAndSettle();

      expect(find.byType(VietnamDiscoveryPage), findsNothing);
      expect(find.text('Cafe Xanh Nguyễn Huệ'), findsOneWidget);
    },
  );

  testWidgets('Reduced motion leaves the strip manual and the banner static', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _showDashboard(tester, size: const Size(320, 850));
    await tester.pump(const Duration(seconds: 6));
    expect(_assetOnBanner('ha_long'), findsOneWidget);
    expect(_assetOnBanner('trang_an'), findsNothing);
    await _showDiscovery(tester);
    expect(find.byTooltip('Tạm dừng dải ảnh'), findsNothing);
    final scrollable = find.descendant(
      of: _stripList,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    await tester.drag(_stripList, const Offset(-130, 0));
    await tester.pumpAndSettle();
    final offset = position.pixels;
    expect(offset, greaterThan(0));
    await tester.pump(const Duration(seconds: 1));
    expect(position.pixels, offset);
    expect(tester.takeException(), isNull);
  });
}
