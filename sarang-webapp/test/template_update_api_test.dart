import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sarang_webapp/src/api/local_api.dart';
import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('updateProjectTemplate sends complete payload via PUT', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    api.token = 'token-123';
    await api.updateProjectTemplate('42', name: 'Tpl', description: 'Desc', tasks: [
      {'name': 'Task A', 'allocated_hours': 2.5, 'date_deadline': '2026-01-01'}
    ], milestones: [
      {'name': 'M1', 'deadline': '2026-02-02', 'sequence': 1}
    ], rab: [
      {'name': 'RAB 1', 'planned_amount': 1000}
    ]);

    expect(captured.method, 'PUT');
    expect(captured.url.path, '/api/sarang/project-templates/42/update');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['name'], 'Tpl');
    expect(body['description'], 'Desc');
    expect((body['tasks'] as List).length, 1);
    expect((body['milestones'] as List).length, 1);
    expect((body['rab'] as List).length, 1);
  });

  test('updateProjectTemplate throws ApiProblem on failure', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'detail': 'gagal'}), 400);
    });
    final api = LocalApi(baseUrl: 'http://example.test', httpClient: client);
    expect(
      () => api.updateProjectTemplate('42', name: 'Tpl'),
      throwsA(isA<ApiProblem>()),
    );
  });
}