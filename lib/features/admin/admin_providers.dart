import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/providers.dart';
import 'data/admin_profit_repository.dart';
import 'data/admin_user_repository.dart';

final adminUserRepositoryProvider = Provider<AdminUserRepository>((ref) {
  return AdminUserRepository(firestore: ref.watch(firestoreProvider));
});

final adminProfitRepositoryProvider = Provider<AdminProfitRepository>((ref) {
  return AdminProfitRepository(firestore: ref.watch(firestoreProvider));
});
