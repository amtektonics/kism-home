import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kism_home/petdb/client.dart';
import 'package:kism_home/petdb/errors.dart';

void main() {
  test('login stores token from JSON', () async {
    final client = PetDbClient(
      baseUrl: 'http://petdb.test',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/auth/login');
        expect(jsonDecode(request.body), {
          'username': 'alice',
          'password': 'correct horse battery',
        });
        return http.Response(
          jsonEncode({
            'token': 'tok-1',
            'expires_at': '2026-12-24T19:32:00.123456Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final result = await client.login('alice', 'correct horse battery');
    expect(result.token, 'tok-1');
    expect(client.token, 'tok-1');
  });

  test('queryAll pages until a short page', () async {
    var calls = 0;
    final client = PetDbClient(
      baseUrl: 'http://petdb.test',
      httpClient: MockClient((request) async {
        calls += 1;
        expect(request.headers['Authorization'], 'Bearer tok');
        final offset = int.parse(request.url.queryParameters['offset']!);
        final limit = int.parse(request.url.queryParameters['limit']!);
        expect(limit, 2);
        final rows = offset == 0
            ? [
                {'id': 1},
                {'id': 2},
              ]
            : [
                {'id': 3},
              ];
        return http.Response(
          jsonEncode({'rows': rows}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    )..token = 'tok';

    final rows = await client.queryAll('open_tasks', pageSize: 2);
    expect(rows.map((row) => row['id']), [1, 2, 3]);
    expect(calls, 2);
  });

  test('function calls send every argument, including null', () async {
    late Map<String, dynamic> body;
    final client = PetDbClient(
      baseUrl: 'http://petdb.test',
      httpClient: MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'rows': [
              {'id': 17},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    )..token = 'tok';

    await client.callFunction('create_task', {
      'p_name': 'Filter',
      'p_notes': null,
      'p_due_at': '2026-12-23T19:32:00Z',
      'p_is_repeat': true,
      'p_interval_days': 365,
    });

    expect(body['args'], {
      'p_name': 'Filter',
      'p_notes': null,
      'p_due_at': '2026-12-23T19:32:00Z',
      'p_is_repeat': true,
      'p_interval_days': 365,
    });
  });

  test('401 logs in again and retries once', () async {
    var logins = 0;
    var queries = 0;
    late PetDbClient client;
    client = PetDbClient(
      baseUrl: 'http://petdb.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/auth/login') {
          logins += 1;
          return http.Response(
            jsonEncode({
              'token': 'tok-2',
              'expires_at': '2026-12-24T19:32:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        queries += 1;
        if (request.headers['Authorization'] == 'Bearer stale') {
          return http.Response(
            jsonEncode({'error': 'invalid or expired token'}),
            401,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({
            'rows': [
              {'id': 1},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    )
      ..token = 'stale'
      ..reauthenticate = () async {
        await client.login('alice', 'password12');
      };

    final rows = await client.query('open_tasks');
    expect(rows.single['id'], 1);
    expect(logins, 1);
    expect(queries, 2);
    expect(client.token, 'tok-2');
  });

  test('plain-text router errors are surfaced', () async {
    final client = PetDbClient(
      baseUrl: 'http://petdb.test',
      httpClient: MockClient((request) async {
        return http.Response('404 page not found', 404);
      }),
    )..token = 'tok';

    expect(
      client.query('missing'),
      throwsA(
        isA<PetDbException>()
            .having((error) => error.status, 'status', 404)
            .having((error) => error.message, 'message', '404 page not found'),
      ),
    );
  });

  test('login does not retry a 401', () async {
    var calls = 0;
    final client = PetDbClient(
      baseUrl: 'http://petdb.test',
      httpClient: MockClient((request) async {
        calls += 1;
        return http.Response(
          jsonEncode({'error': 'invalid username or password'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await expectLater(
      client.login('alice', 'wrong-password'),
      throwsA(isA<PetDbAuthException>()),
    );
    expect(calls, 1);
  });
}
