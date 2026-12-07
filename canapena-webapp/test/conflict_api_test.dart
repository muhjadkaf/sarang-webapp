import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sarang_webapp/src/api/local_api.dart';
import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('conflicts() reads open conflicts', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/conflicts');
      expect(request.method, 'GET');
      return http.Response(jsonEncode({
        'items': [
          {
            'id': 'c1',
            'record_id': 'r1',
            'collection': 'aktivitas',
            'local': {'name': 'Lokal'},
            'remote': {'name': 'Remote'},
            'created_at': 12345,
          },
        ],
      }), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.conflicts();
    expect(items.length, 1);
    expect(items.first.id, 'c1');
    expect(items.first.recordId, 'r1');
    expect(items.first.collection, 'aktivitas');
    expect(items.first.local['name'], 'Lokal');
    expect(items.first.remote['name'], 'Remote');
  });

  test('conflicts() handles empty', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'items': []}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.conflicts();
    expect(items, isEmpty);
  });

  test('resolveConflict() posts resolution', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/conflicts');
      expect(request.method, 'POST');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['id'], 'c1');
      expect(body['resolution'], 'local');
      return http.Response(jsonEncode({'ok': true, 'id': 'c1', 'resolution': 'local'}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    await api.resolveConflict('c1', 'local');
  });

  test('resolveConflict() throws on 404', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'detail': 'not found', 'code': 'not_found'}), 404);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    expect(() => api.resolveConflict('nope', 'remote'), throwsA(isA<ApiProblem>()));
  });
}
