import 'package:flutter/material.dart';

import 'disa_api.dart';

// ============================================================
// DESIGN SYSTEM: 60-30-10 COLOR RATIO & GOLDEN RATIO (1.618)
// 60% Neutral Canvas: #F4F7FA
// 30% Crisp White Surface: #FFFFFF + Border #E5EBEF
// 10% Role Accent: Partner #BD641B | Manager #7543A6 | Admin #3454B4 | Traveler #087F70
// ============================================================
const _canvas = Color(0xffF4F7FA);
const _ink = Color(0xff172E38);
const _muted = Color(0xff5C727D);
const _border = Color(0xffE5EBEF);

const _partnerAccent = Color(0xff1E3A5F);
const _managerAccent = Color(0xff7543A6);
const _adminAccent = Color(0xff3454B4);
const _travelerAccent = Color(0xff087F70);
const _pendingAmber = Color(0xffD97706);
const _navyTint = Color(0xffEEF3F8);

String moderationLabel(String status) => switch (status) {
  'Approved' => 'Đã duyệt',
  'Pending' => 'Chờ duyệt',
  'Rejected' => 'Từ chối',
  'Draft' => 'Bản nháp',
  'Used' => 'Đã sử dụng',
  'Redeemed' => 'Chưa sử dụng',
  'Expired' => 'Hết hạn',
  _ => status,
};

Color moderationColor(String status) => switch (status) {
  'Approved' || 'Used' => _travelerAccent,
  'Pending' || 'Redeemed' => _pendingAmber,
  'Rejected' || 'Expired' => const Color(0xffC92A2A),
  _ => _muted,
};

Widget statusChip(String status) {
  final color = moderationColor(status);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: .28)),
    ),
    child: Text(
      moderationLabel(status),
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w700,
        fontSize: 12,
        height: 1.1,
      ),
    ),
  );
}

String formatDiscount(JsonObject v) {
  final value = (v['discountValue'] as num?) ?? 0;
  return v['discountType'] == 'Percent'
      ? '-${value.toStringAsFixed(0)}%'
      : '-${_formatVnd(value)}đ';
}

String _formatVnd(num value) {
  final s = value.toStringAsFixed(0);
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

String formatDateShort(Object? iso) {
  if (iso is! String || iso.length < 10) return '—';
  final parts = iso.substring(0, 10).split('-');
  if (parts.length != 3) return iso.substring(0, 10);
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// Applies consistent role theme and responsive golden-ratio content width.
Widget _roleScaffold({
  required BuildContext context,
  required Color accent,
  required String title,
  required String subtitle,
  required IconData icon,
  required Widget body,
  Widget? floatingActionButton,
  List<Widget>? actions,
}) {
  final theme = Theme.of(context);
  return Theme(
    data: theme.copyWith(
      scaffoldBackgroundColor: _canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        primary: accent,
        surface: Colors.white,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _ink,
          side: const BorderSide(color: Color(0xffD5DFE5)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    ),
    child: Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: _canvas,
        foregroundColor: _ink,
        elevation: 0,
        actions: actions,
      ),
      floatingActionButton: floatingActionButton,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: _RoleBanner(
                  accent: accent,
                  title: title,
                  subtitle: subtitle,
                  icon: icon,
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RoleBanner extends StatelessWidget {
  const _RoleBanner({
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final Color accent;
  final String title, subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    decoration: BoxDecoration(
      color: accent,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .88),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _emptyState(IconData icon, String title, String subtitle) => Center(
  child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
          ),
          child: Icon(icon, size: 30, color: _muted),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 13),
        ),
      ],
    ),
  ),
);

Future<bool> _confirmDelete(
  BuildContext context,
  String title,
  String message,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Giữ lại'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xffC92A2A),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Xóa'),
        ),
      ],
    ),
  );
  return result == true;
}

/// Polished responsive bottom sheet container with golden-ratio padding.
Future<T?> _showFormSheet<T>(
  BuildContext context, {
  required String title,
  required String subtitle,
  required IconData icon,
  required Color accent,
  required Widget Function(BuildContext ctx) builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  builder: (ctx) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xffD5DFE5),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: const TextStyle(fontSize: 12, color: _muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                builder(ctx),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);

// ============================================================
// PARTNER: QUẢN LÝ ĐỊA ĐIỂM
// ============================================================
class PartnerPlacesPage extends StatefulWidget {
  const PartnerPlacesPage({super.key, required this.api});
  final DisaApi api;

  @override
  State<PartnerPlacesPage> createState() => _PartnerPlacesPageState();
}

class _PartnerPlacesPageState extends State<PartnerPlacesPage> {
  late Future<List<JsonObject>> _places = widget.api.getPartnerPlaces();

  void _reload() => setState(() => _places = widget.api.getPartnerPlaces());

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openForm([JsonObject? existing]) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: existing?['name'] as String? ?? '');
    final region = TextEditingController(
      text: existing?['region'] as String? ?? 'TP. Hồ Chí Minh',
    );
    final address = TextEditingController(
      text: existing?['address'] as String? ?? '',
    );
    final category = TextEditingController(
      text: existing?['category'] as String? ?? 'Ẩm thực',
    );
    final desc = TextEditingController(
      text: existing?['description'] as String? ?? '',
    );
    var saving = false;
    var formError = '';

    final saved = await _showFormSheet<bool>(
      context,
      title: existing == null ? 'Thêm địa điểm mới' : 'Chỉnh sửa địa điểm',
      subtitle: 'Địa điểm sau khi gửi duyệt sẽ hiển thị với khách du lịch',
      icon: Icons.place_outlined,
      accent: _partnerAccent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: name,
                enabled: !saving,
                decoration: const InputDecoration(
                  labelText: 'Tên địa điểm *',
                  hintText: 'VD: Cafe Xanh Nguyễn Huệ',
                ),
                validator: (v) =>
                    v == null || v.trim().length < 2 ? 'Nhập tên địa điểm' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 16,
                    child: TextFormField(
                      controller: region,
                      enabled: !saving,
                      decoration: const InputDecoration(
                        labelText: 'Tỉnh / Thành phố *',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Nhập khu vực'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 10,
                    child: TextFormField(
                      controller: category,
                      enabled: !saving,
                      decoration: const InputDecoration(labelText: 'Danh mục'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: address,
                enabled: !saving,
                decoration: const InputDecoration(
                  labelText: 'Địa chỉ cụ thể',
                  hintText: 'Số nhà, đường, quận/huyện',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: desc,
                enabled: !saving,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Mô tả ngắn về dịch vụ / điểm đến',
                ),
              ),
              if (formError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  formError,
                  style: const TextStyle(color: Color(0xffC92A2A), fontSize: 13),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: OutlinedButton(
                      onPressed: saving ? null : () => Navigator.pop(ctx, false),
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 16,
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheet(() {
                                saving = true;
                                formError = '';
                              });
                              final payload = {
                                'name': name.text.trim(),
                                'region': region.text.trim(),
                                'address': address.text.trim(),
                                'category': category.text.trim().isEmpty
                                    ? 'Điểm đến'
                                    : category.text.trim(),
                                'description': desc.text.trim(),
                              };
                              try {
                                if (existing == null) {
                                  await widget.api.createPartnerPlace(payload);
                                } else {
                                  await widget.api.updatePartnerPlace(
                                    existing['id'] as String,
                                    payload,
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } on Exception catch (e) {
                                setSheet(() {
                                  saving = false;
                                  formError = '$e';
                                });
                              }
                            },
                      child: Text(
                        saving
                            ? 'Đang lưu...'
                            : existing == null
                            ? 'Tạo địa điểm'
                            : 'Lưu thay đổi',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      _msg(existing == null ? 'Đã thêm địa điểm mới.' : 'Đã cập nhật địa điểm.');
      _reload();
    }
    name.dispose();
    region.dispose();
    address.dispose();
    category.dispose();
    desc.dispose();
  }

  Future<void> _submit(String id) async {
    try {
      await widget.api.submitPartnerPlace(id);
      _msg('Đã gửi địa điểm đi kiểm duyệt.');
      _reload();
    } on Exception catch (e) {
      _msg('$e');
    }
  }

  Future<void> _delete(JsonObject p) async {
    final ok = await _confirmDelete(
      context,
      'Xóa địa điểm?',
      'Bạn chắc chắn muốn xóa "${p['name']}"?',
    );
    if (!ok) return;
    try {
      await widget.api.deletePartnerPlace(p['id'] as String);
      _msg('Đã xóa địa điểm.');
      _reload();
    } on Exception catch (e) {
      _msg('$e');
    }
  }

  @override
  Widget build(BuildContext context) => _roleScaffold(
    context: context,
    accent: _partnerAccent,
    title: 'Quản lý địa điểm',
    subtitle: 'Tạo, chỉnh sửa và gửi kiểm duyệt cơ sở kinh doanh',
    icon: Icons.place_outlined,
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: _partnerAccent,
      foregroundColor: Colors.white,
      onPressed: () => _openForm(),
      icon: const Icon(Icons.add),
      label: const Text('Thêm địa điểm'),
    ),
    body: FutureBuilder<List<JsonObject>>(
      future: _places,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return _emptyState(
            Icons.store_mall_directory_outlined,
            'Chưa có địa điểm nào',
            'Nhấn "Thêm địa điểm" để tạo cơ sở đầu tiên của bạn.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final p = items[index];
              final status = p['moderationStatus'] as String? ?? 'Draft';
              final note = p['moderationNote'] as String?;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _partnerAccent.withValues(alpha: .10),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.place,
                              color: _partnerAccent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p['name'] as String,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${p['region']} • ${p['category'] ?? 'Điểm đến'}',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          statusChip(status),
                        ],
                      ),
                      if ((p['address'] as String?)?.isNotEmpty == true) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                p['address'] as String,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if ((p['description'] as String?)?.isNotEmpty == true) ...[
                        const SizedBox(height: 8),
                        Text(
                          p['description'] as String,
                          style: const TextStyle(color: _ink, height: 1.35),
                        ),
                      ],
                      if (note != null && note.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _navyTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Phản hồi kiểm duyệt: $note',
                            style: const TextStyle(
                              color: _partnerAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      const Divider(height: 22),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (status == 'Draft' || status == 'Rejected')
                            FilledButton.icon(
                              onPressed: () => _submit(p['id'] as String),
                              icon: const Icon(Icons.send, size: 16),
                              label: const Text('Gửi duyệt'),
                            ),
                          OutlinedButton.icon(
                            onPressed: () => _openForm(p),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Sửa'),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xffC92A2A),
                            ),
                            onPressed: () => _delete(p),
                            icon: const Icon(Icons.delete_outline, size: 16),
                            label: const Text('Xóa'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}

// ============================================================
// PARTNER: QUẢN LÝ VOUCHER
// ============================================================
class PartnerVouchersPage extends StatefulWidget {
  const PartnerVouchersPage({super.key, required this.api, this.onChanged});
  final DisaApi api;
  final VoidCallback? onChanged;

  @override
  State<PartnerVouchersPage> createState() => _PartnerVouchersPageState();
}

class _PartnerVouchersPageState extends State<PartnerVouchersPage> {
  late Future<List<JsonObject>> _vouchers = widget.api.getPartnerVouchers();
  List<JsonObject> _places = const [];

  @override
  void initState() {
    super.initState();
    widget.api.getPartnerPlaces().then((list) {
      if (mounted) setState(() => _places = list);
    }).catchError((_) {});
  }

  void _reload() => setState(() => _vouchers = widget.api.getPartnerVouchers());

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openForm([JsonObject? existing]) async {
    final formKey = GlobalKey<FormState>();
    final code = TextEditingController(text: existing?['code'] as String? ?? '');
    final title = TextEditingController(
      text: existing?['title'] as String? ?? '',
    );
    final desc = TextEditingController(
      text: existing?['description'] as String? ?? '',
    );
    final value = TextEditingController(
      text: existing != null
          ? (existing['discountValue'] as num).toStringAsFixed(0)
          : '20',
    );
    final points = TextEditingController(
      text: '${existing?['pointsCost'] ?? 100}',
    );
    final qty = TextEditingController(
      text: '${existing?['quantityTotal'] ?? 50}',
    );
    var discountType = existing?['discountType'] as String? ?? 'Percent';
    String? placeId = existing?['placeId'] as String?;
    var validTo = existing?['validTo'] is String
        ? (DateTime.tryParse(existing!['validTo'] as String) ??
              DateTime.now().add(const Duration(days: 90)))
        : DateTime.now().add(const Duration(days: 90));
    var saving = false;
    var formError = '';

    final saved = await _showFormSheet<bool>(
      context,
      title: existing == null ? 'Tạo voucher ưu đãi' : 'Chỉnh sửa voucher',
      subtitle: 'Điền đầy đủ mã, tên ưu đãi và điều kiện áp dụng',
      icon: Icons.local_offer_outlined,
      accent: _partnerAccent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 10,
                    child: TextFormField(
                      controller: code,
                      enabled: !saving,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Mã voucher *',
                        hintText: 'CAFE20',
                      ),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.length < 3) return 'Tối thiểu 3 ký tự';
                        if (t.contains(' ')) return 'Không chứa dấu cách';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 16,
                    child: TextFormField(
                      controller: title,
                      enabled: !saving,
                      decoration: const InputDecoration(
                        labelText: 'Tên ưu đãi *',
                        hintText: 'Giảm 20% đồ uống',
                      ),
                      validator: (v) => v == null || v.trim().length < 3
                          ? 'Nhập tên ưu đãi'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 10,
                    child: DropdownButtonFormField<String>(
                      initialValue: discountType,
                      decoration: const InputDecoration(labelText: 'Loại giảm'),
                      items: const [
                        DropdownMenuItem(value: 'Percent', child: Text('Theo %')),
                        DropdownMenuItem(
                          value: 'FixedAmount',
                          child: Text('Số tiền (đ)'),
                        ),
                      ],
                      onChanged: saving
                          ? null
                          : (v) => setSheet(() => discountType = v!),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 16,
                    child: TextFormField(
                      controller: value,
                      enabled: !saving,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: discountType == 'Percent'
                            ? 'Mức giảm (%) *'
                            : 'Số tiền giảm (VNĐ) *',
                      ),
                      validator: (v) {
                        final n = num.tryParse(v?.trim() ?? '');
                        if (n == null || n <= 0) return 'Nhập số > 0';
                        if (discountType == 'Percent' && n > 100) {
                          return 'Từ 1 đến 100%';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: points,
                      enabled: !saving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Điểm đổi *',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) return 'Số >= 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: qty,
                      enabled: !saving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Số lượng *',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 1) return 'Tối thiểu 1';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: saving
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: validTo.isAfter(DateTime.now())
                              ? validTo
                              : DateTime.now().add(const Duration(days: 30)),
                          firstDate: DateTime.now().add(const Duration(days: 1)),
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) setSheet(() => validTo = picked);
                      },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Hạn sử dụng',
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                  child: Text(formatDateShort(validTo.toIso8601String())),
                ),
              ),
              if (_places.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _places.any((p) => p['id'] == placeId)
                      ? placeId
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Áp dụng tại địa điểm (tùy chọn)',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Toàn bộ cơ sở của đối tác'),
                    ),
                    ..._places.map(
                      (p) => DropdownMenuItem<String?>(
                        value: p['id'] as String,
                        child: Text(p['name'] as String),
                      ),
                    ),
                  ],
                  onChanged: saving
                      ? null
                      : (v) => setSheet(() => placeId = v),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: desc,
                enabled: !saving,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Điều kiện áp dụng (tùy chọn)',
                ),
              ),
              if (formError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    formError,
                    style: const TextStyle(
                      color: Color(0xffC92A2A),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: OutlinedButton(
                      onPressed: saving ? null : () => Navigator.pop(ctx, false),
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 16,
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheet(() {
                                saving = true;
                                formError = '';
                              });
                              final now = DateTime.now().toUtc();
                              final payload = {
                                'placeId': placeId,
                                'code': code.text.trim().toUpperCase(),
                                'title': title.text.trim(),
                                'description': desc.text.trim(),
                                'discountType': discountType,
                                'discountValue': num.parse(value.text.trim()),
                                'pointsCost': int.parse(points.text.trim()),
                                'quantityTotal': int.parse(qty.text.trim()),
                                'validFrom':
                                    existing?['validFrom'] ??
                                    now
                                        .subtract(const Duration(days: 1))
                                        .toIso8601String(),
                                'validTo': validTo.toUtc().toIso8601String(),
                                'isActive': true,
                              };
                              try {
                                if (existing == null) {
                                  await widget.api.createPartnerVoucher(payload);
                                } else {
                                  await widget.api.updatePartnerVoucher(
                                    existing['id'] as String,
                                    payload,
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } on Exception catch (e) {
                                setSheet(() {
                                  saving = false;
                                  formError = '$e';
                                });
                              }
                            },
                      child: Text(
                        saving
                            ? 'Đang lưu...'
                            : existing == null
                            ? 'Tạo voucher'
                            : 'Lưu thay đổi',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      widget.onChanged?.call();
      _msg(existing == null ? 'Đã tạo voucher mới.' : 'Đã cập nhật voucher.');
      _reload();
    }
    code.dispose();
    title.dispose();
    desc.dispose();
    value.dispose();
    points.dispose();
    qty.dispose();
  }

  Future<void> _submit(String id) async {
    try {
      await widget.api.submitPartnerVoucher(id);
      _msg('Đã gửi voucher đi kiểm duyệt.');
      _reload();
    } on Exception catch (e) {
      _msg('$e');
    }
  }

  Future<void> _delete(JsonObject v) async {
    final ok = await _confirmDelete(
      context,
      'Xóa voucher?',
      'Bạn chắc chắn muốn xóa voucher "${v['title']}" (${v['code']})?',
    );
    if (!ok) return;
    try {
      await widget.api.deletePartnerVoucher(v['id'] as String);
      widget.onChanged?.call();
      _msg('Đã xóa voucher.');
      _reload();
    } on Exception catch (e) {
      _msg('$e');
    }
  }

  @override
  Widget build(BuildContext context) => _roleScaffold(
    context: context,
    accent: _partnerAccent,
    title: 'Quản lý voucher',
    subtitle: 'Phát hành ưu đãi cho khách du lịch đổi điểm & gắn chuyến đi',
    icon: Icons.local_offer_outlined,
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: _partnerAccent,
      foregroundColor: Colors.white,
      onPressed: () => _openForm(),
      icon: const Icon(Icons.add),
      label: const Text('Tạo voucher'),
    ),
    body: FutureBuilder<List<JsonObject>>(
      future: _vouchers,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return _emptyState(
            Icons.confirmation_num_outlined,
            'Chưa có voucher nào',
            'Nhấn "Tạo voucher" để phát hành ưu đãi đầu tiên.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final v = items[index];
              final status = v['moderationStatus'] as String? ?? 'Draft';
              final note = v['moderationNote'] as String?;
              final total = (v['quantityTotal'] as num?)?.toInt() ?? 1;
              final redeemed = (v['quantityRedeemed'] as num?)?.toInt() ?? 0;
              final ratio = total > 0 ? (redeemed / total).clamp(0.0, 1.0) : 0.0;
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Golden-ratio ticket header: ~38% discount badge | ~62% title & code
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: 112,
                            padding: const EdgeInsets.all(14),
                            color: _partnerAccent,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  formatDiscount(v),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${v['pointsCost']} điểm',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          v['title'] as String,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: _ink,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      statusChip(status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Mã: ${v['code']} • HSD: ${formatDateShort(v['validTo'])}',
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (v['placeName'] != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Cơ sở: ${v['placeName']}',
                                      style: const TextStyle(
                                        color: _muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(99),
                                          child: LinearProgressIndicator(
                                            value: ratio,
                                            minHeight: 6,
                                            backgroundColor: _border,
                                            color: _partnerAccent,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$redeemed/$total đã đổi',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: _muted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (note != null && note.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        color: _navyTint,
                        child: Text(
                          'Phản hồi kiểm duyệt: $note',
                          style: const TextStyle(
                            color: _partnerAccent,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (status == 'Draft' || status == 'Rejected')
                            FilledButton.icon(
                              onPressed: () => _submit(v['id'] as String),
                              icon: const Icon(Icons.send, size: 15),
                              label: const Text('Gửi duyệt'),
                            ),
                          OutlinedButton.icon(
                            onPressed: () => _openForm(v),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: const Text('Sửa'),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xffC92A2A),
                            ),
                            onPressed: () => _delete(v),
                            icon: const Icon(Icons.delete_outline, size: 15),
                            label: const Text('Xóa'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    ),
  );
}

// ============================================================
// PARTNER: XÁC NHẬN SỬ DỤNG VOUCHER
// ============================================================
class PartnerConfirmVoucherPage extends StatefulWidget {
  const PartnerConfirmVoucherPage({super.key, required this.api, this.onChanged});
  final DisaApi api;
  final VoidCallback? onChanged;

  @override
  State<PartnerConfirmVoucherPage> createState() =>
      _PartnerConfirmVoucherPageState();
}

class _PartnerConfirmVoucherPageState extends State<PartnerConfirmVoucherPage> {
  final _code = TextEditingController();
  bool _busy = false;
  String _error = '';
  JsonObject? _confirmed;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final text = _code.text.trim().toUpperCase();
    if (text.isEmpty) {
      setState(() => _error = 'Vui lòng nhập mã sử dụng voucher của khách.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
      _confirmed = null;
    });
    try {
      final result = await widget.api.confirmVoucherUsage(text);
      widget.onChanged?.call();
      if (mounted) {
        setState(() {
          _confirmed = result;
          _code.clear();
        });
      }
    } on Exception catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _roleScaffold(
    context: context,
    accent: _partnerAccent,
    title: 'Xác nhận voucher',
    subtitle: 'Nhập mã DISA-XXXXXXXX từ khách du lịch để áp dụng ưu đãi',
    icon: Icons.qr_code_scanner,
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Mã sử dụng của khách hàng',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Mỗi mã chỉ được xác nhận sử dụng 1 lần duy nhất.',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    fontSize: 16,
                  ),
                  onSubmitted: (_) => _confirm(),
                  decoration: const InputDecoration(
                    labelText: 'VD: DISA-A1B2C3D4',
                    prefixIcon: Icon(Icons.confirmation_num_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _busy ? null : _confirm,
                  icon: const Icon(Icons.verified_outlined),
                  label: Text(_busy ? 'Đang xác nhận...' : 'Xác nhận sử dụng'),
                ),
              ],
            ),
          ),
        ),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xffC92A2A)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error,
                      style: const TextStyle(color: Color(0xffC92A2A)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_confirmed != null) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xffE9F7F4),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle, color: _travelerAccent),
                      SizedBox(width: 8),
                      Text(
                        'Xác nhận thành công!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _travelerAccent,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  _receiptRow('Ưu đãi', '${_confirmed!['voucherTitle']}'),
                  _receiptRow('Mã sử dụng', '${_confirmed!['redemptionCode']}'),
                  _receiptRow(
                    'Khách hàng',
                    '${_confirmed!['travelerName']} (${_confirmed!['travelerEmail']})',
                  ),
                  if (_confirmed!['itineraryTitle'] != null)
                    _receiptRow('Chuyến đi', '${_confirmed!['itineraryTitle']}'),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _receiptRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: const TextStyle(color: _muted)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
          ),
        ),
      ],
    ),
  );
}

// ============================================================
// PARTNER: LỊCH SỬ & THỐNG KÊ VOUCHER
// ============================================================
class PartnerUsageStatsPage extends StatefulWidget {
  const PartnerUsageStatsPage({super.key, required this.api});
  final DisaApi api;

  @override
  State<PartnerUsageStatsPage> createState() => _PartnerUsageStatsPageState();
}

class _PartnerUsageStatsPageState extends State<PartnerUsageStatsPage> {
  late Future<JsonObject> _stats = widget.api.getPartnerVoucherUsage();

  void _reload() => setState(() => _stats = widget.api.getPartnerVoucherUsage());

  @override
  Widget build(BuildContext context) => _roleScaffold(
    context: context,
    accent: _partnerAccent,
    title: 'Lịch sử & thống kê voucher',
    subtitle: 'Theo dõi lượt đổi điểm và tỷ lệ sử dụng ưu đãi thực tế',
    icon: Icons.bar_chart_rounded,
    body: FutureBuilder<JsonObject>(
      future: _stats,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        final usages = jsonObjects(data['recentUsages']);
        final redeemed = (data['totalRedeemed'] as num?)?.toInt() ?? 0;
        final used = (data['totalUsed'] as num?)?.toInt() ?? 0;
        final rate = redeemed > 0 ? (used / redeemed) : 0.0;

        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _kpiCard(
                      'Tổng voucher',
                      '${data['totalVouchers']}',
                      Icons.local_offer_outlined,
                      _partnerAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _kpiCard(
                      'Đã đổi',
                      '$redeemed',
                      Icons.redeem,
                      const Color(0xff4263EB),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _kpiCard(
                      'Đã dùng',
                      '$used',
                      Icons.verified_outlined,
                      _travelerAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Tỷ lệ khách đến sử dụng',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                          ),
                          Text(
                            '${(rate * 100).toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _travelerAccent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: rate,
                          minHeight: 8,
                          backgroundColor: _border,
                          color: _travelerAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Lịch sử đổi & sử dụng gần đây',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 10),
              if (usages.isEmpty)
                _emptyState(
                  Icons.history,
                  'Chưa có lượt sử dụng nào',
                  'Lượt đổi và xác nhận voucher của khách sẽ xuất hiện tại đây.',
                )
              else
                ...usages.map(
                  (u) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        title: Text(
                          '${u['voucherTitle']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        subtitle: Text(
                          'Mã: ${u['redemptionCode']} • Khách: ${u['travelerName']}'
                          '${u['itineraryTitle'] != null ? '\nChuyến đi: ${u['itineraryTitle']}' : ''}'
                          '\nĐổi: ${formatDateShort(u['redeemedAt'])}'
                          '${u['usedAt'] != null ? ' • Dùng: ${formatDateShort(u['usedAt'])}' : ''}',
                          style: const TextStyle(color: _muted, height: 1.35),
                        ),
                        trailing: statusChip(u['status'] as String),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );

  Widget _kpiCard(String label, String value, IconData icon, Color color) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
            ],
          ),
        ),
      );
}

// ============================================================
// PARTNER: GỬI KIỂM DUYỆT & XEM KẾT QUẢ PHÊ DUYỆT
// ============================================================
class PartnerModerationPage extends StatefulWidget {
  const PartnerModerationPage({
    super.key,
    required this.api,
    this.title = 'Kết quả phê duyệt',
    this.showSubmitButton = false,
  });
  final DisaApi api;
  final String title;
  final bool showSubmitButton;

  @override
  State<PartnerModerationPage> createState() => _PartnerModerationPageState();
}

class _PartnerModerationPageState extends State<PartnerModerationPage> {
  late Future<List<JsonObject>> _requests = widget.api.getPartnerModeration();

  void _reload() => setState(() => _requests = widget.api.getPartnerModeration());

  Future<void> _submitManual() async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController();
    final content = TextEditingController();
    var saving = false;
    var formError = '';

    final saved = await _showFormSheet<bool>(
      context,
      title: 'Gửi nội dung kiểm duyệt',
      subtitle: 'Gửi đề xuất hoặc yêu cầu cập nhật tới Quản lý nội dung',
      icon: Icons.send_outlined,
      accent: _partnerAccent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: title,
                enabled: !saving,
                decoration: const InputDecoration(labelText: 'Tiêu đề *'),
                validator: (v) =>
                    v == null || v.trim().length < 3 ? 'Nhập tiêu đề' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: content,
                enabled: !saving,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Nội dung chi tiết *',
                ),
                validator: (v) =>
                    v == null || v.trim().length < 5 ? 'Nhập nội dung' : null,
              ),
              if (formError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  formError,
                  style: const TextStyle(color: Color(0xffC92A2A)),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: OutlinedButton(
                      onPressed: saving ? null : () => Navigator.pop(ctx, false),
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 16,
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheet(() {
                                saving = true;
                                formError = '';
                              });
                              try {
                                await widget.api.createPartnerModeration(
                                  title.text.trim(),
                                  content.text.trim(),
                                );
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } on Exception catch (e) {
                                setSheet(() {
                                  saving = false;
                                  formError = '$e';
                                });
                              }
                            },
                      child: Text(saving ? 'Đang gửi...' : 'Gửi kiểm duyệt'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã gửi nội dung kiểm duyệt.')),
      );
      _reload();
    }
    title.dispose();
    content.dispose();
  }

  @override
  Widget build(BuildContext context) => _roleScaffold(
    context: context,
    accent: _partnerAccent,
    title: widget.title,
    subtitle: 'Theo dõi trạng thái phê duyệt hồ sơ, địa điểm và voucher',
    icon: widget.showSubmitButton ? Icons.send_outlined : Icons.fact_check_outlined,
    floatingActionButton: widget.showSubmitButton
        ? FloatingActionButton.extended(
            backgroundColor: _partnerAccent,
            foregroundColor: Colors.white,
            onPressed: _submitManual,
            icon: const Icon(Icons.send),
            label: const Text('Gửi nội dung'),
          )
        : null,
    body: FutureBuilder<List<JsonObject>>(
      future: _requests,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return _emptyState(
            Icons.fact_check_outlined,
            'Chưa có yêu cầu kiểm duyệt nào',
            'Các địa điểm và voucher bạn gửi duyệt sẽ được liệt kê ở đây.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final r = items[index];
              final note = r['reviewerNote'] as String?;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r['title'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: _ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          statusChip(r['status'] as String),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Loại: ${r['targetType']} • Gửi ngày ${formatDateShort(r['submittedAt'])}',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      if ((r['content'] as String?)?.isNotEmpty == true) ...[
                        const SizedBox(height: 6),
                        Text(r['content'] as String),
                      ],
                      if (note != null && note.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _navyTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Phản hồi: $note',
                            style: const TextStyle(
                              color: _partnerAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}

// ============================================================
// MANAGER / ADMIN: DUYỆT NỘI DUNG & PHÊ DUYỆT ĐỐI TÁC
// ============================================================
class ModerationReviewPage extends StatefulWidget {
  const ModerationReviewPage({
    super.key,
    required this.api,
    required this.title,
    required this.pendingOnly,
    this.onChanged,
  });
  final DisaApi api;
  final String title;
  final bool pendingOnly;
  final VoidCallback? onChanged;

  @override
  State<ModerationReviewPage> createState() => _ModerationReviewPageState();
}

class _ModerationReviewPageState extends State<ModerationReviewPage> {
  late Future<List<JsonObject>> _requests = widget.api.getModerationRequests();

  void _reload() => setState(() => _requests = widget.api.getModerationRequests());

  Future<void> _review(JsonObject req) async {
    final note = TextEditingController();
    final decision = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(req['title'] as String),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đối tác: ${req['partnerName']}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(req['content'] as String? ?? ''),
            const SizedBox(height: 14),
            TextField(
              controller: note,
              decoration: const InputDecoration(
                labelText: 'Ghi chú phản hồi (tùy chọn)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Từ chối'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _managerAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Phê duyệt'),
          ),
        ],
      ),
    );
    if (decision != null) {
      try {
        await widget.api.reviewModerationRequest(
          req['id'] as String,
          approved: decision,
          note: note.text.trim(),
        );
        widget.onChanged?.call();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(decision ? 'Đã phê duyệt.' : 'Đã từ chối.'),
            ),
          );
          _reload();
        }
      } on Exception catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    }
    note.dispose();
  }

  @override
  Widget build(BuildContext context) => _roleScaffold(
    context: context,
    accent: _managerAccent,
    title: widget.title,
    subtitle: widget.pendingOnly
        ? 'Chạm vào từng mục chờ duyệt để phê duyệt hoặc từ chối'
        : 'Toàn bộ lịch sử kiểm duyệt nội dung đối tác',
    icon: widget.pendingOnly ? Icons.pending_actions : Icons.fact_check_outlined,
    body: FutureBuilder<List<JsonObject>>(
      future: _requests,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!
            .where((r) => !widget.pendingOnly || r['status'] == 'Pending')
            .toList();
        if (items.isEmpty) {
          return _emptyState(
            Icons.check_circle_outline,
            'Không có yêu cầu nào',
            widget.pendingOnly
                ? 'Tất cả yêu cầu kiểm duyệt đã được xử lý.'
                : 'Chưa có lịch sử kiểm duyệt.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final r = items[index];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  title: Text(
                    r['title'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  subtitle: Text(
                    'Đối tác: ${r['partnerName']} • ${r['targetType']}'
                    '${(r['content'] as String?)?.isNotEmpty == true ? '\n${r['content']}' : ''}',
                    style: const TextStyle(color: _muted, height: 1.35),
                  ),
                  trailing: statusChip(r['status'] as String),
                  onTap: r['status'] == 'Pending' ? () => _review(r) : null,
                ),
              );
            },
          ),
        );
      },
    ),
  );
}

class PartnersApprovalPage extends StatefulWidget {
  const PartnersApprovalPage({
    super.key,
    required this.api,
    required this.title,
    required this.canApprove,
    this.onChanged,
  });
  final DisaApi api;
  final String title;
  final bool canApprove;
  final VoidCallback? onChanged;

  @override
  State<PartnersApprovalPage> createState() => _PartnersApprovalPageState();
}

class _PartnersApprovalPageState extends State<PartnersApprovalPage> {
  late Future<List<JsonObject>> _partners = widget.api.getModerationPartners();

  void _reload() => setState(() => _partners = widget.api.getModerationPartners());

  Future<void> _review(JsonObject p, bool approved) async {
    try {
      await widget.api.reviewPartner(p['id'] as String, approved: approved);
      widget.onChanged?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approved ? 'Đã phê duyệt đối tác.' : 'Đã từ chối đối tác.',
            ),
          ),
        );
        _reload();
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => _roleScaffold(
    context: context,
    accent: widget.canApprove ? _adminAccent : _managerAccent,
    title: widget.title,
    subtitle: widget.canApprove
        ? 'Phê duyệt hồ sơ doanh nghiệp đăng ký làm đối tác DISA'
        : 'Theo dõi danh sách và hoạt động của các đối tác',
    icon: Icons.handshake_outlined,
    body: FutureBuilder<List<JsonObject>>(
      future: _partners,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return _emptyState(
            Icons.handshake_outlined,
            'Chưa có đối tác nào',
            'Các đối tác đăng ký sẽ hiển thị tại đây.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final p = items[index];
              final status = p['approvalStatus'] as String;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              p['businessName'] as String,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: _ink,
                              ),
                            ),
                          ),
                          statusChip(status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${p['ownerName']} (${p['email']})'
                        '\nĐịa điểm: ${p['placeCount']} • Voucher: ${p['voucherCount']}',
                        style: const TextStyle(color: _muted, height: 1.35),
                      ),
                      if (widget.canApprove && status == 'Pending') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            FilledButton(
                              onPressed: () => _review(p, true),
                              child: const Text('Phê duyệt'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => _review(p, false),
                              child: const Text('Từ chối'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
