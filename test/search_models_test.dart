import 'package:flutter_test/flutter_test.dart';

import 'package:trip_trove/features/search/domain/destination.dart';

void main() {
  test('Destination.fromMap parses geo and ratings', () {
    final d = Destination.fromMap('id-1', {
      'name': 'Test',
      'country': 'X',
      'description': 'D',
      'imageUrl': 'U',
      'popularity': 1,
      'tags': ['t1'],
      'categoryId': 'c1',
      'geo': {'lat': 10.5, 'lng': 20.25},
      'ratingAvg': 4.2,
      'ratingCount': 7,
    });

    expect(d.id, 'id-1');
    expect(d.categoryId, 'c1');
    expect(d.geoLat, 10.5);
    expect(d.geoLng, 20.25);
    expect(d.ratingAvg, 4.2);
    expect(d.ratingCount, 7);
  });

  test('Destination.toMap includes geo only when complete', () {
    final d1 = Destination(
      id: 'id',
      name: 'N',
      country: 'C',
      description: 'D',
      imageUrl: '',
      popularity: 0,
      tags: const [],
      geoLat: 1,
      geoLng: 2,
    );
    final m1 = d1.toMap();
    expect(m1['geo'], isNotNull);

    final d2 = Destination(
      id: 'id',
      name: 'N',
      country: 'C',
      description: 'D',
      imageUrl: '',
      popularity: 0,
      tags: const [],
      geoLat: 1,
      geoLng: null,
    );
    final m2 = d2.toMap();
    expect(m2.containsKey('geo'), isFalse);
  });
}
