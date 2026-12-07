import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sarang_webapp/src/api/local_api.dart';
import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('two-device offline conflict: detection + resolution', () async {
    // Shared "server" state simulating Odoo/Worker record versioning.
    var version = 1;
    final conflicts = <Map<String, dynamic>>[];
    var conflictSeq = 0;

    Future<http.Response> handler(http.Request request) async {
      final path = request.url.path;
      if (request.method == 'POST' && path == '/api/records') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final expected = body['expected_version'];
        if (expected != null && expected != version) {
          // Conflict: store snapshot, return 409.
          conflictSeq += 1;
          conflicts.add({
            'id': 'conflict-$conflictSeq',
            'record_id': body['id'] ?? 'r1',
            'collection': body['collection'],
            'local': body['data'],
            'remote': {'name': 'remote-v$version'},
            'created_at': 1000 + conflictSeq,
            'status': 'open',
          });
          return http.Response(
            jsonEncode({
              'code': 'conflict',
              'detail': 'version mismatch',
              'current': {'version': version, 'data': {'name': 'remote-v$version'}},
            }),
            409,
          );
        }
        version += 1;
        return http.Response(
          jsonEncode({
            'record': {
              'id': body['id'] ?? 'r1',
              'collection': body['collection'],
              'data': body['data'],
              'version': version,
            },
          }),
          200,
        );
      }
      if (request.method == 'GET' && path == '/api/conflicts') {
        return http.Response(jsonEncode({'items': conflicts.where((c) => c['status'] == 'open').toList()}), 200);
      }
      if (request.method == 'POST' && path == '/api/conflicts') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final id = body['id'];
        final resolution = body['resolution'];
        for (final c in conflicts) {
          if (c['id'] == id) {
            c['status'] = 'resolved';
            c['resolution'] = resolution;
          }
        }
        return http.Response(jsonEncode({'ok': true, 'id': id, 'resolution': resolution}), 200);
      }
      if (request.method == 'POST' && path == '/api/sync') {
        return http.Response(jsonEncode({'pushed': 0, 'pulled': 0, 'conflicts': conflicts.length}), 200);
      }
      return http.Response(jsonEncode({'error': 'not found'}), 404);
    }

    final clientA = MockClient(handler);
    final clientB = MockClient(handler);
    final apiA = LocalApi(baseUrl: 'http://example.test', httpClient: clientA);
    final apiB = LocalApi(baseUrl: 'http://example.test', httpClient: clientB);

    // Both devices read version 1 initially.
    // Device A writes (expected 1) -> succeeds, version becomes 2.
    final recA = await apiA.save(id: 'r1', collection: 'aktivitas', data: {'name': 'A-edit'}, expectedVersion: 1, mutationId: 'm-a');
    expect(recA.version, 2);
    expect(version, 2);

    // Device B writes (expected 1) -> conflict 409.
    Object? caught;
    try {
      await apiB.save(id: 'r1', collection: 'aktivitas', data: {'name': 'B-edit'}, expectedVersion: 1, mutationId: 'm-b');
    } catch (e) {
      caught = e;
    }
    expect(caught, isA<ApiProblem>());
    expect((caught as ApiProblem).status, 409);

    // Conflict listed.
    final openConflicts = await apiB.conflicts();
    expect(openConflicts, isNotEmpty);
    expect(openConflicts.first.id, 'conflict-1');

    // Resolve as remote (keep server version).
    await apiB.resolveConflict(openConflicts.first.id, 'remote');
    final remaining = await apiB.conflicts();
    expect(remaining, isEmpty);

    apiA.close();
    apiB.close();
  });
}
