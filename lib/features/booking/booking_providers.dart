import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/providers.dart';
import 'data/booking_repository.dart';
import 'data/cab_request_repository.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(firestore: ref.watch(firestoreProvider));
});

final cabRequestRepositoryProvider = Provider<CabRequestRepository>((ref) {
  return CabRequestRepository(firestore: ref.watch(firestoreProvider));
});
