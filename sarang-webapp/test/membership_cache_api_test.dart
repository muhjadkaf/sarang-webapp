import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sarang_webapp/src/api/local_api.dart';
import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('records(sarang_membership) reads D1 cache items', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/records');
      expect(request.url.queryParameters['collection'], 'sarang_membership');
      return http.Response(jsonEncode({'items': [
        {'id': 'r1', 'odoo_id': 7, 'data': {'employee_id': 3, 'status': 'pending'}}
      ]}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.records('sarang_membership');
    expect(items.length, 1);
    expect(items.first.odooId, 7);
  });

  test('records throws ApiProblem on failure', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'detail': 'gagal'}), 500);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    expect(() => api.records('sarang_membership'), throwsA(isA<ApiProblem>()));
  });

  test('records(sarang_membership) handles empty state', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'items': []}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.records('sarang_membership');
    expect(items, isEmpty);
  });

  test('sync succeeds', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/sync');
      return http.Response(jsonEncode({'pushed': 0, 'pulled': 0, 'message': null}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final report = await api.sync();
    expect(report.pushed, 0);
  });

}
