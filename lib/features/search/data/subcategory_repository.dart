import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/subcategory.dart';

class SubcategoryRepository {
  SubcategoryRepository({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _subcategories(String categoryId) {
    return _firestore
        .collection('categories')
        .doc(categoryId)
        .collection('subcategories');
  }

  Future<List<Subcategory>> fetchForCategory(String categoryId) async {
    final snapshot =
        await _subcategories(categoryId).orderBy('sortOrder').get();
    return snapshot.docs
        .map((d) => Subcategory.fromMap(d.id, d.data()))
        .toList(growable: false);
  }
}
