import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swr/disa_api.dart';

const _id = '11111111-2222-3333-4444-555555555555';
const _auth = {
  'data': {
    'userId': _id,
    'fullName': 'Traveler',
    'email': 'traveler@example.test',
    'role': 'Traveler',
    'accessToken': 'test-token',
  },
};

http.Response _json(Object data, [int code = 200]) => http.Response(
  jsonEncode(data),
  code,
  headers: {'Content-Type': 'application/json'},
);

List<String> _backendRoutes() {
  final controllers = Directory('../../DISA.Backend/Controllers');
  final routes = <String>[];
  for (final file in controllers.listSync().whereType<File>()) {
    final source = file.readAsStringSync();
    final prefix = RegExp(
      r'\[Route\("([^"]+)"\)\]',
    ).firstMatch(source)!.group(1);
    final actions = RegExp(r'\[Http(Get|Post|Put|Delete)(?:\("([^"]+)"\))?\]');
    for (final action in actions.allMatches(source)) {
      final suffix = action.group(2);
      final path = suffix == null ? '/$prefix' : '/$prefix/$suffix';
      routes.add(
        '${action.group(1)!.toUpperCase()} ${path.replaceAll('{id:guid}', _id)}',
      );
    }
  }
  return routes;
}

void main() {
  test('Every controller route has one matching Flutter API call', () async {
    final requests = <String>[];
    final bodies = <String, Object?>{};
    final api = DisaApi(
      baseUrl: Uri.parse('https://disa.example.test/'),
      client: MockClient((request) async {
        final path = request.url.path;
        final route = '${request.method} $path';
        requests.add(route);
        if (request.body.isNotEmpty) bodies[route] = jsonDecode(request.body);

        if (path == '/api/auth/register' || path == '/api/auth/login') {
          expect(request.headers['Authorization'], isNull);
          return _json(_auth, path.endsWith('register') ? 201 : 200);
        }
        expect(request.headers['Authorization'], 'Bearer test-token');
        if (request.method == 'DELETE') return http.Response('', 204);
        if (request.method == 'GET' &&
            (path == '/api/itineraries' ||
                RegExp(
                  r'/(history|my-groups|members|locations|alerts)$',
                ).hasMatch(path))) {
          return _json([]);
        }
        return _json(
          {'id': _id},
          request.method == 'POST' &&
                  (path == '/api/itineraries' || path == '/api/group-trips')
              ? 201
              : 200,
        );
      }),
    );
    addTearDown(api.close);

    const registration = {
      'fullName': 'Traveler',
      'email': 'traveler@example.test',
      'password': 'password',
      'confirmPassword': 'password',
    };
    const draft = {
      'title': 'Lịch trình',
      'destination': 'Đà Nẵng',
      'startDate': '2026-12-11',
      'endDate': '2026-12-12',
      'budget': 0,
      'travelType': 'Individual',
      'items': [],
    };
    const settings = {
      'name': 'Nhóm đi Đà Nẵng',
      'maxMembers': 10,
      'distanceLimitMeters': 300,
    };
    const coordinates = {
      'latitude': 16.05,
      'longitude': 108.2,
      'accuracy': 5.0,
    };

    expect((await api.register(registration)).userId, _id);
    await api.login('traveler@example.test', 'password');
    await api.getProfile();
    await api.createItinerary(draft);
    await api.getItineraries();
    await api.getItinerary(_id);
    await api.updateItinerary(_id, draft);
    await api.deleteItinerary(_id);
    await api.startItinerary(_id);
    await api.completeItinerary(_id);
    await api.getItineraryHistory();
    await api.createGroup({...settings, 'itineraryId': _id});
    await api.joinGroup('123456789ABC');
    await api.getMyGroups();
    await api.getGroup(_id);
    await api.getMembers(_id);
    await api.startGroup(_id);
    await api.endGroup(_id);
    await api.leaveGroup(_id);
    await api.updateGroupSettings(_id, settings);
    await api.startSharing(_id);
    await api.updateLocation(_id, coordinates);
    await api.getLocations(_id);
    await api.stopSharing(_id);
    await api.getAlerts(_id);

    expect(requests, unorderedEquals(_backendRoutes()));
    expect(bodies, {
      'POST /api/auth/register': registration,
      'POST /api/auth/login': {
        'email': 'traveler@example.test',
        'password': 'password',
      },
      'POST /api/itineraries': draft,
      'PUT /api/itineraries/$_id': draft,
      'POST /api/group-trips': {...settings, 'itineraryId': _id},
      'POST /api/group-trips/join': {'inviteCode': '123456789ABC'},
      'PUT /api/group-trips/$_id/settings': settings,
      'POST /api/group-trips/$_id/location': coordinates,
    });
  });

  test(
    'Validation errors are shown and a rejected session expires once',
    () async {
      var requests = 0;
      var expired = 0;
      final api = DisaApi(
        baseUrl: Uri.parse('https://disa.example.test'),
        client: MockClient((request) async {
          requests++;
          return switch (request.url.path) {
            '/api/auth/register' => _json({
              'errors': {
                'Email': ['Invalid email.'],
              },
            }, 400),
            '/api/auth/login' => _json(_auth),
            _ => http.Response('', 401),
          };
        }),
      )..onSessionExpired = () => expired++;
      addTearDown(api.close);
      await expectLater(
        api.register({}),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            'Invalid email.',
          ),
        ),
      );
      await api.login('traveler@example.test', 'password');
      final unauthorized = throwsA(
        isA<ApiException>().having((error) => error.status, 'status', 401),
      );
      await expectLater(api.getProfile(), unauthorized);
      await expectLater(api.getItineraries(), unauthorized);
      expect(expired, 1);
      expect(requests, 3);
    },
  );

  test(
    'SignalR negotiates with JWT and emits updates for the open group',
    () async {
      const frameEnd = '\u001e';
      final disconnected = Completer<void>();
      final selected = Completer<void>();
      var polls = 0;
      var handshakes = 0;
      var selectedUpdates = 0;

      await http.runWithClient(
        () async {
          final api = DisaApi(baseUrl: Uri.parse('https://disa.example.test'));
          addTearDown(api.close);
          await api.login('traveler@example.test', 'password');
          final subscription = api.watchLocations(_id).listen((_) {
            selectedUpdates++;
            if (!selected.isCompleted) selected.complete();
          });
          try {
            await selected.future.timeout(const Duration(seconds: 3));
            expect(selectedUpdates, 1);
            expect(handshakes, 1);
          } finally {
            await subscription.cancel();
          }
          await disconnected.future.timeout(const Duration(seconds: 3));
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/auth/login') return _json(_auth);
          expect(request.headers['Authorization'], 'Bearer test-token');
          expect(request.url.queryParameters['access_token'], isNull);
          if (request.url.path == '/hubs/group-trip/negotiate') {
            expect(request.method, 'POST');
            expect(request.url.queryParameters['negotiateVersion'], '1');
            return _json({'connectionToken': 'connection-token'});
          }
          expect(request.url.path, '/hubs/group-trip');
          expect(request.url.queryParameters['id'], 'connection-token');
          switch (request.method) {
            case 'GET':
              polls++;
              if (polls == 1) return http.Response('', 200);
              if (polls > 2) return http.Response('', 204);
              String event(String id) => jsonEncode({
                'type': 1,
                'target': 'LocationChanged',
                'arguments': [
                  {'groupId': id},
                ],
              });
              return http.Response(
                '{}$frameEnd${event('another-group')}$frameEnd${event(_id)}$frameEnd',
                200,
              );
            case 'POST':
              expect(polls, 1);
              expect(request.body, '{"protocol":"json","version":1}$frameEnd');
              handshakes++;
              return http.Response('', 200);
            case 'DELETE':
              disconnected.complete();
              return http.Response('', 202);
            default:
              fail('Unexpected method ${request.method}');
          }
        }),
      );
    },
  );
}
