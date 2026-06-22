import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/providers.dart';
import 'data/food_repository.dart';

final foodRepositoryProvider = Provider<FoodRepository>((ref) {
  return FoodRepository(firestore: ref.watch(firestoreProvider));
});
