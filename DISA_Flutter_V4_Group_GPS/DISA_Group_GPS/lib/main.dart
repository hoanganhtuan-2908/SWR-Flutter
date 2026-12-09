import 'group_trip.dart';
import 'package:flutter/material.dart';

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
  'Partner' => const Color(0xffBD641B),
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

const landmarks = <({String name, String region, String url})>[
  (
    name: "Vịnh Hạ Long",
    region: "Quảng Ninh",
    url:
        "https://upload.wikimedia.org/wikipedia/commons/9/96/Ha_Long_Bay%2C_Vietnam_%28Unsplash%29.jpg",
  ),
  (
    name: "Phố cổ Hội An",
    region: "Đà Nẵng",
    url:
        "https://upload.wikimedia.org/wikipedia/commons/7/7c/HoiAnOldQuarter.jpg",
  ),
  (
    name: "Cầu Vàng",
    region: "Đà Nẵng",
    url:
        "https://upload.wikimedia.org/wikipedia/commons/3/34/Da_Nang_Golden_Bridge%2C_Sun_World_Ba_Na_Hills.jpg",
  ),
  (
    name: "Tràng An",
    region: "Ninh Bình",
    url:
        "https://upload.wikimedia.org/wikipedia/commons/9/91/Trang_An_Landscape_Complex_in_Ninh_Binh.jpg",
  ),
  (
    name: "Ruộng bậc thang Sa Pa",
    region: "Lào Cai",
    url:
        "https://upload.wikimedia.org/wikipedia/commons/f/ff/Rice_terraces_in_Sapa%2C_Vietnam.jpg",
  ),
];

class LandmarkPhoto extends StatelessWidget {
  final String url;
  const LandmarkPhoto(this.url, {super.key});
  @override
  Widget build(BuildContext context) => Image.network(
    url,
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    errorBuilder: (context, error, stack) => const TravelArt(),
    loadingBuilder: (context, child, progress) =>
        progress == null ? child : const TravelArt(),
  );
}

class LandmarkBanner extends StatelessWidget {
  const LandmarkBanner({super.key});
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      LandmarkPhoto(landmarks.first.url),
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

class LandmarkCard extends StatelessWidget {
  final String name, region, url;
  final VoidCallback onTap;
  const LandmarkCard({
    super.key,
    required this.name,
    required this.region,
    required this.url,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 150, child: LandmarkPhoto(url)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(region, style: const TextStyle(color: Colors.blueGrey)),
              ],
            ),
          ),
        ],
      ),
    ),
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
          child: role == 'Traveler'
              ? const LandmarkBanner()
              : TravelArt(color: roleColor(role), role: role),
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
  final trips = <Map<String, String>>[];
  final groups = <String>[];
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
  final profiles = <String, String>{};
  int points = 500;
  bool maintenance = false;
  void change(VoidCallback f) {
    f();
    notifyListeners();
  }
}

class DisaApp extends StatelessWidget {
  const DisaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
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
    home: const Login(),
  );
}

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController(), pass = TextEditingController();
  bool hide = true;
  String error = '';
  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  void login() {
    final e = email.text.trim().toLowerCase();
    if (accounts.containsKey(e) &&
        pass.text == '123456789' &&
        store.users.any((u) => u['name'] == e && u['status'] == 'Hoạt động')) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Dashboard(email: e)),
      );
    } else {
      setState(
        () => error =
            'Tài khoản hoặc mật khẩu không hợp lệ, hoặc tài khoản đã bị khóa.',
      );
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
                  child: SizedBox(
                    height: 205,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: LandmarkBanner()),
                        Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.explore_rounded,
                                size: 38,
                                color: Colors.white,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'DISA',
                                style: TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 2,
                                ),
                              ),
                              const Text(
                                'SMART TRAVEL PLANNER',
                                style: TextStyle(
                                  color: Colors.white,
                                  letterSpacing: 1.4,
                                  fontSize: 11,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'Khám phá theo cách của bạn',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .95),
                                  fontWeight: FontWeight.w600,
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
                const Text(
                  'Chào mừng trở lại',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text('Đăng nhập để tiếp tục hành trình.'),
                const SizedBox(height: 22),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pass,
                  obscureText: hide,
                  onSubmitted: (_) => login(),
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
                  onPressed: login,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Đăng nhập'),
                ),
                const SizedBox(height: 26),
                const Text(
                  'Tài khoản demo',
                  style: TextStyle(fontWeight: FontWeight.bold, color: ink),
                ),
                const SizedBox(height: 6),
                const Text('Chọn vai trò để điền nhanh thông tin.'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: accounts.entries
                      .map(
                        (e) => ActionChip(
                          avatar: Icon(
                            Icons.person,
                            color: roleColor(e.value),
                            size: 17,
                          ),
                          backgroundColor: roleColor(
                            e.value,
                          ).withValues(alpha: .08),
                          label: Text(e.value),
                          onPressed: () {
                            email.text = e.key;
                            pass.text = '123456789';
                            setState(() => error = '');
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class Dashboard extends StatelessWidget {
  final String email;
  const Dashboard({super.key, required this.email});
  String get role => accounts[email]!;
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
  void open(BuildContext c, String key, String name) => Navigator.push(
    c,
    MaterialPageRoute(
      builder: (_) => key == 'groups' ? GroupTripPage(
        displayName: store.profiles[email] ?? 'Traveler',
        trips: List<Map<String, String>>.from(store.trips),
      ) : Feature(email: email, kind: key, title: name),
    ),
  );
  List<Metric> get metrics => switch (role) {
    'Traveler' => [
      Metric('Điểm thưởng', '${store.points}', Icons.stars, green),
      Metric('Chuyến đi', '${store.trips.length}', Icons.luggage, accents[1]),
    ],
    'Admin' => [
      Metric('Tài khoản', '${store.users.length}', Icons.people, accents[1]),
      Metric(
        'Đối tác chờ duyệt',
        '${store.partners.where((p) => p['status'] == 'Chờ duyệt').length}',
        Icons.handshake,
        accents[3],
      ),
    ],
    'Manager' => [
      Metric(
        'Chờ kiểm duyệt',
        '${store.requests.where((r) => r['status'] == 'Chờ duyệt').length}',
        Icons.pending_actions,
        accents[2],
      ),
      Metric(
        'Đã duyệt',
        '${store.requests.where((r) => r['status'] == 'Đã duyệt').length}',
        Icons.check_circle,
        green,
      ),
    ],
    _ => [
      Metric(
        'Voucher',
        '${store.vouchers.length}',
        Icons.local_offer,
        accents[3],
      ),
      Metric(
        'Đã sử dụng',
        '${store.vouchers.where((v) => v['status'] == 'Đã sử dụng').length}',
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
            onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const Login()),
              (_) => false,
            ),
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
              title: 'Xin chào, ${store.profiles[email] ?? role}!',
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
              const Text(
                'Khám phá Việt Nam',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 225,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: landmarks.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (c, i) {
                    final p = landmarks[i];
                    return SizedBox(
                      width: 240,
                      child: LandmarkCard(
                        name: p.name,
                        region: p.region,
                        url: p.url,
                        onTap: () =>
                            open(context, 'places', 'Khám phá địa điểm'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class Feature extends StatefulWidget {
  final String email, kind, title;
  const Feature({
    super.key,
    required this.email,
    required this.kind,
    required this.title,
  });
  @override
  State<Feature> createState() => _FeatureState();
}

class _FeatureState extends State<Feature> {
  String get role => accounts[widget.email]!;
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
  Future<void> addTrip() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(builder: (_) => const PlanPage()),
    );
    if (result != null) store.change(() => store.trips.add(result));
  }

  void openGroup({Map<String, String>? trip}) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => GroupTripPage(
      displayName: store.profiles[widget.email] ?? 'Traveler',
      trips: List<Map<String, String>>.from(store.trips),
      initialTrip: trip,
    )));
  }

  List<Widget> content() {
    switch (kind) {
      case 'plan':
      case 'trips':
        return [
          action('Tạo lịch trình mới', addTrip),
          if (store.trips.isNotEmpty) OutlinedButton.icon(
            onPressed: () => openGroup(trip: store.trips.last),
            icon: const Icon(Icons.groups),
            label: const Text('Tạo nhóm từ lịch trình gần nhất'),
          ),
          if (store.trips.isEmpty)
            const Text('Chưa có chuyến đi. Hãy tạo lịch trình mới.'),
          ...store.trips.map(
            (t) => tile(
              t['name']!,
              t['detail']!,
              onTap: () => showDialog(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(t['name']!),
                  content: Text(t['detail']!),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Đóng'),
                    ),
                  ],
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  final s = await ask(
                    'Chỉnh sửa lịch trình',
                    'Nội dung',
                    initial: t['detail']!,
                  );
                  if (s != null && s.isNotEmpty) {
                    store.change(() => t['detail'] = s);
                  }
                },
              ),
            ),
          ),
        ];
      case 'groups':
        return [
          FilledButton.icon(
            icon: const Icon(Icons.location_on),
            label: const Text('Mở nhóm du lịch & GPS'),
            onPressed: () => openGroup(),
          ),
        ];
      case 'places':
        return [
          if (role == 'Traveler')
            ...landmarks.map(
              (p) => LandmarkCard(
                name: p.name,
                region: p.region,
                url: p.url,
                onTap: () => showDialog(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(p.name),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 160,
                          width: double.infinity,
                          child: LandmarkPhoto(p.url),
                        ),
                        const SizedBox(height: 12),
                        Text(p.region),
                      ],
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
          tile('Chuyến đi', '${store.trips.length}'),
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
      case 'profile':
        return [
          const Icon(Icons.account_circle, size: 90, color: green),
          tile('Email', widget.email),
          tile('Vai trò', role),
          tile('Tên hiển thị', store.profiles[widget.email] ?? role),
          action('Cập nhật hồ sơ', () async {
            final s = await ask(
              'Hồ sơ',
              'Tên hiển thị',
              initial: store.profiles[widget.email] ?? role,
            );
            if (s != null && s.isNotEmpty) {
              store.change(() => store.profiles[widget.email] = s);
            }
          }),
        ];
      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: ListenableBuilder(
      listenable: store,
      builder: (c, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HeroPanel(
            role: role,
            title: widget.title,
            subtitle: roleLabel(role),
            detail: 'DISA • Smart Travel Planner',
          ),
          const SizedBox(height: 18),
          ...content().map(
            (w) =>
                Padding(padding: const EdgeInsets.only(bottom: 12), child: w),
          ),
        ],
      ),
    ),
  );
}

class PlanPage extends StatefulWidget {
  const PlanPage({super.key});
  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  final dest = TextEditingController(text: 'TP. Hồ Chí Minh'),
      budget = TextEditingController(text: '2000000'),
      days = TextEditingController(text: '2'),
      pref = TextEditingController(text: 'Văn hóa, ẩm thực');
  String result = '';
  @override
  void dispose() {
    dest.dispose();
    budget.dispose();
    days.dispose();
    pref.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lập kế hoạch du lịch')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const HeroPanel(
          role: 'Traveler',
          title: 'Hành trình của bạn',
          subtitle: 'Chọn điểm đến và sở thích',
          detail: 'Lịch trình cá nhân hóa • Demo',
        ),
        const SizedBox(height: 20),
        for (final pair in [
          (dest, 'Điểm đến'),
          (budget, 'Ngân sách (VNĐ)'),
          (days, 'Số ngày'),
          (pref, 'Sở thích'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: pair.$1,
              decoration: InputDecoration(labelText: pair.$2),
            ),
          ),
        FilledButton(
          onPressed: () {
            final n = int.tryParse(days.text);
            if (dest.text.trim().isEmpty ||
                n == null ||
                n < 1 ||
                n > 30 ||
                (int.tryParse(budget.text) ?? 0) <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Nhập điểm đến, ngân sách hợp lệ và số ngày từ 1–30',
                  ),
                ),
              );
              return;
            }
            setState(
              () => result =
                  'Ngân sách: ${budget.text} VNĐ\nSở thích: ${pref.text}\n${List.generate(n, (i) => 'Ngày ${i + 1}: ${dest.text} – khám phá địa điểm, ăn uống, nghỉ ngơi').join('\n')}',
            );
          },
          child: const Text('Tạo lịch trình đề xuất'),
        ),
        if (result.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Lịch trình mẫu',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(result),
          const Text(
            'Thời tiết và khoảng cách: dữ liệu minh họa, không phải API trực tiếp.',
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, {'name': dest.text, 'detail': result}),
            child: const Text('Lưu lịch trình'),
          ),
        ],
      ],
    ),
  );
}
