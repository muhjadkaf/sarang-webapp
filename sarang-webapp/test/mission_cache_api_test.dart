import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sarang_webapp/src/api/local_api.dart';
import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('records(misi) reads D1 cache items', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/records');
      expect(request.url.queryParameters['collection'], 'misi');
      return http.Response(jsonEncode({'items': [
        {'id': 'r1', 'odoo_id': 5, 'data': {'title': 'Misi A', 'state': 'proposed'}}
      ]}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.records('misi');
    expect(items.length, 1);
    expect(items.first.data['title'], 'Misi A');
  });

  test('sync triggers backend sync', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/sync');
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    await api.sync();
  });

  test('records throws ApiProblem on failure', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'detail': 'gagal'}), 500);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    expect(() => api.records('misi'), throwsA(isA<ApiProblem>()));
  });
}