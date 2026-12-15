import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef JsonObject = Map<String, dynamic>;

List<JsonObject> jsonObjects(Object? value) =>
    (value as List).cast<JsonObject>();

class Session {
  Session(JsonObject json)
    : userId = json['userId'] as String,
      fullName = json['fullName'] as String,
      email = json['email'] as String,
      role = json['role'] as String,
      accessToken = json['accessToken'] as String;

  final String userId, fullName, email, role, accessToken;

  JsonObject toJson() => {
    'userId': userId,
    'fullName': fullName,
    'email': email,
    'role': role,
    'accessToken': accessToken,
  };
}

class ApiException implements Exception {
  const ApiException(this.message, {this.status});

  final String message;
  final int? status;

  @override
  String toString() => message;
}

class DisaApi {
  DisaApi({Uri? baseUrl, http.Client? client})
    : _baseUrl = baseUrl ?? _defaultBaseUrl(),
      _client = client ?? http.Client();

  static const _configuredUrl = String.fromEnvironment('DISA_API_URL');
  static const _hub = '/hubs/group-trip';
  static const _frameEnd = '\u001e';

  final Uri _baseUrl;
  final http.Client _client;
  Session? _session;
  VoidCallback? onSessionExpired;

  static Uri _defaultBaseUrl() {
    if (_configuredUrl.isNotEmpty) return Uri.parse(_configuredUrl);
    if (kIsWeb) return Uri.parse(Uri.base.origin);
    return Uri.parse(
      defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:5046'
          : 'http://localhost:5046',
    );
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final basePath = _baseUrl.path.replaceFirst(RegExp(r'/+$'), '');
    return _baseUrl.replace(path: '$basePath$path', queryParameters: query);
  }

  void restoreSession(Session session) => _session = session;

  void signOut() => _session = null;

  void close() => _client.close();

  void _expire(Session? session) {
    if (session == null || !identical(session, _session)) return;
    signOut();
    onSessionExpired?.call();
  }

  Future<Object?> _request(
    String method,
    String path, {
    JsonObject? body,
    bool anonymous = false,
  }) async {
    final session = anonymous ? null : _session;
    if (!anonymous && session == null) {
      throw const ApiException('Vui lòng đăng nhập lại.', status: 401);
    }

    final request = http.Request(method, _uri(path));
    request.headers['Accept'] = 'application/json';
    if (session != null) {
      request.headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiException('Máy chủ phản hồi quá chậm. Hãy thử lại.');
    } on http.ClientException {
      throw const ApiException('Không kết nối được máy chủ DISA.');
    }

    final status = response.statusCode;
    if (status == 401) _expire(session);
    final success = status >= 200 && status < 300;
    Object? data;
    if (response.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        if (success) {
          throw const ApiException('Máy chủ trả về dữ liệu không hợp lệ.');
        }
      }
    }
    if (success) return data;

    final error = data is JsonObject ? data : const <String, dynamic>{};
    final errors = error['errors'];
    final messages = errors is Map
        ? errors.values.whereType<List>().expand((values) => values).join('\n')
        : '';
    throw ApiException(
      messages.isNotEmpty
          ? messages
          : (error['message'] ??
                    error['title'] ??
                    switch (status) {
                      401 =>
                        'Thông tin đăng nhập không hợp lệ hoặc phiên đã hết hạn.',
                      403 => 'Bạn không có quyền thực hiện thao tác này.',
                      404 => 'Không tìm thấy dữ liệu.',
                      _ => 'Máy chủ trả về lỗi HTTP $status.',
                    })
                .toString(),
      status: status,
    );
  }

  Future<JsonObject> _object(
    String method,
    String path, {
    JsonObject? body,
  }) async => await _request(method, path, body: body) as JsonObject;

  Future<List<JsonObject>> _list(String path) async =>
      jsonObjects(await _request('GET', path));

  Future<Session> _authenticate(String path, JsonObject body) async {
    final result =
        await _request('POST', path, body: body, anonymous: true) as JsonObject;
    return _session = Session(result['data'] as JsonObject);
  }

  Future<Session> register(JsonObject form) =>
      _authenticate('/api/auth/register', form);

  Future<Session> registerPartner(JsonObject form) =>
      _authenticate('/api/auth/register-partner', form);

  Future<Session> login(String email, String password) =>
      _authenticate('/api/auth/login', {'email': email, 'password': password});

  Future<JsonObject> getProfile() => _object('GET', '/api/auth/me');

  Future<JsonObject> updateProfile(JsonObject profile) =>
      _object('PUT', '/api/auth/me', body: profile);

  Future<JsonObject> createItinerary(JsonObject draft) =>
      _object('POST', '/api/itineraries', body: draft);

  Future<List<JsonObject>> getItineraries() => _list('/api/itineraries');

  Future<JsonObject> getItinerary(String id) =>
      _object('GET', '/api/itineraries/$id');

  Future<JsonObject> updateItinerary(String id, JsonObject draft) =>
      _object('PUT', '/api/itineraries/$id', body: draft);

  Future<void> deleteItinerary(String id) async {
    await _request('DELETE', '/api/itineraries/$id');
  }

  Future<JsonObject> startItinerary(String id) =>
      _object('POST', '/api/itineraries/$id/start');

  Future<JsonObject> completeItinerary(String id) =>
      _object('POST', '/api/itineraries/$id/complete');

  Future<List<JsonObject>> getItineraryHistory() =>
      _list('/api/itineraries/history');

  Future<JsonObject> createGroup(JsonObject settings) =>
      _object('POST', '/api/group-trips', body: settings);

  Future<JsonObject> joinGroup(String code) =>
      _object('POST', '/api/group-trips/join', body: {'inviteCode': code});

  Future<List<JsonObject>> getMyGroups() => _list('/api/group-trips/my-groups');

  Future<JsonObject> getGroup(String id) =>
      _object('GET', '/api/group-trips/$id');

  Future<List<JsonObject>> getMembers(String id) =>
      _list('/api/group-trips/$id/members');

  Future<JsonObject> startGroup(String id) =>
      _object('POST', '/api/group-trips/$id/start');

  Future<JsonObject> endGroup(String id) =>
      _object('POST', '/api/group-trips/$id/end');

  Future<void> leaveGroup(String id) async {
    await _request('POST', '/api/group-trips/$id/leave');
  }

  Future<JsonObject> updateGroupSettings(String id, JsonObject settings) =>
      _object('PUT', '/api/group-trips/$id/settings', body: settings);

  Future<void> startSharing(String id) async {
    await _request('POST', '/api/group-trips/$id/location/start');
  }

  Future<JsonObject> updateLocation(String id, JsonObject coordinates) =>
      _object('POST', '/api/group-trips/$id/location', body: coordinates);

  Future<List<JsonObject>> getLocations(String id) =>
      _list('/api/group-trips/$id/locations');

  Future<void> stopSharing(String id) async {
    await _request('POST', '/api/group-trips/$id/location/stop');
  }

  Future<List<JsonObject>> getAlerts(String id) =>
      _list('/api/group-trips/$id/alerts');

  // Partner Places
  Future<List<JsonObject>> getPartnerPlaces() => _list('/api/partner/places');

  Future<JsonObject> createPartnerPlace(JsonObject place) =>
      _object('POST', '/api/partner/places', body: place);

  Future<JsonObject> updatePartnerPlace(String id, JsonObject place) =>
      _object('PUT', '/api/partner/places/$id', body: place);

  Future<void> deletePartnerPlace(String id) async {
    await _request('DELETE', '/api/partner/places/$id');
  }

  Future<JsonObject> submitPartnerPlace(String id) =>
      _object('POST', '/api/partner/places/$id/submit');

  // Partner Vouchers
  Future<List<JsonObject>> getPartnerVouchers() =>
      _list('/api/partner/vouchers');

  Future<JsonObject> createPartnerVoucher(JsonObject voucher) =>
      _object('POST', '/api/partner/vouchers', body: voucher);

  Future<JsonObject> updatePartnerVoucher(String id, JsonObject voucher) =>
      _object('PUT', '/api/partner/vouchers/$id', body: voucher);

  Future<void> deletePartnerVoucher(String id) async {
    await _request('DELETE', '/api/partner/vouchers/$id');
  }

  Future<JsonObject> submitPartnerVoucher(String id) =>
      _object('POST', '/api/partner/vouchers/$id/submit');

  Future<JsonObject> confirmVoucherUsage(String redemptionCode) => _object(
    'POST',
    '/api/partner/vouchers/confirm',
    body: {'redemptionCode': redemptionCode},
  );

  Future<JsonObject> getPartnerVoucherUsage() =>
      _object('GET', '/api/partner/vouchers/usage');

  // Partner Moderation
  Future<List<JsonObject>> getPartnerModeration() =>
      _list('/api/partner/moderation');

  Future<JsonObject> createPartnerModeration(String title, String content) =>
      _object(
        'POST',
        '/api/partner/moderation',
        body: {'title': title, 'content': content},
      );

  // Traveler Vouchers
  Future<List<JsonObject>> getAvailableVouchers() => _list('/api/vouchers');

  Future<JsonObject> redeemVoucher(String id, {String? itineraryId}) => _object(
    'POST',
    '/api/vouchers/$id/redeem',
    body: {'itineraryId': itineraryId},
  );

  Future<List<JsonObject>> getMyVouchers() => _list('/api/vouchers/my');

  Future<JsonObject> attachVoucherToItinerary(
    String id,
    String? itineraryId,
  ) => _object(
    'PUT',
    '/api/vouchers/my/$id/attach-itinerary',
    body: {'itineraryId': itineraryId},
  );

  Future<List<JsonObject>> getItineraryVouchers(String id) =>
      _list('/api/vouchers/itinerary/$id');

  // Public Places
  Future<List<JsonObject>> getPublicPlaces() => _list('/api/places');

  // Manager & Admin Moderation
  Future<List<JsonObject>> getModerationRequests() => _list('/api/moderation');

  Future<JsonObject> reviewModerationRequest(
    String id, {
    required bool approved,
    String? note,
  }) => _object(
    'POST',
    '/api/moderation/$id/review',
    body: {'approved': approved, 'reviewerNote': note},
  );

  Future<List<JsonObject>> getModerationPartners() =>
      _list('/api/moderation/partners');

  Future<JsonObject> reviewPartner(
    String id, {
    required bool approved,
    String? note,
  }) => _object(
    'POST',
    '/api/moderation/partners/$id/review',
    body: {'approved': approved, 'reviewerNote': note},
  );

  Stream<void> watchLocations(String groupId) {
    final session = _session;
    if (session == null) return const Stream.empty();

    final client = http.Client();
    final headers = {'Authorization': 'Bearer ${session.accessToken}'};
    final cancel = Completer<void>();
    final stream = StreamController<void>();

    Future<http.Response> check(Future<http.Response> pending) async {
      final response = await pending;
      if (response.statusCode == 401) _expire(session);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException('Kết nối cập nhật vị trí bị gián đoạn.');
      }
      return response;
    }

    Future<void> connect() async {
      while (!cancel.isCompleted && identical(_session, session)) {
        Uri? connection;
        try {
          final negotiation = await check(
            client.post(
              _uri('$_hub/negotiate', {'negotiateVersion': '1'}),
              headers: headers,
            ),
          ).timeout(const Duration(seconds: 10));
          final result = jsonDecode(negotiation.body) as JsonObject;
          connection = _uri(_hub, {'id': result['connectionToken'] as String});

          Future<http.Response> poll() => check(
            client.get(
              connection!.replace(
                queryParameters: {
                  ...connection.queryParameters,
                  '_': '${DateTime.now().microsecondsSinceEpoch}',
                },
              ),
              headers: headers,
            ),
          );

          // The first poll opens the transport before the hub handshake.
          await poll().timeout(const Duration(seconds: 10));
          await check(
            client.post(
              connection,
              headers: {
                ...headers,
                'Content-Type': 'text/plain; charset=UTF-8',
              },
              body: '{"protocol":"json","version":1}$_frameEnd',
            ),
          ).timeout(const Duration(seconds: 10));

          var handshaking = true;
          var frames = '';
          while (!cancel.isCompleted && identical(_session, session)) {
            final response = await poll().timeout(const Duration(seconds: 110));
            if (response.statusCode == 204) break;
            final records = '$frames${utf8.decode(response.bodyBytes)}'.split(
              _frameEnd,
            );
            frames = records.removeLast();
            for (final record in records) {
              final message = jsonDecode(record) as JsonObject;
              if (handshaking) {
                if (message.containsKey('error')) throw const FormatException();
                handshaking = false;
                continue;
              }
              if (message['type'] == 7) throw const FormatException();
              if (message['type'] != 1 ||
                  message['target'] != 'LocationChanged') {
                continue;
              }
              final arguments = jsonObjects(message['arguments']);
              if (!cancel.isCompleted &&
                  arguments.isNotEmpty &&
                  arguments.first['groupId'] == groupId) {
                stream.add(null);
              }
            }
          }
        } on Exception {
          // Group details continue to refresh over REST while the hub reconnects.
        } on TypeError {
          // An unexpected handshake response is retried with a fresh connection.
        } finally {
          if (connection != null) {
            try {
              await _client
                  .delete(connection, headers: headers)
                  .timeout(const Duration(seconds: 3));
            } on Exception {
              // The server can already have closed the connection.
            }
          }
        }
        await Future.any([
          cancel.future,
          Future<void>.delayed(const Duration(seconds: 5)),
        ]);
      }
      client.close();
      unawaited(stream.close());
    }

    stream.onListen = () => unawaited(connect());
    stream.onCancel = () {
      if (cancel.isCompleted) return;
      cancel.complete();
      client.close();
    };
    return stream.stream;
  }
}
