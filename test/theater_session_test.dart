import 'package:flutter_test/flutter_test.dart';

import 'package:sarang_webapp/src/api/models.dart';

void main() {
  test('TheaterLiveSession parses worker payload', () {
    final session = TheaterLiveSession.fromJson({
      'id': 'ts_1',
      'channel': 'live',
      'state': 'live',
      'hostStatus': 'online',
      'currentProduct': {'id': 42, 'name': 'Marbella EDP'},
      'giftCount': 3,
      'diamondCount': 12,
      'odooId': 7,
    });
    expect(session.id, 'ts_1');
    expect(session.isActive, isTrue);
    expect(session.currentProduct?['name'], 'Marbella EDP');
    expect(session.giftCount, 3);
    expect(session.diamondCount, 12);
    expect(session.odooId, 7);
  });
}
