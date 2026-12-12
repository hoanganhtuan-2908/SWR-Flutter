import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'disa_api.dart';

String _groupStatus(Object? status) => switch (status) {
  'Waiting' => 'Chờ bắt đầu',
  'InProgress' => 'Đang diễn ra',
  'Completed' => 'Đã kết thúc',
  'Cancelled' => 'Đã hủy',
  _ => '$status',
};

class GroupTripPage extends StatefulWidget {
  const GroupTripPage({
    super.key,
    required this.api,
    required this.session,
    this.initialItineraryId,
  });

  final DisaApi api;
  final Session session;
  final String? initialItineraryId;

  @override
  State<GroupTripPage> createState() => _GroupTripPageState();
}

class _GroupTripPageState extends State<GroupTripPage> {
  final _code = TextEditingController();
  List<JsonObject> _groups = [];
  List<JsonObject> _itineraries = [];
  late String? _selectedId = widget.initialItineraryId;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_run(_load));
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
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

  Future<void> _load() async {
    final results = await Future.wait([
      widget.api.getMyGroups(),
      widget.api.getItineraries(),
    ]);
    final used = results.first.map((group) => group['itineraryId']).toSet();
    final available = results.last
        .where(
          (trip) =>
              !used.contains(trip['id']) &&
              (trip['status'] == 'Draft' || trip['status'] == 'Planned'),
        )
        .toList();
    if (!mounted) return;
    setState(() {
      _groups = results.first;
      _itineraries = available;
      if (!_itineraries.any((trip) => trip['id'] == _selectedId)) {
        _selectedId = _itineraries.firstOrNull?['id'] as String?;
      }
    });
  }

  Future<void> _open(JsonObject group) async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _GroupDetail(
          api: widget.api,
          session: widget.session,
          initial: group,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _create() async {
    final trip = _itineraries.firstWhere((trip) => trip['id'] == _selectedId);
    final settings = await showDialog<JsonObject>(
      context: context,
      builder: (_) => _GroupSettings(initial: {'name': trip['title']}),
    );
    if (settings == null || !mounted) return;
    await _open(
      await widget.api.createGroup({...settings, 'itineraryId': trip['id']}),
    );
  }

  Future<void> _join() async {
    final code = _code.text.trim().toUpperCase();
    if (code.length < 6 || code.length > 12) {
      throw const ApiException('Mã mời phải có từ 6 đến 12 ký tự.');
    }
    final group = await widget.api.joinGroup(code);
    if (mounted) _code.clear();
    await _open(group);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Chuyến đi nhóm'),
      actions: [
        IconButton(
          tooltip: 'Làm mới',
          onPressed: _busy ? null : () => _run(_load),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: () => _run(_load),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          Text('Nhóm của tôi', style: Theme.of(context).textTheme.titleLarge),
          if (!_busy && _groups.isEmpty)
            const Text('Bạn chưa tham gia nhóm nào.'),
          for (final group in _groups)
            Card(
              child: ListTile(
                title: Text(group['name'] as String),
                subtitle: Text(
                  '${_groupStatus(group['status'])} • ${group['memberCount']} thành viên',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _busy ? null : () => _run(() => _open(group)),
              ),
            ),
          const SizedBox(height: 24),
          if (_itineraries.isEmpty && !_busy)
            const Text('Hãy tạo lịch trình trong mục Lập kế hoạch để mở nhóm.'),
          if (_itineraries.isNotEmpty)
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Lịch trình chung'),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedId,
                  isExpanded: true,
                  isDense: true,
                  items: [
                    for (final trip in _itineraries)
                      DropdownMenuItem(
                        value: trip['id'] as String,
                        child: Text(
                          trip['title'] as String,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (id) => setState(() => _selectedId = id),
                ),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy || _selectedId == null
                ? null
                : () => _run(_create),
            icon: const Icon(Icons.group_add),
            label: const Text('Tạo chuyến đi nhóm'),
          ),
          const Divider(height: 32),
          TextField(
            controller: _code,
            enabled: !_busy,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Mã mời'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(_join),
            icon: const Icon(Icons.login),
            label: const Text('Tham gia nhóm'),
          ),
        ],
      ),
    ),
  );
}

class _GroupDetail extends StatefulWidget {
  const _GroupDetail({
    required this.api,
    required this.session,
    required this.initial,
  });

  final DisaApi api;
  final Session session;
  final JsonObject initial;

  @override
  State<_GroupDetail> createState() => _GroupDetailState();
}

class _GroupDetailState extends State<_GroupDetail>
    with WidgetsBindingObserver {
  static const _gpsSettings = LocationSettings(
    accuracy: LocationAccuracy.high,
    timeLimit: Duration(seconds: 12),
  );
  final _map = MapController();
  late JsonObject _group = widget.initial;
  List<JsonObject> _members = [];
  List<JsonObject> _alerts = [];
  Map<String, JsonObject> _locations = {};
  StreamSubscription<void>? _hubSubscription;
  Timer? _refreshTimer, _gpsTimer, _locationRefresh;
  Future<void>? _gpsStart, _gpsSend, _gpsStop;
  bool _foreground = true, _loading = false, _busy = false, _mapReady = false;
  bool _publishing = false, _needsStop = false, _acquiring = false;
  int _revision = 0, _gpsGeneration = 0;
  String? _error, _refreshError, _gpsError;

  DisaApi get _api => widget.api;
  String get _id => widget.initial['id'] as String;
  String get _userId => widget.session.userId;
  bool get _leader => _group['leaderId'] == _userId;
  bool get _active => _group['status'] == 'InProgress';
  bool get _waiting => _group['status'] == 'Waiting';
  bool get _serverSharing => _locations[_userId]?['isSharingLocation'] == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _members = jsonObjects(widget.initial['members']);
    _hubSubscription = _api.watchLocations(_id).listen((_) {
      _locationRefresh ??= Timer(const Duration(milliseconds: 350), () {
        _locationRefresh = null;
        unawaited(_refresh(onlyLocations: true));
      });
    });
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _refresh(),
    );
    unawaited(_refresh());
  }

  Future<void> _refresh({bool onlyLocations = false}) async {
    if (!mounted || !_foreground || _busy || _loading) return;
    _loading = true;
    final revision = _revision;
    try {
      final results = await Future.wait<Object>([
        _api.getLocations(_id),
        _api.getAlerts(_id),
        if (!onlyLocations) ...[_api.getGroup(_id), _api.getMembers(_id)],
      ]);
      if (!mounted || revision != _revision) return;
      final firstLocation = !_locations.values.any(
        (location) => _point(location) != null,
      );
      setState(() {
        _locations = {
          for (final location in results[0] as List<JsonObject>)
            location['userId'] as String: location,
        };
        _alerts = results[1] as List<JsonObject>;
        if (!onlyLocations) {
          _group = results[2] as JsonObject;
          _members = results[3] as List<JsonObject>;
        }
        _refreshError = null;
      });
      if (!_active && _publishing) {
        _cancelGps();
        _needsStop = false;
      }
      if (firstLocation && _mapReady) {
        final first = _locations.values
            .map(_point)
            .whereType<LatLng>()
            .firstOrNull;
        if (first != null) _map.move(first, 15);
      }
    } on Exception catch (error) {
      if (mounted && revision == _revision) {
        setState(() => _refreshError = '$error');
      }
    } finally {
      _loading = false;
      if (mounted && revision != _revision) unawaited(_refresh());
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _revision++;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        unawaited(_refresh());
      }
    }
  }

  void _replaceGroup(JsonObject group) {
    if (!mounted) return;
    setState(() {
      _group = group;
      _members = jsonObjects(group['members']);
      if (!_active) _locations = {};
    });
  }

  Future<void> _editSettings() async {
    final settings = await showDialog<JsonObject>(
      context: context,
      builder: (_) => _GroupSettings(initial: _group),
    );
    if (settings != null && mounted) {
      _replaceGroup(await _api.updateGroupSettings(_id, settings));
    }
  }

  Future<void> _enableGps() async {
    final consent = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Chia sẻ vị trí của bạn?'),
        content: const Text(
          'Các thành viên trong nhóm có thể xem vị trí của bạn trong chuyến đi. Bạn có thể dừng chia sẻ bất cứ lúc nào.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Đồng ý'),
          ),
        ],
      ),
    );
    if (consent != true || !mounted || !_foreground) return;
    final generation = ++_gpsGeneration;
    if (!kIsWeb) {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const ApiException('Hãy bật dịch vụ định vị.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const ApiException('Bạn chưa cấp quyền truy cập vị trí.');
      }
    }
    final initial = await Geolocator.getCurrentPosition(
      locationSettings: _gpsSettings,
    );
    if (!mounted || !_foreground || generation != _gpsGeneration) return;
    if (_gpsStop case final pending?) await pending;
    if (!mounted || !_foreground || generation != _gpsGeneration) return;
    _needsStop = true;
    try {
      await (_gpsStart = _api.startSharing(_id));
    } finally {
      _gpsStart = null;
    }
    if (!mounted || !_foreground || generation != _gpsGeneration) return;
    setState(() {
      _publishing = true;
      _gpsError = null;
    });
    await _send(initial, generation);
    if (!mounted || !_publishing || generation != _gpsGeneration) return;
    _gpsTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _acquire(generation),
    );
  }

  Future<void> _acquire(int generation) async {
    if (_acquiring || !_publishing || !_foreground) return;
    _acquiring = true;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: _gpsSettings,
      );
      await _send(position, generation);
    } on Exception catch (error) {
      if (mounted && generation == _gpsGeneration) {
        setState(() => _gpsError = 'Không lấy được vị trí: $error');
      }
    } finally {
      _acquiring = false;
    }
  }

  Future<void> _send(Position position, int generation) async {
    if (!mounted ||
        !_publishing ||
        !_foreground ||
        generation != _gpsGeneration ||
        _gpsSend != null) {
      return;
    }
    if (DateTime.now().difference(position.timestamp).abs() >
        const Duration(seconds: 30)) {
      setState(() => _gpsError = 'Đang chờ tọa độ GPS mới.');
      return;
    }
    Future<void> publish() async {
      try {
        final location = await _api.updateLocation(_id, {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
        });
        if (!mounted || generation != _gpsGeneration) return;
        setState(() {
          _locations[_userId] = location;
          _gpsError = null;
        });
      } on Exception catch (error) {
        if (mounted && generation == _gpsGeneration) {
          setState(() => _gpsError = 'Không gửi được vị trí: $error');
        }
      }
    }

    try {
      await (_gpsSend = publish());
    } finally {
      _gpsSend = null;
    }
  }

  void _cancelGps() {
    _gpsGeneration++;
    _gpsTimer?.cancel();
    _publishing = false;
  }

  Future<void> _stopGps({bool force = false}) async {
    _cancelGps();
    if (_gpsStop case final pending?) return pending;
    if (!_needsStop && !force) return;

    Future<void> stop() async {
      try {
        await _gpsStart;
      } on Exception {
        // Ask the server to stop even when the enable response was lost.
      }
      await _gpsSend;
      await _api.stopSharing(_id);
      _needsStop = false;
      if (mounted) {
        setState(() {
          _locations.remove(_userId);
          _gpsError = null;
        });
      }
    }

    try {
      await (_gpsStop = stop());
    } finally {
      _gpsStop = null;
    }
  }

  Future<void> _stopQuietly() async {
    try {
      await _stopGps();
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _gpsError = 'Chưa xác nhận dừng chia sẻ: $error');
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      unawaited(_refresh());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _foreground = false;
      unawaited(_stopQuietly());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _locationRefresh?.cancel();
    unawaited(_hubSubscription?.cancel());
    _foreground = false;
    unawaited(_stopQuietly());
    _map.dispose();
    super.dispose();
  }

  LatLng? _point(JsonObject? location) {
    if (!_active ||
        location == null ||
        location['isStale'] == true ||
        location['isSharingLocation'] != true) {
      return null;
    }
    final latitude = location['latitude'] as num?;
    final longitude = location['longitude'] as num?;
    if (latitude == null || longitude == null) return null;
    return LatLng(latitude.toDouble(), longitude.toDouble());
  }

  Widget _mapView() {
    final markers = <Marker>[];
    for (final location in _locations.values) {
      final point = _point(location);
      if (point == null) continue;
      markers.add(
        Marker(
          point: point,
          width: 128,
          height: 60,
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    location['fullName'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Icon(
                Icons.location_pin,
                size: 30,
                color: location['isOutOfRange'] == true
                    ? Colors.red
                    : location['userId'] == _userId
                    ? Colors.blue
                    : Colors.green,
              ),
            ],
          ),
        ),
      );
    }
    return SizedBox(
      height: 320,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter:
                markers.firstOrNull?.point ?? const LatLng(10.7769, 106.7009),
            initialZoom: markers.isEmpty ? 12 : 15,
            onMapReady: () => _mapReady = true,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.swr',
            ),
            MarkerLayer(markers: markers),
            const SimpleAttributionWidget(
              source: Text('© OpenStreetMap contributors'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _member(JsonObject member) {
    final userId = member['userId'];
    final location = _locations[userId];
    final point = _point(location);
    final status = switch (location?['locationStatus']) {
      'WaitingForGPS' => 'Đang chờ vị trí',
      'Stale' => 'Vị trí đã cũ',
      'LowAccuracy' => 'GPS có độ chính xác thấp',
      'OutOfRange' => 'Xa trưởng nhóm',
      'Sharing' => 'Đang chia sẻ vị trí',
      _ =>
        member['isSharingLocation'] == true && location == null
            ? 'Đang chờ vị trí'
            : 'Chưa chia sẻ vị trí',
    };
    final distance = location?['distanceFromLeader'] as num?;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.person_pin_circle),
        title: Text(
          '${member['fullName']}${userId == _userId ? ' (Bạn)' : ''}${member['role'] == 'Leader' ? ' • Trưởng nhóm' : ''}',
        ),
        subtitle: Text(
          distance == null
              ? status
              : '$status • Cách trưởng nhóm ${distance.round()} m',
        ),
        trailing: point == null
            ? null
            : IconButton(
                tooltip: 'Xem vị trí',
                icon: const Icon(Icons.my_location),
                onPressed: () {
                  if (_mapReady) _map.move(point, 16);
                },
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_group['name'] as String),
      actions: [
        IconButton(
          tooltip: 'Làm mới',
          onPressed: _busy ? null : () => _refresh(),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          for (final error in [
            _error,
            _refreshError,
            _gpsError,
          ].whereType<String>())
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${_groupStatus(_group['status'])} • ${_group['destination']}',
            ),
            subtitle: Text(
              'Mã mời: ${_group['inviteCode']} • ${_members.length}/${_group['maxMembers']} thành viên',
            ),
            trailing: IconButton(
              tooltip: 'Sao chép mã mời',
              icon: const Icon(Icons.copy),
              onPressed: () => Clipboard.setData(
                ClipboardData(text: _group['inviteCode'] as String),
              ),
            ),
          ),
          if (_group['description'] case final String description
              when description.isNotEmpty)
            Text(description),
          ExpansionTile(
            title: const Text('Lịch trình chung'),
            children: [
              for (final item in jsonObjects(_group['items']))
                ListTile(
                  title: Text(
                    'Ngày ${item['dayNumber']} • ${item['placeName']}',
                  ),
                ),
            ],
          ),
          if (_leader && (_waiting || _active))
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(_editSettings),
              icon: const Icon(Icons.settings_outlined),
              label: Text('Cài đặt nhóm • ${_group['distanceLimitMeters']} m'),
            ),
          if (_leader && _waiting)
            FilledButton(
              onPressed: _busy || _members.length < 2
                  ? null
                  : () => _run(
                      () async => _replaceGroup(await _api.startGroup(_id)),
                    ),
              child: const Text('Bắt đầu hành trình'),
            ),
          if (_leader && _waiting && _members.length < 2)
            const Text('Cần ít nhất hai thành viên để bắt đầu.'),
          if (_active) ...[
            if (!_publishing)
              FilledButton.icon(
                onPressed: _busy ? null : () => _run(_enableGps),
                icon: const Icon(Icons.my_location),
                label: const Text('Bật chia sẻ GPS'),
              ),
            if (_publishing || _serverSharing || _needsStop)
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(() => _stopGps(force: true)),
                icon: const Icon(Icons.location_off),
                label: const Text('Dừng chia sẻ GPS'),
              ),
          ],
          const SizedBox(height: 12),
          _mapView(),
          const SizedBox(height: 12),
          Text('Thành viên', style: Theme.of(context).textTheme.titleLarge),
          for (final member in _members) _member(member),
          const SizedBox(height: 12),
          Text(
            'Cảnh báo khoảng cách',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (_alerts.isEmpty) const Text('Chưa có cảnh báo.'),
          for (final alert in _alerts)
            ListTile(
              leading: Icon(
                alert['isResolved'] == true
                    ? Icons.check_circle_outline
                    : Icons.warning_amber,
              ),
              title: Text(
                '${alert['fullName']} • ${(alert['distanceMeters'] as num).round()} m',
              ),
              subtitle: Text(
                alert['isResolved'] == true
                    ? 'Đã xử lý'
                    : alert['message'] as String,
              ),
            ),
          if (_leader && _active)
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                      final group = await _api.endGroup(_id);
                      _cancelGps();
                      _needsStop = false;
                      _replaceGroup(group);
                    }),
              child: const Text('Kết thúc chuyến đi'),
            ),
          if (!_leader && (_waiting || _active))
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                      await _api.leaveGroup(_id);
                      _cancelGps();
                      _needsStop = false;
                      if (context.mounted) Navigator.pop(context);
                    }),
              child: const Text('Rời nhóm'),
            ),
        ],
      ),
    ),
  );
}

class _GroupSettings extends StatefulWidget {
  const _GroupSettings({required this.initial});

  final JsonObject initial;

  @override
  State<_GroupSettings> createState() => _GroupSettingsState();
}

class _GroupSettingsState extends State<_GroupSettings> {
  final _form = GlobalKey<FormState>();
  late final _name = _controller('name');
  late final _description = _controller('description');
  late final _maxMembers = _controller('maxMembers', '20');
  late final _distance = _controller('distanceLimitMeters', '500');

  TextEditingController _controller(String key, [String fallback = '']) =>
      TextEditingController(text: widget.initial[key]?.toString() ?? fallback);

  @override
  void dispose() {
    for (final controller in [_name, _description, _maxMembers, _distance]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.initial.containsKey('id') ? 'Cài đặt nhóm' : 'Tạo chuyến đi nhóm',
    ),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Tên nhóm'),
              validator: (value) => value!.trim().length < 2
                  ? 'Tên nhóm cần ít nhất 2 ký tự.'
                  : null,
            ),
            TextFormField(
              controller: _description,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Mô tả'),
            ),
            TextFormField(
              controller: _maxMembers,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số thành viên tối đa',
              ),
              validator: (value) {
                final number = int.tryParse(value!.trim());
                final minimum = widget.initial['memberCount'] as int? ?? 2;
                final min = minimum > 2 ? minimum : 2;
                return number == null || number < min || number > 50
                    ? 'Nhập số nguyên từ $min đến 50.'
                    : null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _distance,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Ngưỡng cảnh báo (m)',
              ),
              validator: (value) {
                final distance = double.tryParse(value!.trim());
                return distance == null ||
                        !distance.isFinite ||
                        distance < 50 ||
                        distance > 10000
                    ? 'Nhập từ 50 đến 10.000 m.'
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
            'name': _name.text.trim(),
            'description': _description.text.trim(),
            'maxMembers': int.parse(_maxMembers.text.trim()),
            'distanceLimitMeters': double.parse(_distance.text.trim()),
          });
        },
        child: const Text('Lưu'),
      ),
    ],
  );
}
