import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'disa_api.dart';
import 'partner_pages.dart';

const _teal = Color(0xff087F70);
const _ink = Color(0xff172E38);
const _muted = Color(0xff5C727D);
const _canvas = Color(0xffF4F7FA);

class TravelerVouchersPage extends StatefulWidget {
  const TravelerVouchersPage({super.key, required this.api, this.onChanged});
  final DisaApi api;
  final VoidCallback? onChanged;

  @override
  State<TravelerVouchersPage> createState() => _TravelerVouchersPageState();
}

class _TravelerVouchersPageState extends State<TravelerVouchersPage> {
  int _points = 0;
  List<JsonObject> _available = const [];
  List<JsonObject> _mine = const [];
  List<JsonObject> _itineraries = const [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final results = await Future.wait([
        widget.api.getProfile(),
        widget.api.getAvailableVouchers(),
        widget.api.getMyVouchers(),
        widget.api.getItineraries(),
      ]);
      if (!mounted) return;
      setState(() {
        _points =
            ((results[0] as JsonObject)['rewardPoints'] as num?)?.toInt() ?? 0;
        _available = results[1] as List<JsonObject>;
        _mine = results[2] as List<JsonObject>;
        _itineraries = results[3] as List<JsonObject>;
      });
    } on Exception catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<String?> _pickItineraryId({String? current}) async {
    return showDialog<String?>(
      context: context,
      builder: (ctx) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Chọn chuyến đi để gắn voucher'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, ''),
            child: const ListTile(
              leading: Icon(Icons.link_off),
              title: Text('Chỉ lưu vào ví (chưa gắn chuyến đi)'),
            ),
          ),
          for (final trip in _itineraries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, trip['id'] as String),
              child: ListTile(
                leading: Icon(
                  trip['id'] == current ? Icons.check_circle : Icons.map_outlined,
                  color: _teal,
                ),
                title: Text(trip['title'] as String),
                subtitle: Text(trip['destination'] as String? ?? ''),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _redeem(JsonObject voucher) async {
    String? itineraryId;
    if (_itineraries.isNotEmpty) {
      final picked = await _pickItineraryId();
      if (picked == null) return;
      itineraryId = picked.isEmpty ? null : picked;
    }
    try {
      final uv = await widget.api.redeemVoucher(
        voucher['id'] as String,
        itineraryId: itineraryId,
      );
      widget.onChanged?.call();
      _msg('Đổi thành công! Mã sử dụng: ${uv['redemptionCode']}');
      await _load();
    } on Exception catch (e) {
      _msg('$e');
    }
  }

  Future<void> _attach(JsonObject uv) async {
    final picked = await _pickItineraryId(current: uv['itineraryId'] as String?);
    if (picked == null) return;
    try {
      await widget.api.attachVoucherToItinerary(
        uv['id'] as String,
        picked.isEmpty ? null : picked,
      );
      _msg(
        picked.isEmpty
            ? 'Đã gỡ voucher khỏi chuyến đi.'
            : 'Đã gắn voucher vào chuyến đi.',
      );
      await _load();
    } on Exception catch (e) {
      _msg('$e');
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        title: const Text('Voucher & Điểm thưởng'),
        bottom: const TabBar(
          labelColor: _teal,
          indicatorColor: _teal,
          tabs: [
            Tab(text: 'Ưu đãi có sẵn'),
            Tab(text: 'Voucher của tôi'),
          ],
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error),
                      TextButton(onPressed: _load, child: const Text('Thử lại')),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: _teal,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .18),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Icon(
                                Icons.stars_rounded,
                                color: Color(0xffFFD58A),
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Điểm thưởng hiện có',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '$_points điểm',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${_mine.length} trong ví',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [_buildAvailable(), _buildMine()],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    ),
  );

  Widget _buildAvailable() {
    if (_available.isEmpty) {
      return const Center(child: Text('Hiện chưa có voucher khả dụng.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _available.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final v = _available[index];
          final cost = (v['pointsCost'] as num).toInt();
          return Card(
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 108,
                    padding: const EdgeInsets.all(12),
                    color: _teal,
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
                        Text(
                          'Còn ${v['quantityRemaining']}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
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
                          Text(
                            v['title'] as String,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${v['partnerName']}'
                            '${v['placeName'] != null ? ' • ${v['placeName']}' : ''}',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                          if ((v['description'] as String?)?.isNotEmpty ==
                              true) ...[
                            const SizedBox(height: 4),
                            Text(
                              v['description'] as String,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: _ink),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'HSD: ${formatDateShort(v['validTo'])}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _muted,
                                  ),
                                ),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: _points >= cost
                                    ? () => _redeem(v)
                                    : null,
                                child: Text('Đổi $cost điểm'),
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
          );
        },
      ),
    );
  }

  Widget _buildMine() {
    if (_mine.isEmpty) {
      return const Center(child: Text('Bạn chưa đổi voucher nào.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _mine.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final uv = _mine[index];
          final code = uv['redemptionCode'] as String;
          final status = uv['status'] as String;
          final tripTitle = uv['itineraryTitle'] as String?;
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
                          uv['voucherTitle'] as String,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      statusChip(status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${uv['partnerName']} • ${formatDiscount(uv)} • HSD: ${formatDateShort(uv['validTo'])}',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffF4F7FA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xffDDE5EA)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            code,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              letterSpacing: 1.4,
                              color: _ink,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Sao chép mã',
                          icon: const Icon(Icons.copy, size: 18, color: _teal),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: code));
                            _msg('Đã sao chép mã $code');
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tripTitle != null
                              ? 'Đang gắn: $tripTitle'
                              : 'Chưa gắn vào chuyến đi nào',
                          style: const TextStyle(fontSize: 13, color: _muted),
                        ),
                      ),
                      if (status == 'Redeemed')
                        OutlinedButton.icon(
                          onPressed: () => _attach(uv),
                          icon: const Icon(Icons.luggage, size: 16),
                          label: Text(
                            tripTitle != null ? 'Đổi chuyến đi' : 'Gắn chuyến đi',
                          ),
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
  }
}
