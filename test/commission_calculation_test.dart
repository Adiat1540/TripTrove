import 'package:flutter_test/flutter_test.dart';

import 'package:trip_trove/features/booking/data/cab_request_repository.dart';

void main() {
  test('commissionForFare calculates 15% using integer rounding down', () {
    expect(CabRequestRepository.commissionForFare(0), 0);
    expect(CabRequestRepository.commissionForFare(1), 0);
    expect(CabRequestRepository.commissionForFare(10), 1);
    expect(CabRequestRepository.commissionForFare(99), 14);
    expect(CabRequestRepository.commissionForFare(100), 15);
    expect(CabRequestRepository.commissionForFare(101), 15);
    expect(CabRequestRepository.commissionForFare(-50), 0);
  });
}

