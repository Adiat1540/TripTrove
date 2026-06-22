import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/providers.dart';
import 'data/profile_repository.dart';
import 'data/rider_request_repository.dart';
import 'data/saved_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(
    firestore: ref.watch(firestoreProvider),
    storage: ref.watch(firebaseStorageProvider),
  );
});

final savedRepositoryProvider = Provider<SavedRepository>((ref) {
  return SavedRepository(firestore: ref.watch(firestoreProvider));
});

final riderRequestRepositoryProvider = Provider<RiderRequestRepository>((ref) {
  return RiderRequestRepository(firestore: ref.watch(firestoreProvider));
});

final riderRequestForUserProvider = StreamProvider<RiderRequest?>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  if (user == null) {
    return const Stream<RiderRequest?>.empty();
  }
  return ref.watch(riderRequestRepositoryProvider).watchLatestForUser(user.uid);
});
