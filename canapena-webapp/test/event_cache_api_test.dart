import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sarang_webapp/src/api/local_api.dart';
import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('records(sarang_event) reads D1 cache items', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/records');
      expect(request.url.queryParameters['collection'], 'sarang_event');
      return http.Response(jsonEncode({'items': [
        {'id': 'r1', 'odoo_id': 3, 'data': {'seq': 1, 'type': 'mission.created', 'subject': 'Test'}}
      ]}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.records('sarang_event');
    expect(items.length, 1);
    expect(items.first.data['type'], 'mission.created');
  });

  test('records throws ApiProblem on failure', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'detail': 'gagal'}), 500);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    expect(() => api.records('sarang_event'), throwsA(isA<ApiProblem>()));
  });

  test('records(sarang_event) handles empty state', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'items': []}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.records('sarang_event');
    expect(items, isEmpty);
  });
}