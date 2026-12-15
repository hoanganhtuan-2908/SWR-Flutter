import 'package:flutter/material.dart';

import 'disa_api.dart';
import 'group_trip.dart';
import 'partner_pages.dart';

String itineraryStatus(Object? status) => switch (status) {
  'Draft' => 'Bản nháp',
  'Planned' => 'Đã lên kế hoạch',
  'InProgress' => 'Đang diễn ra',
  'Completed' => 'Đã hoàn thành',
  _ => '$status',
};

String _date(BuildContext context, Object? value) =>
    MaterialLocalizations.of(context).formatShortDate(DateTime.parse('$value'));

class ItinerariesPage extends StatefulWidget {
  const ItinerariesPage({
    super.key,
    required this.api,
    required this.session,
    this.history = false,
  });

  final DisaApi api;
  final Session session;
  final bool history;

  @override
  State<ItinerariesPage> createState() => _ItinerariesPageState();
}

class _ItinerariesPageState extends State<ItinerariesPage> {
  late Future<List<JsonObject>> _trips = _load();

  Future<List<JsonObject>> _load() => widget.history
      ? widget.api.getItineraryHistory()
      : widget.api.getItineraries();

  Future<void> _reload() async {
    setState(() => _trips = _load());
    try {
      await _trips;
    } on Exception {
      // FutureBuilder displays the error and the retry action.
    }
  }

  Future<void> _create() async {
    final created = await Navigator.of(context).push<JsonObject>(
      MaterialPageRoute(builder: (_) => _ItineraryEditor(api: widget.api)),
    );
    if (created != null && mounted) await _reload();
  }

  Future<void> _open(String id) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _ItineraryDetail(api: widget.api, session: widget.session, id: id),
      ),
    );
    if (changed != false && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.history ? 'Lịch sử chuyến đi' : 'Lập kế hoạch'),
    ),
    floatingActionButton: widget.history
        ? null
        : FloatingActionButton.extended(
            onPressed: _create,
            icon: const Icon(Icons.add),
            label: const Text('Tạo lịch trình'),
          ),
    body: FutureBuilder<List<JsonObject>>(
      future: _trips,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _LoadError(error: snapshot.error!, retry: _reload);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final trips = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              if (trips.isEmpty)
                Text(
                  widget.history
                      ? 'Chưa có chuyến đi đã hoàn thành.'
                      : 'Chưa có lịch trình.',
                ),
              for (final trip in trips)
                Card(
                  child: ListTile(
                    leading: Icon(
                      trip['travelType'] == 'Group'
                          ? Icons.groups
                          : Icons.luggage_outlined,
                    ),
                    title: Text(trip['title'] as String),
                    subtitle: Text(
                      '${trip['destination']} • ${itineraryStatus(trip['status'])}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(trip['id'] as String),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _ItineraryDetail extends StatefulWidget {
  const _ItineraryDetail({
    required this.api,
    required this.session,
    required this.id,
  });

  final DisaApi api;
  final Session session;
  final String id;

  @override
  State<_ItineraryDetail> createState() => _ItineraryDetailState();
}

class _ItineraryDetailState extends State<_ItineraryDetail> {
  late Future<JsonObject> _trip = widget.api.getItinerary(widget.id);
  List<JsonObject> _vouchers = const [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  Future<void> _loadVouchers() async {
    try {
      final list = await widget.api.getItineraryVouchers(widget.id);
      if (mounted) setState(() => _vouchers = list);
    } on Exception {
      // Keep itinerary details usable even if vouchers fail to load.
    }
  }

  Future<void> _attachVoucher() async {
    final mine = await widget.api.getMyVouchers();
    final usable = mine
        .where((v) => v['status'] == 'Redeemed' && v['itineraryId'] != widget.id)
        .toList();
    if (!mounted) return;
    if (usable.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bạn chưa có voucher khả dụng trong ví. Hãy vào mục Voucher để đổi trước.',
          ),
        ),
      );
      return;
    }
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Chọn voucher gắn vào chuyến đi'),
        children: [
          for (final uv in usable)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, uv['id'] as String),
              child: ListTile(
                leading: const Icon(Icons.local_offer_outlined),
                title: Text(uv['voucherTitle'] as String),
                subtitle: Text(
                  '${uv['partnerName']} • Mã: ${uv['redemptionCode']}',
                ),
              ),
            ),
        ],
      ),
    );
    if (selected == null) return;
    await _perform(() async {
      await widget.api.attachVoucherToItinerary(selected, widget.id);
      await _loadVouchers();
    });
  }

  Future<void> _detachVoucher(String userVoucherId) async {
    await _perform(() async {
      await widget.api.attachVoucherToItinerary(userVoucherId, null);
      await _loadVouchers();
    });
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _replace(JsonObject? trip) {
    if (mounted && trip != null) setState(() => _trip = Future.value(trip));
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Xóa lịch trình này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await widget.api.deleteItinerary(widget.id);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chi tiết lịch trình')),
    body: FutureBuilder<JsonObject>(
      future: _trip,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _LoadError(
            error: snapshot.error!,
            retry: () {
              setState(() => _trip = widget.api.getItinerary(widget.id));
            },
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final trip = snapshot.data!;
        final status = trip['status'];
        final draft = status == 'Draft';
        final individual = trip['travelType'] == 'Individual';
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              trip['title'] as String,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text('${trip['destination']} • ${itineraryStatus(status)}'),
            Text(
              '${_date(context, trip['startDate'])} – ${_date(context, trip['endDate'])}',
            ),
            Text(
              'Ngân sách ${trip['budget']} VNĐ • ${individual ? 'Cá nhân' : 'Theo nhóm'}',
            ),
            if (trip['description'] case final String description
                when description.isNotEmpty)
              Text(description),
            if (trip['preferences'] case final String preferences
                when preferences.isNotEmpty)
              Text('Sở thích: $preferences'),
            const SizedBox(height: 12),
            for (final item in jsonObjects(trip['items']))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.place_outlined),
                title: Text('Ngày ${item['dayNumber']} • ${item['placeName']}'),
                subtitle: item['address'] == null
                    ? null
                    : Text(item['address'] as String),
              ),
            const Divider(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Voucher áp dụng cho chuyến đi',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: _busy ? null : _attachVoucher,
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Gắn voucher'),
                ),
              ],
            ),
            if (_vouchers.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Chưa có voucher nào được gắn vào chuyến đi này.',
                  style: TextStyle(color: Colors.blueGrey),
                ),
              )
            else
              for (final uv in _vouchers)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.local_offer, color: Color(0xff087F70)),
                    title: Text(
                      uv['voucherTitle'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${uv['partnerName']} • Mã: ${uv['redemptionCode']}',
                    ),
                    trailing: uv['status'] == 'Redeemed'
                        ? IconButton(
                            tooltip: 'Gỡ khỏi chuyến đi',
                            icon: const Icon(Icons.close),
                            onPressed: _busy
                                ? null
                                : () => _detachVoucher(uv['id'] as String),
                          )
                        : statusChip(uv['status'] as String),
                  ),
                ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (draft) ...[
              FilledButton.tonal(
                onPressed: _busy
                    ? null
                    : () => _perform(() async {
                        final updated = await Navigator.of(context)
                            .push<JsonObject>(
                              MaterialPageRoute(
                                builder: (_) => _ItineraryEditor(
                                  api: widget.api,
                                  existing: trip,
                                ),
                              ),
                            );
                        _replace(updated);
                      }),
                child: const Text('Chỉnh sửa'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _perform(_delete),
                child: const Text('Xóa lịch trình'),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _perform(() async {
                        await Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => GroupTripPage(
                              api: widget.api,
                              session: widget.session,
                              initialItineraryId: widget.id,
                            ),
                          ),
                        );
                        if (mounted) {
                          _replace(await widget.api.getItinerary(widget.id));
                        }
                      }),
                icon: const Icon(Icons.groups_outlined),
                label: const Text('Tạo nhóm từ lịch trình này'),
              ),
            ],
            if (individual && (draft || status == 'Planned'))
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _perform(() async {
                        _replace(await widget.api.startItinerary(widget.id));
                      }),
                child: const Text('Bắt đầu chuyến đi'),
              ),
            if (individual && status == 'InProgress')
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _perform(() async {
                        _replace(await widget.api.completeItinerary(widget.id));
                      }),
                child: const Text('Hoàn thành chuyến đi'),
              ),
          ],
        );
      },
    ),
  );
}

class _ItineraryEditor extends StatefulWidget {
  const _ItineraryEditor({required this.api, this.existing});

  final DisaApi api;
  final JsonObject? existing;

  @override
  State<_ItineraryEditor> createState() => _ItineraryEditorState();
}

class _ItineraryEditorState extends State<_ItineraryEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = _field('title');
  late final _destination = _field('destination');
  late final _description = _field('description');
  late final _preferences = _field('preferences');
  late final _budget = _field('budget', '0');
  late DateTime _start =
      _readDate('startDate') ?? DateUtils.dateOnly(DateTime.now());
  late DateTime _end = _readDate('endDate') ?? _start;
  late String _type = widget.existing?['travelType'] as String? ?? 'Individual';
  late final _items = jsonObjects(widget.existing?['items'] ?? []).toList();
  bool _saving = false;
  String? _error;

  TextEditingController _field(String key, [String fallback = '']) =>
      TextEditingController(
        text: widget.existing?[key]?.toString() ?? fallback,
      );

  DateTime? _readDate(String key) {
    final value = widget.existing?[key] as String?;
    return value == null ? null : DateUtils.dateOnly(DateTime.parse(value));
  }

  int get _days =>
      DateTime.utc(
        _end.year,
        _end.month,
        _end.day,
      ).difference(DateTime.utc(_start.year, _start.month, _start.day)).inDays +
      1;

  Future<void> _pickDate(bool start) async {
    final initial = start ? _start : _end;
    final first = start ? DateTime(1900) : _start;
    final last = DateTime(initial.year + 100, 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _start = picked;
        if (_end.isBefore(picked)) _end = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _editItem([int? index]) async {
    final existing = index == null ? null : _items[index];
    final changed = await showDialog<JsonObject>(
      context: context,
      builder: (_) => _StopEditor(item: existing, days: _days),
    );
    if (!mounted || changed == null) return;
    setState(() {
      if (index == null) {
        _items.add(changed);
      } else {
        _items[index] = changed;
      }
    });
  }

  void _suggestStops() {
    final destination = _destination.text.trim();
    if (destination.isEmpty || _days > 200) {
      setState(
        () => _error =
            'Nhập điểm đến và chọn chuyến đi tối đa 200 ngày để tạo gợi ý.',
      );
      return;
    }
    setState(() {
      _error = null;
      _items.addAll([
        for (var day = 1; day <= _days; day++)
          {
            'placeName': destination,
            'dayNumber': day,
            'description': 'Khám phá địa điểm, ăn uống và nghỉ ngơi',
          },
      ]);
    });
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_days > 365 ||
        _items.any((item) => (item['dayNumber'] as int) > _days)) {
      setState(
        () => _error =
            'Chuyến đi tối đa 365 ngày. Ngày của mỗi điểm dừng phải nằm trong chuyến đi.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final draft = <String, dynamic>{
      'title': _title.text.trim(),
      'destination': _destination.text.trim(),
      'description': _description.text.trim(),
      'preferences': _preferences.text.trim(),
      'budget': num.parse(_budget.text.trim()),
      'startDate': _start.toIso8601String(),
      'endDate': _end.toIso8601String(),
      'travelType': _type,
      'items': [
        for (final (index, item) in _items.indexed)
          {...item, 'sortOrder': index},
      ],
    };
    try {
      final id = widget.existing?['id'] as String?;
      final saved = id == null
          ? await widget.api.createItinerary(draft)
          : await widget.api.updateItinerary(id, draft);
      if (mounted) Navigator.pop(context, saved);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _destination,
      _description,
      _preferences,
      _budget,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool money = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: !_saving,
      decoration: InputDecoration(labelText: label),
      maxLength: required ? 200 : null,
      keyboardType: money
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      validator: (value) {
        if (required && value!.trim().isEmpty) return 'Vui lòng nhập $label.';
        if (money) {
          final budget = num.tryParse(value!.trim());
          if (budget == null ||
              !budget.isFinite ||
              budget < 0 ||
              budget > 1000000000) {
            return 'Nhập ngân sách từ 0 đến 1.000.000.000 VNĐ.';
          }
        }
        return null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.existing == null ? 'Tạo lịch trình' : 'Chỉnh sửa lịch trình',
      ),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _input(_title, 'Tên lịch trình', required: true),
          _input(_destination, 'Điểm đến', required: true),
          _input(_description, 'Mô tả'),
          _input(_preferences, 'Sở thích'),
          _input(_budget, 'Ngân sách (VNĐ)', money: true),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Loại chuyến đi'),
            items: const [
              DropdownMenuItem(value: 'Individual', child: Text('Cá nhân')),
              DropdownMenuItem(value: 'Group', child: Text('Theo nhóm')),
            ],
            onChanged: _saving ? null : (value) => _type = value ?? _type,
          ),
          ListTile(
            title: Text(
              'Ngày đi • ${_date(context, _start.toIso8601String())}',
            ),
            trailing: const Icon(Icons.calendar_today),
            onTap: _saving ? null : () => _pickDate(true),
          ),
          ListTile(
            title: Text('Ngày về • ${_date(context, _end.toIso8601String())}'),
            trailing: const Icon(Icons.calendar_today),
            onTap: _saving ? null : () => _pickDate(false),
          ),
          for (final (index, item) in _items.indexed)
            ListTile(
              title: Text('Ngày ${item['dayNumber']} • ${item['placeName']}'),
              onTap: _saving ? null : () => _editItem(index),
              trailing: IconButton(
                tooltip: 'Xóa điểm dừng',
                onPressed: _saving
                    ? null
                    : () => setState(() => _items.removeAt(index)),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _saving || _items.length >= 200
                ? null
                : () => _editItem(),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Thêm điểm dừng'),
          ),
          if (widget.existing == null && _items.isEmpty)
            TextButton(
              onPressed: _saving ? null : _suggestStops,
              child: const Text('Gợi ý lịch trình mẫu'),
            ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_saving) const LinearProgressIndicator(),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Lưu lịch trình'),
          ),
        ],
      ),
    ),
  );
}

class _StopEditor extends StatefulWidget {
  const _StopEditor({required this.item, required this.days});

  final JsonObject? item;
  final int days;

  @override
  State<_StopEditor> createState() => _StopEditorState();
}

class _StopEditorState extends State<_StopEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.item?['placeName'] as String?,
  );
  late final _address = TextEditingController(
    text: widget.item?['address'] as String?,
  );
  late final _day = TextEditingController(
    text: '${widget.item?['dayNumber'] ?? 1}',
  );

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _day.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Điểm dừng'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Tên địa điểm'),
              validator: (value) =>
                  value!.trim().isEmpty ? 'Nhập tên địa điểm.' : null,
            ),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Địa chỉ'),
            ),
            TextFormField(
              controller: _day,
              decoration: const InputDecoration(labelText: 'Ngày thứ'),
              keyboardType: TextInputType.number,
              validator: (value) {
                final day = int.tryParse(value!.trim()) ?? 0;
                return day < 1 || day > widget.days || day > 365
                    ? 'Chọn ngày trong chuyến đi.'
                    : null;
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, <String, dynamic>{
            ...?widget.item,
            'placeName': _name.text.trim(),
            'address': _address.text.trim(),
            'dayNumber': int.parse(_day.text.trim()),
          });
        },
        child: const Text('Lưu'),
      ),
    ],
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.retry});

  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$error', textAlign: TextAlign.center),
          OutlinedButton(onPressed: retry, child: const Text('Thử lại')),
        ],
      ),
    ),
  );
}
