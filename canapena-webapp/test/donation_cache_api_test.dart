import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sarang_webapp/src/api/local_api.dart';
import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('records(donasi) reads D1 cache items', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/records');
      expect(request.url.queryParameters['collection'], 'donasi');
      return http.Response(jsonEncode({'items': [
        {'id': 'r1', 'odoo_id': 2, 'data': {'name': 'DN-001', 'state': 'submitted', 'amount': 1000}}
      ]}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.records('donasi');
    expect(items.length, 1);
    expect(items.first.data['name'], 'DN-001');
  });

  test('records throws ApiProblem on failure', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'detail': 'gagal'}), 500);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    expect(() => api.records('donasi'), throwsA(isA<ApiProblem>()));
  });

  test('records(donasi) handles empty state', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'items': []}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.records('donasi');
    expect(items, isEmpty);
  });

  test('sarangDonationSummary parses items', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/sarang/donations/summary');
      return http.Response(jsonEncode({'items': [
        {'project_id': 1, 'project_name': 'P1', 'total': 1000, 'count': 1}
      ]}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final items = await api.sarangDonationSummary();
    expect(items.length, 1);
    expect(items.first['total'], 1000);
  });


  test('sarangDonationReconcile parses result', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/sarang/donations/reconcile');
      return http.Response(jsonEncode({'ok': true, 'updated': 1}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    final res = await api.sarangDonationReconcile();
    expect(res['ok'], true);
  });

}
