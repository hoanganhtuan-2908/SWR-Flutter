import 'dart:async';

import 'package:flutter/material.dart';

import 'disa_api.dart';
import 'group_trip.dart';
import 'itineraries.dart';
import 'landscapes.dart';
import 'partner_pages.dart';
import 'session_storage.dart';
import 'traveler_vouchers.dart';
import 'vietnam_discovery.dart';

void main() => runApp(const DisaApp());
const green = Color(0xff087F70);
const ink = Color(0xff172E38);
const canvas = Color(0xffF4F7FA);
const accents = [
  Color(0xff087F70),
  Color(0xff4263EB),
  Color(0xff9C36B5),
  Color(0xffE67700),
  Color(0xffD6336C),
  Color(0xff1971C2),
];
Color roleColor(String role) => switch (role) {
  'Admin' => const Color(0xff3454B4),
  'Manager' => const Color(0xff7543A6),
  'Partner' => const Color(0xff1E3A5F),
  _ => green,
};
String roleLabel(String role) => switch (role) {
  'Admin' => 'Quản trị hệ thống',
  'Manager' => 'Quản lý nội dung',
  'Partner' => 'Đối tác kinh doanh',
  _ => 'Khách du lịch',
};

// Offline vector artwork: no network or extra packages required.
class TravelArt extends StatelessWidget {
  const TravelArt({super.key, this.color = green, this.role = 'Traveler'});
  final Color color;
  final String role;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ArtPainter(color, role), size: Size.infinite);
}

class _ArtPainter extends CustomPainter {
  final Color color;
  final String role;
  _ArtPainter(this.color, this.role);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Paint();
    p.shader = LinearGradient(
      colors: [color, const Color(0xff17344B)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(Offset.zero & s);
    c.drawRect(Offset.zero & s, p);
    p.shader = null;
    p.color = Colors.white.withValues(alpha: .08);
    c.drawCircle(Offset(w * .82, h * .24), h * .6, p);
    c.drawCircle(Offset(w * .95, h * .85), h * .45, p);
    if (role == 'Traveler') {
      p.color = const Color(0xffFFD58A);
      c.drawCircle(Offset(w * .83, h * .24), h * .105, p);
      Path mountain(double a, double b, double d, double e, double f) => Path()
        ..moveTo(w * a, h)
        ..lineTo(w * b, h * d)
        ..lineTo(w * e, h * f)
        ..lineTo(w, h)
        ..close();
      p.color = const Color(0xff66CBB6);
      c.drawPath(mountain(.36, .72, .32, .87, .62), p);
      p.color = const Color(0xffB9E8D2);
      c.drawPath(mountain(.54, .84, .48, .95, .64), p);
      p.color = const Color(0xff146B72);
      c.drawPath(
        Path()
          ..moveTo(0, h)
          ..quadraticBezierTo(w * .58, h * .58, w, h * .85)
          ..lineTo(w, h)
          ..close(),
        p,
      );
      p.color = Colors.white.withValues(alpha: .65);
      p.strokeWidth = 2;
      p.style = PaintingStyle.stroke;
      c.drawPath(
        Path()
          ..moveTo(w * .68, h)
          ..quadraticBezierTo(w * .86, h * .8, w * .78, h * .65),
        p,
      );
      p.style = PaintingStyle.fill;
    } else {
      for (var i = 0; i < 4; i++) {
        p.color = Colors.white.withValues(alpha: .12 + i * .07);
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              w * (.65 + i * .075),
              h * (.72 - i * .13),
              w * .052,
              h * (.25 + i * .13),
            ),
            const Radius.circular(6),
          ),
          p,
        );
      }
      p.color = const Color(0xffFFD58A);
      p.style = PaintingStyle.stroke;
      p.strokeWidth = 3;
      c.drawPath(
        Path()
          ..moveTo(w * .64, h * .54)
          ..lineTo(w * .73, h * .44)
          ..lineTo(w * .81, h * .49)
          ..lineTo(w * .93, h * .22),
        p,
      );
      p.style = PaintingStyle.fill;
    }
  }

  @override
  bool shouldRepaint(covariant _ArtPainter old) =>
      old.color != color || old.role != role;
}

class LandmarkBanner extends StatelessWidget {
  const LandmarkBanner({super.key, this.fallback = const TravelArt()});

  final Widget fallback;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      LandscapeSlideshow(fallback: fallback),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xDD102B35), Color(0x44102B35)],
          ),
        ),
      ),
    ],
  );
}

class HeroPanel extends StatelessWidget {
  final String role, title, subtitle, detail;

  const HeroPanel({
    super.key,
    required this.role,
    required this.title,
    required this.subtitle,
    required this.detail,
  });
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(26),
    child: Stack(
      children: [
        Positioned.fill(
          child: LandmarkBanner(
            fallback: TravelArt(color: roleColor(role), role: role),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  roleLabel(role).toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xff17344B).withValues(alpha: .82),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  detail,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class Metric extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const Metric(this.label, this.value, this.icon, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 12, color: ink)),
        ],
      ),
    ),
  );
}

const accounts = {
  'customer@gmail.com': 'Traveler',
  'adminsystem@gmail.com': 'Admin',
  'managersystem@gmail.com': 'Manager',
  'partner@gmail.com': 'Partner',
};
final store = DemoStore();

class DemoStore extends ChangeNotifier {
  final places = <String>[
    'Bảo tàng Chứng tích Chiến tranh',
    'Bưu điện Thành phố',
    'Phố đi bộ Nguyễn Huệ',
  ];
  final vouchers = <Map<String, String>>[
    {'name': 'Giảm 20% cà phê', 'code': 'DISA20', 'status': 'Có sẵn'},
    {'name': 'Giảm 50.000đ ăn uống', 'code': 'DISA50', 'status': 'Có sẵn'},
  ];
  final requests = <Map<String, String>>[
    {'name': 'Cập nhật địa điểm Cafe Xanh', 'status': 'Chờ duyệt'},
  ];
  final partners = <Map<String, String>>[
    {'name': 'Cafe Xanh', 'status': 'Chờ duyệt'},
    {'name': 'Saigon Tour', 'status': 'Đã duyệt'},
  ];
  final users = accounts.keys
      .map((e) => {'name': e, 'status': 'Hoạt động', 'role': accounts[e]!})
      .toList();
  int points = 500;
  bool maintenance = false;
  void change(VoidCallback f) {
    f();
    notifyListeners();
  }
}

class DisaApp extends StatefulWidget {
  const DisaApp({super.key, this.api});

  final DisaApi? api;

  @override
  State<DisaApp> createState() => _DisaAppState();
}

class _DisaAppState extends State<DisaApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final DisaApi _api = widget.api ?? DisaApi();
  Session? _initialSession;

  @override
  void initState() {
    super.initState();
    _api.onSessionExpired = () => _logout(expired: true);
    if (widget.api == null) {
      final saved = loadSavedSession();
      if (saved != null) {
        _initialSession = saved;
        _api.restoreSession(saved);
        unawaited(_api.getProfile().catchError((Object _) => <String, dynamic>{}));
      }
    }
  }

  @override
  void dispose() {
    _api.onSessionExpired = null;
    if (widget.api == null) _api.close();
    super.dispose();
  }

  void _logout({bool expired = false}) {
    clearSavedSession();
    _api.signOut();
    _navigator.currentState?.pushAndRemoveUntil<void>(
      MaterialPageRoute(
        builder: (_) =>
            Login(api: _api, onSignedIn: _signedIn, expired: expired),
      ),
      (_) => false,
    );
  }

  void _signedIn(Session session) {
    saveSession(session);
    _navigator.currentState?.pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) =>
            Dashboard(api: _api, session: session, onLogout: _logout),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigator,
    debugShowCheckedModeBanner: false,
    title: 'DISA Smart Travel',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: green),
      scaffoldBackgroundColor: canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.all(0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xffE5EBEF)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffDDE5EA)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
    home: _initialSession != null
        ? Dashboard(api: _api, session: _initialSession!, onLogout: _logout)
        : Login(api: _api, onSignedIn: _signedIn),
  );
}

class Login extends StatefulWidget {
  const Login({
    super.key,
    required this.api,
    required this.onSignedIn,
    this.expired = false,
  });

  final DisaApi api;
  final ValueChanged<Session> onSignedIn;
  final bool expired;

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController(), pass = TextEditingController();
  final fullName = TextEditingController(), confirm = TextEditingController();
  final phone = TextEditingController();
  final businessName = TextEditingController(), businessAddress = TextEditingController();
  bool hide = true, registering = false, registeringPartner = false, busy = false;
  late String error = widget.expired
      ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
      : '';
  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    fullName.dispose();
    confirm.dispose();
    phone.dispose();
    businessName.dispose();
    businessAddress.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (busy) return;
    final address = email.text.trim();
    if (address.isEmpty || pass.text.isEmpty) {
      setState(() => error = 'Vui lòng nhập email và mật khẩu.');
      return;
    }
    if (registering &&
        (fullName.text.trim().length < 2 ||
            pass.text.length < 8 ||
            confirm.text != pass.text ||
            (registeringPartner && businessName.text.trim().length < 2))) {
      setState(
        () => error = registeringPartner
            ? 'Nhập họ tên, tên doanh nghiệp, mật khẩu từ 8 ký tự và xác nhận đúng mật khẩu.'
            : 'Nhập họ tên, mật khẩu từ 8 ký tự và xác nhận đúng mật khẩu.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final session = registering
          ? (registeringPartner
                ? await widget.api.registerPartner({
                    'fullName': fullName.text.trim(),
                    'email': address,
                    'password': pass.text,
                    'confirmPassword': confirm.text,
                    if (phone.text.trim().isNotEmpty)
                      'phoneNumber': phone.text.trim(),
                    'businessName': businessName.text.trim(),
                    if (businessAddress.text.trim().isNotEmpty)
                      'address': businessAddress.text.trim(),
                  })
                : await widget.api.register({
                    'fullName': fullName.text.trim(),
                    'email': address,
                    'password': pass.text,
                    'confirmPassword': confirm.text,
                    if (phone.text.trim().isNotEmpty)
                      'phoneNumber': phone.text.trim(),
                  }))
          : await widget.api.login(address, pass.text);
      if (mounted) widget.onSignedIn(session);
    } on Exception catch (problem) {
      if (mounted) setState(() => error = '$problem');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 205),
                    child: Stack(
                      fit: StackFit.passthrough,
                      children: [
                        const Positioned.fill(child: LandmarkBanner()),
                        Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.explore_rounded,
                                    size: 38,
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'DISA',
                                    style: TextStyle(
                                      fontSize: 42,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  Text(
                                    'SMART TRAVEL PLANNER',
                                    style: TextStyle(
                                      color: Colors.white,
                                      letterSpacing: 1.4,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Khám phá theo cách của bạn',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: .95),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  registering ? 'Tạo tài khoản' : 'Chào mừng trở lại',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                const SizedBox(height: 22),
                if (registering) ...[
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Khách du lịch'),
                        icon: Icon(Icons.person_outline),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Đối tác'),
                        icon: Icon(Icons.storefront_outlined),
                      ),
                    ],
                    selected: {registeringPartner},
                    onSelectionChanged: busy
                        ? null
                        : (v) => setState(() => registeringPartner = v.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: fullName,
                    enabled: !busy,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Họ tên'),
                  ),
                  const SizedBox(height: 12),
                  if (registeringPartner) ...[
                    TextField(
                      controller: businessName,
                      enabled: !busy,
                      decoration: const InputDecoration(
                        labelText: 'Tên doanh nghiệp / Cơ sở *',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: businessAddress,
                      enabled: !busy,
                      decoration: const InputDecoration(
                        labelText: 'Địa chỉ kinh doanh (tùy chọn)',
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                TextField(
                  controller: email,
                  enabled: !busy,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pass,
                  enabled: !busy,
                  obscureText: hide,
                  onSubmitted: registering ? null : (_) => login(),
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => hide = !hide),
                      icon: Icon(
                        hide ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),
                  ),
                ),
                if (registering) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirm,
                    enabled: !busy,
                    obscureText: hide,
                    decoration: const InputDecoration(
                      labelText: 'Xác nhận mật khẩu',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phone,
                    enabled: !busy,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại (tùy chọn)',
                    ),
                  ),
                ],
                if (error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: busy ? null : login,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(
                    busy
                        ? 'Đang xử lý…'
                        : registering
                        ? 'Đăng ký tài khoản'
                        : 'Đăng nhập',
                  ),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          registering = !registering;
                          error = '';
                        }),
                  child: Text(
                    registering ? 'Quay lại đăng nhập' : 'Tạo tài khoản mới',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.api,
    required this.session,
    required this.onLogout,
  });

  final DisaApi api;
  final Session session;
  final VoidCallback onLogout;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String get email => widget.session.email;
  String get role => widget.session.role;
  int? _tripCount;
  int? _points;
  int? _partnerVoucherCount;
  int? _partnerUsedCount;
  int? _pendingReviews;
  int? _approvedReviews;
  int? _pendingPartners;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshMetrics());
  }

  Future<void> _refreshMetrics() async {
    try {
      if (role == 'Traveler') {
        final results = await Future.wait([
          widget.api.getItineraries(),
          widget.api.getProfile(),
        ]);
        if (!mounted) return;
        setState(() {
          _tripCount = (results[0] as List).length;
          _points = ((results[1] as JsonObject)['rewardPoints'] as num?)?.toInt();
        });
      } else if (role == 'Partner') {
        final stats = await widget.api.getPartnerVoucherUsage();
        if (!mounted) return;
        setState(() {
          _partnerVoucherCount = (stats['totalVouchers'] as num?)?.toInt();
          _partnerUsedCount = (stats['totalUsed'] as num?)?.toInt();
        });
      } else if (role == 'Manager') {
        final reqs = await widget.api.getModerationRequests();
        if (!mounted) return;
        setState(() {
          _pendingReviews = reqs.where((r) => r['status'] == 'Pending').length;
          _approvedReviews = reqs.where((r) => r['status'] == 'Approved').length;
        });
      } else if (role == 'Admin') {
        final partners = await widget.api.getModerationPartners();
        if (!mounted) return;
        setState(() {
          _pendingPartners = partners
              .where((p) => p['approvalStatus'] == 'Pending')
              .length;
        });
      }
    } on Exception {
      // Keep dashboard interactive even when metrics fail to refresh.
    }
  }

  List<(String, IconData, String)> get menu => switch (role) {
    'Traveler' => [
      ('Lập kế hoạch', Icons.map_outlined, 'plan'),
      ('Lịch sử chuyến đi', Icons.history, 'trips'),
      ('Chuyến đi nhóm', Icons.groups, 'groups'),
      ('Khám phá địa điểm', Icons.place_outlined, 'places'),
      ('Voucher', Icons.local_offer_outlined, 'vouchers'),
      ('Thuyết minh', Icons.headphones, 'voice'),
    ],
    'Admin' => [
      ('Tài khoản & phân quyền', Icons.manage_accounts, 'users'),
      ('Phê duyệt đối tác', Icons.handshake, 'partners'),
      ('Báo cáo & thống kê', Icons.bar_chart, 'stats'),
      ('Cấu hình hệ thống', Icons.settings, 'settings'),
    ],
    'Manager' => [
      ('Danh sách chờ kiểm duyệt', Icons.pending_actions, 'review'),
      ('Giám sát đối tác', Icons.monitor_heart, 'partners'),
      ('Kết quả kiểm duyệt', Icons.fact_check, 'results'),
    ],
    _ => [
      ('Quản lý địa điểm', Icons.place, 'places'),
      ('Quản lý voucher', Icons.local_offer, 'vouchers'),
      ('Gửi nội dung kiểm duyệt', Icons.send, 'submit'),
      ('Xác nhận voucher', Icons.qr_code_scanner, 'confirm'),
      ('Lịch sử & thống kê voucher', Icons.history, 'usage'),
      ('Kết quả phê duyệt', Icons.fact_check, 'results'),
    ],
  };
  Future<void> open(BuildContext c, String key, String name) async {
    var mutated = false;
    void markChanged() => mutated = true;
    await Navigator.push<void>(
      c,
      MaterialPageRoute(
        builder: (_) {
          if (key == 'profile') return _ProfilePage(api: widget.api);
          if (role == 'Traveler') {
            return switch (key) {
              'groups' => GroupTripPage(api: widget.api, session: widget.session),
              'plan' || 'trips' => ItinerariesPage(
                api: widget.api,
                session: widget.session,
                history: key == 'trips',
              ),
              'vouchers' => TravelerVouchersPage(
                api: widget.api,
                onChanged: markChanged,
              ),
              _ => Feature(email: email, role: role, kind: key, title: name),
            };
          }
          if (role == 'Partner') {
            return switch (key) {
              'places' => PartnerPlacesPage(api: widget.api),
              'vouchers' => PartnerVouchersPage(
                api: widget.api,
                onChanged: markChanged,
              ),
              'confirm' => PartnerConfirmVoucherPage(
                api: widget.api,
                onChanged: markChanged,
              ),
              'usage' => PartnerUsageStatsPage(api: widget.api),
              'submit' => PartnerModerationPage(
                api: widget.api,
                title: name,
                showSubmitButton: true,
              ),
              'results' => PartnerModerationPage(api: widget.api, title: name),
              _ => Feature(email: email, role: role, kind: key, title: name),
            };
          }
          if (role == 'Manager') {
            return switch (key) {
              'review' => ModerationReviewPage(
                api: widget.api,
                title: name,
                pendingOnly: true,
                onChanged: markChanged,
              ),
              'results' => ModerationReviewPage(
                api: widget.api,
                title: name,
                pendingOnly: false,
                onChanged: markChanged,
              ),
              'partners' => PartnersApprovalPage(
                api: widget.api,
                title: name,
                canApprove: false,
              ),
              _ => Feature(email: email, role: role, kind: key, title: name),
            };
          }
          if (role == 'Admin' && key == 'partners') {
            return PartnersApprovalPage(
              api: widget.api,
              title: name,
              canApprove: true,
              onChanged: markChanged,
            );
          }
          return Feature(email: email, role: role, kind: key, title: name);
        },
      ),
    );
    if (mounted &&
        (mutated ||
            (role == 'Traveler' && (key == 'plan' || key == 'groups')))) {
      await _refreshMetrics();
    }
  }

  List<Metric> get metrics => switch (role) {
    'Traveler' => [
      Metric('Điểm thưởng', _points?.toString() ?? '—', Icons.stars, green),
      Metric(
        'Chuyến đi',
        _tripCount?.toString() ?? '—',
        Icons.luggage,
        accents[1],
      ),
    ],
    'Admin' => [
      Metric('Tài khoản', '${store.users.length}', Icons.people, accents[1]),
      Metric(
        'Đối tác chờ duyệt',
        _pendingPartners?.toString() ?? '—',
        Icons.handshake,
        accents[3],
      ),
    ],
    'Manager' => [
      Metric(
        'Chờ kiểm duyệt',
        _pendingReviews?.toString() ?? '—',
        Icons.pending_actions,
        accents[2],
      ),
      Metric(
        'Đã duyệt',
        _approvedReviews?.toString() ?? '—',
        Icons.check_circle,
        green,
      ),
    ],
    _ => [
      Metric(
        'Voucher',
        _partnerVoucherCount?.toString() ?? '—',
        Icons.local_offer,
        accents[3],
      ),
      Metric(
        'Đã sử dụng',
        _partnerUsedCount?.toString() ?? '—',
        Icons.verified,
        green,
      ),
    ],
  };

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(
      context,
    ).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: roleColor(role))),
    child: Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.explore, color: roleColor(role)),
            const SizedBox(width: 8),
            const Text('DISA'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Hồ sơ',
            onPressed: () => open(context, 'profile', 'Hồ sơ cá nhân'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            HeroPanel(
              role: role,
              title: 'Xin chào, ${widget.session.fullName}!',
              subtitle: email,
              detail: role == 'Traveler'
                  ? 'Khám phá hành trình mới'
                  : 'Trung tâm điều hành DISA',
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: metrics[0]),
                const SizedBox(width: 12),
                Expanded(child: metrics[1]),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Khám phá chức năng',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ),
                Text(
                  '${menu.length} mục',
                  style: const TextStyle(color: Colors.blueGrey),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (c, b) => GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: b.maxWidth > 700 ? 4 : 2,
                  mainAxisExtent: 150,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: menu.length,
                itemBuilder: (c, i) {
                  final m = menu[i], color = accents[i % accents.length];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => open(context, m.$3, m.$1),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: .12),
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Icon(m.$2, color: color, size: 25),
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.arrow_outward,
                                  size: 16,
                                  color: Colors.blueGrey,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  m.$1,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (role == 'Traveler') ...[
              const SizedBox(height: 24),
              VietnamDiscoveryStrip(
                fallback: const TravelArt(),
                onOpen: () => open(context, 'places', 'Khám phá Việt Nam'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class Feature extends StatefulWidget {
  final String email, role, kind, title;
  const Feature({
    super.key,
    required this.email,
    required this.role,
    required this.kind,
    required this.title,
  });
  @override
  State<Feature> createState() => _FeatureState();
}

class _FeatureState extends State<Feature> {
  String get role => widget.role;
  String get kind => widget.kind;
  void msg(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  Future<String?> ask(String title, String label, {String initial = ''}) async {
    final c = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    c.dispose();
    return result;
  }

  Widget tile(
    String title,
    String sub, {
    Widget? trailing,
    VoidCallback? onTap,
  }) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: roleColor(role).withValues(alpha: .10),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(
          switch (kind) {
            'places' => Icons.place_outlined,
            'vouchers' => Icons.local_offer_outlined,
            'users' => Icons.person_outline,
            'partners' => Icons.handshake_outlined,
            'review' || 'results' => Icons.fact_check_outlined,
            'trips' || 'plan' => Icons.map_outlined,
            _ => Icons.article_outlined,
          },
          color: roleColor(role),
          size: 22,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
      subtitle: Text(sub),
      trailing: trailing,
      onTap: onTap,
    ),
  );
  Widget action(String title, VoidCallback f) => FilledButton.icon(
    onPressed: f,
    icon: const Icon(Icons.add),
    label: Text(title),
  );
  List<Widget> content() {
    switch (kind) {
      case 'places':
        return [
          if (role == 'Partner')
            action('Thêm địa điểm', () async {
              final s = await ask('Địa điểm mới', 'Tên địa điểm');
              if (s != null && s.isNotEmpty) {
                store.change(() => store.places.add(s));
              }
            }),
          ...store.places.asMap().entries.map(
            (e) => tile(
              e.value,
              'TP. Hồ Chí Minh • Khoảng cách mẫu 2 km • 28°C',
              trailing: role == 'Partner'
                  ? IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () async {
                        final s = await ask(
                          'Sửa địa điểm',
                          'Tên',
                          initial: e.value,
                        );
                        if (s != null && s.isNotEmpty) {
                          store.change(() => store.places[e.key] = s);
                        }
                      },
                    )
                  : null,
              onTap: () => msg('Thông tin địa điểm minh họa: ${e.value}'),
            ),
          ),
        ];
      case 'vouchers':
        return [
          if (role == 'Traveler') Text('Điểm thưởng: ${store.points}'),
          if (role == 'Partner')
            action('Thêm voucher', () async {
              final s = await ask('Voucher mới', 'Tên ưu đãi');
              if (s != null && s.isNotEmpty) {
                store.change(
                  () => store.vouchers.add({
                    'name': s,
                    'code': 'DISA${100 + store.vouchers.length}',
                    'status': 'Có sẵn',
                  }),
                );
              }
            }),
          ...store.vouchers.map(
            (v) => tile(
              v['name']!,
              '${v['code']} • ${v['status']}',
              trailing: role == 'Traveler'
                  ? TextButton(
                      onPressed: () {
                        if (v['status'] == 'Có sẵn' && store.points >= 100) {
                          store.change(() {
                            store.points -= 100;
                            v['status'] = 'Đã đổi';
                          });
                          msg('Đổi voucher thành công');
                        } else if (v['status'] == 'Đã đổi') {
                          showDialog(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Mã sử dụng voucher'),
                              content: SelectableText(v['code']!),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(c),
                                  child: const Text('Đóng'),
                                ),
                              ],
                            ),
                          );
                        } else {
                          msg('Voucher không khả dụng hoặc không đủ điểm');
                        }
                      },
                      child: Text(
                        v['status'] == 'Đã đổi' ? 'Sử dụng' : 'Đổi 100điểm',
                      ),
                    )
                  : IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () async {
                        final s = await ask(
                          'Sửa voucher',
                          'Tên ưu đãi',
                          initial: v['name']!,
                        );
                        if (s != null && s.isNotEmpty) {
                          store.change(() => v['name'] = s);
                        }
                      },
                    ),
            ),
          ),
        ];
      case 'confirm':
        return [
          const Text('Nhập mã voucher đã được Traveler đổi.'),
          action('Nhập mã xác nhận', () async {
            final s = await ask('Xác nhận sử dụng', 'Mã voucher');
            if (s == null) return;
            final matches = store.vouchers.where(
              (v) => v['code'] == s.toUpperCase() && v['status'] == 'Đã đổi',
            );
            if (matches.isEmpty) {
              msg('Mã không hợp lệ hoặc đã sử dụng');
              return;
            }
            store.change(() => matches.first['status'] = 'Đã sử dụng');
            msg('Xác nhận thành công');
          }),
        ];
      case 'usage':
        return [
          Text(
            'Đã sử dụng: ${store.vouchers.where((v) => v['status'] == 'Đã sử dụng').length}',
          ),
          ...store.vouchers
              .where((v) => v['status'] == 'Đã sử dụng')
              .map((v) => tile(v['name']!, v['code']!)),
        ];
      case 'submit':
        return [
          action('Gửi nội dung mới', () async {
            final s = await ask('Gửi kiểm duyệt', 'Nội dung');
            if (s != null && s.isNotEmpty) {
              store.change(
                () => store.requests.add({'name': s, 'status': 'Chờ duyệt'}),
              );
              msg('Đã gửi kiểm duyệt');
            }
          }),
        ];
      case 'review':
      case 'results':
        return [
          ...store.requests
              .where(
                (r) => kind == 'review' ? r['status'] == 'Chờ duyệt' : true,
              )
              .map(
                (r) => tile(
                  r['name']!,
                  r['status']!,
                  onTap: () => showDialog(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Chi tiết nội dung'),
                      content: Text(r['name']!),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Đóng'),
                        ),
                        if (kind == 'review')
                          ...['Từ chối', 'Đã duyệt'].map(
                            (s) => TextButton(
                              onPressed: () {
                                store.change(() => r['status'] = s);
                                Navigator.pop(c);
                              },
                              child: Text(s),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
        ];
      case 'partners':
        return [
          ...store.partners.map(
            (p) => tile(
              p['name']!,
              p['status']!,
              trailing: role == 'Admin' && p['status'] == 'Chờ duyệt'
                  ? TextButton(
                      onPressed: () =>
                          store.change(() => p['status'] = 'Đã duyệt'),
                      child: const Text('Duyệt'),
                    )
                  : null,
            ),
          ),
        ];
      case 'users':
        return [
          ...store.users.map(
            (u) => tile(
              u['name']!,
              '${u['role']} • ${u['status']}',
              trailing: u['name'] == widget.email
                  ? null
                  : Switch(
                      value: u['status'] == 'Hoạt động',
                      onChanged: (b) => store.change(
                        () => u['status'] = b ? 'Hoạt động' : 'Đã khóa',
                      ),
                    ),
            ),
          ),
        ];
      case 'stats':
        return [
          tile('Tài khoản', '${store.users.length}'),
          tile('Đối tác', '${store.partners.length}'),
          tile(
            'Voucher đã dùng',
            '${store.vouchers.where((v) => v['status'] == 'Đã sử dụng').length}',
          ),
        ];
      case 'settings':
        return [
          SwitchListTile(
            title: const Text('Chế độ bảo trì (mô phỏng)'),
            value: store.maintenance,
            onChanged: (b) => store.change(() => store.maintenance = b),
          ),
        ];
      case 'voice':
        return [
          const Text(
            'Bản demo nội dung thuyết minh; chưa tích hợp dịch vụ giọng nói.',
          ),
          ...store.places.map(
            (p) => tile(
              p,
              'Xem lời thuyết minh',
              trailing: const Icon(Icons.article),
              onTap: () => showDialog(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(p),
                  content: Text(
                    'Chào mừng bạn đến với $p. Hãy khám phá văn hóa và lịch sử địa phương.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Đóng'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ];
      default:
        return [];
    }
  }

  List<Widget> _contentWithSpacing() => [
    for (final item in content())
      Padding(padding: const EdgeInsets.only(bottom: 12), child: item),
  ];

  @override
  Widget build(BuildContext context) {
    final hero = HeroPanel(
      role: role,
      title: widget.title,
      subtitle: roleLabel(role),
      detail: 'DISA • Smart Travel Planner',
    );
    if (role == 'Traveler' && kind == 'places') {
      return VietnamDiscoveryPage(
        title: widget.title,
        header: hero,
        fallback: const TravelArt(),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            hero,
            const SizedBox(height: 18),
            ..._contentWithSpacing(),
          ],
        ),
      ),
    );
  }
}

class _ProfilePage extends StatefulWidget {
  const _ProfilePage({required this.api});

  final DisaApi api;

  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  late Future<JsonObject> _profile = widget.api.getProfile();

  Future<void> _editProfile(JsonObject user) async {
    final fullName = TextEditingController(text: user['fullName'] as String? ?? '');
    final phone = TextEditingController(text: user['phoneNumber'] as String? ?? '');
    final partner = user['partnerProfile'] as JsonObject?;
    final business = TextEditingController(
      text: partner?['businessName'] as String? ?? '',
    );
    final address = TextEditingController(
      text: partner?['address'] as String? ?? '',
    );
    final desc = TextEditingController(
      text: partner?['description'] as String? ?? '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cập nhật hồ sơ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: fullName,
                decoration: const InputDecoration(labelText: 'Họ tên *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                decoration: const InputDecoration(labelText: 'Số điện thoại'),
              ),
              if (partner != null) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: business,
                  decoration: const InputDecoration(labelText: 'Tên doanh nghiệp'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: address,
                  decoration: const InputDecoration(labelText: 'Địa chỉ'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: desc,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Mô tả doanh nghiệp'),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        final updated = await widget.api.updateProfile({
          'fullName': fullName.text.trim(),
          'phoneNumber': phone.text.trim(),
          if (partner != null) ...{
            'businessName': business.text.trim(),
            'address': address.text.trim(),
            'description': desc.text.trim(),
          },
        });
        if (mounted) {
          setState(() => _profile = Future.value(updated));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã cập nhật hồ sơ.')),
          );
        }
      } on Exception catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    }
    fullName.dispose();
    phone.dispose();
    business.dispose();
    address.dispose();
    desc.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hồ sơ cá nhân')),
    body: FutureBuilder<JsonObject>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${snapshot.error}'),
                TextButton(
                  onPressed: () =>
                      setState(() => _profile = widget.api.getProfile()),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final user = snapshot.data!;
        final avatar = user['avatarUrl'] as String?;
        final partner = user['partnerProfile'] as JsonObject?;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (avatar == null || avatar.isEmpty)
              const Icon(Icons.account_circle, size: 90, color: green)
            else
              Center(
                child: CircleAvatar(
                  radius: 45,
                  foregroundImage: NetworkImage(avatar),
                  child: const Icon(Icons.person),
                ),
              ),
            ListTile(
              title: const Text('Họ tên'),
              subtitle: Text(user['fullName'] as String),
            ),
            ListTile(
              title: const Text('Email'),
              subtitle: Text(user['email'] as String),
            ),
            ListTile(
              title: const Text('Vai trò'),
              subtitle: Text(roleLabel(user['role'] as String)),
            ),
            if (user['role'] == 'Traveler')
              ListTile(
                title: const Text('Điểm thưởng'),
                subtitle: Text('${user['rewardPoints'] ?? 0} điểm'),
              ),
            if (user['phoneNumber'] case final String phone
                when phone.isNotEmpty)
              ListTile(
                title: const Text('Số điện thoại'),
                subtitle: Text(phone),
              ),
            if (partner != null) ...[
              const Divider(),
              ListTile(
                title: const Text('Doanh nghiệp'),
                subtitle: Text(partner['businessName'] as String),
                trailing: statusChip(partner['approvalStatus'] as String),
              ),
              if ((partner['address'] as String?)?.isNotEmpty == true)
                ListTile(
                  title: const Text('Địa chỉ'),
                  subtitle: Text(partner['address'] as String),
                ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _editProfile(user),
              icon: const Icon(Icons.edit),
              label: const Text('Chỉnh sửa hồ sơ'),
            ),
          ],
        );
      },
    ),
  );
}
