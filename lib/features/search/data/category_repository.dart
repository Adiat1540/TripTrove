import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/category.dart';

class CategoryRepository {
  CategoryRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _categories => _firestore.collection('categories');

  Future<void> ensureDefaultDestinationCategories() async {
    final batch = _firestore.batch();

    final now = FieldValue.serverTimestamp();

    final defaults = <({String id, String name, String icon, int sortOrder})>[
      (id: 'forest', name: 'Forest', icon: 'forest', sortOrder: 1),
      (id: 'beach', name: 'Beach', icon: 'beach', sortOrder: 2),
      (id: 'mountain', name: 'Mountain', icon: 'mountain', sortOrder: 3),
      (id: 'camping', name: 'Camping', icon: 'camping', sortOrder: 4),
      (id: 'historical', name: 'Historical', icon: 'historical', sortOrder: 5),
      (id: 'tea_garden', name: 'Tea garden', icon: 'tea_garden', sortOrder: 6),
    ];

    for (final c in defaults) {
      batch.set(
        _categories.doc(c.id),
        {
          'name': c.name,
          'icon': c.icon,
          'sortOrder': c.sortOrder,
          'updatedAt': now,
          'createdAt': now,
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  Future<List<Category>> fetchAll() async {
    final snapshot = await _categories.orderBy('sortOrder').get();
    return snapshot.docs.map((d) => Category.fromMap(d.id, d.data())).toList(growable: false);
  }

  Future<String> create(Category category) async {
    final doc = _categories.doc();
    await doc.set(
      {
        ...category.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    return doc.id;
  }

  Future<void> update(Category category) async {
    await _categories.doc(category.id).set(
      {
        ...category.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> delete(String id) async {
    await _categories.doc(id).delete();
  }
}
