import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../domain/food.dart';

class FoodRepository {
  FoodRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _foods => _firestore.collection('foods');

  Future<FirestorePage<Food>> fetchPopular({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _foods.orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs.map((d) => Food.fromMap(d.id, d.data())).toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<List<Food>> fetchByIds(List<String> ids) async {
    final unique = ids.where((e) => e.trim().isNotEmpty).toSet().toList(growable: false);
    if (unique.isEmpty) return const [];

    final chunks = <List<String>>[];
    for (var i = 0; i < unique.length; i += 10) {
      chunks.add(unique.sublist(i, (i + 10).clamp(0, unique.length)));
    }

    final results = <Food>[];
    for (final c in chunks) {
      final snap = await _foods.where(FieldPath.documentId, whereIn: c).get();
      results.addAll(snap.docs.map((d) => Food.fromMap(d.id, d.data())));
    }

    return results;
  }

  Future<String> create(Food food) async {
    final doc = _foods.doc();
    await doc.set(
      {
        ...food.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    return doc.id;
  }

  Future<void> update(Food food) async {
    await _foods.doc(food.id).set(
      {
        ...food.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> delete(String id) async {
    await _foods.doc(id).delete();
  }
}
