import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/providers.dart';
import 'data/category_repository.dart';
import 'data/destination_repository.dart';
import 'data/review_repository.dart';
import 'data/subcategory_repository.dart';

final destinationRepositoryProvider = Provider<DestinationRepository>((ref) {
  return DestinationRepository(firestore: ref.watch(firestoreProvider));
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(firestore: ref.watch(firestoreProvider));
});

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(firestore: ref.watch(firestoreProvider));
});

final subcategoryRepositoryProvider = Provider<SubcategoryRepository>((ref) {
  return SubcategoryRepository(firestore: ref.watch(firestoreProvider));
});
