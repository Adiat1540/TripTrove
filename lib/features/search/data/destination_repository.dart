import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../domain/destination.dart';

class DestinationRepository {
  DestinationRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _destinations =>
      _firestore.collection('destinations');

  Future<FirestorePage<Destination>> fetchPopular({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _destinations
        .orderBy('popularity', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => Destination.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<FirestorePage<Destination>> searchByName({
    required String queryText,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    final q = queryText.trim().toLowerCase();
    if (q.isEmpty) {
      return fetchPopular(startAfter: startAfter, limit: limit);
    }

    Query<Map<String, dynamic>> query = _destinations
        .orderBy('nameLower')
        .startAt([q])
        .endAt(['$q\uf8ff'])
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => Destination.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<FirestorePage<Destination>> fetchByCategory({
    required String categoryId,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _destinations
        .where('categoryId', isEqualTo: categoryId)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items =
        docs
            .map((d) => Destination.fromMap(d.id, d.data()))
            .toList(growable: false)
          ..sort((a, b) => b.popularity.compareTo(a.popularity));

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<FirestorePage<Destination>> fetchWithGeo({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 50,
  }) async {
    Query<Map<String, dynamic>> query = _destinations
        .orderBy('popularity', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => Destination.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<Destination?> fetchById(String id) async {
    final docId = id.trim();
    if (docId.isEmpty) return null;
    final snap = await _destinations.doc(docId).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return Destination.fromMap(snap.id, data);
  }

  Future<String> createDestination(Destination destination) async {
    final doc = _destinations.doc();
    await doc.set({
      ...destination.toMap(),
      'nameLower': destination.name.trim().toLowerCase(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final catId = destination.categoryId;
    final subId = destination.subcategoryId;
    if (catId != null && catId.isNotEmpty) {
      final catIndex = _firestore
          .collection('categories')
          .doc(catId)
          .collection('destinations')
          .doc(doc.id);
      await catIndex.set({
        'destinationId': doc.id,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    if (catId != null &&
        catId.isNotEmpty &&
        subId != null &&
        subId.isNotEmpty) {
      final subIndex = _firestore
          .collection('categories')
          .doc(catId)
          .collection('subcategories')
          .doc(subId)
          .collection('destinations')
          .doc(doc.id);
      await subIndex.set({
        'destinationId': doc.id,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    return doc.id;
  }

  Future<void> updateDestination(Destination destination) async {
    final id = destination.id.trim();
    if (id.isEmpty) return;
    await _destinations.doc(id).set({
      ...destination.toMap(),
      'nameLower': destination.name.trim().toLowerCase(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final catId = destination.categoryId;
    final subId = destination.subcategoryId;
    if (catId != null && catId.isNotEmpty) {
      final catIndex = _firestore
          .collection('categories')
          .doc(catId)
          .collection('destinations')
          .doc(id);
      await catIndex.set({
        'destinationId': id,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    if (catId != null &&
        catId.isNotEmpty &&
        subId != null &&
        subId.isNotEmpty) {
      final subIndex = _firestore
          .collection('categories')
          .doc(catId)
          .collection('subcategories')
          .doc(subId)
          .collection('destinations')
          .doc(id);
      await subIndex.set({
        'destinationId': id,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Future<void> deleteDestination(String id) async {
    final docId = id.trim();
    if (docId.isEmpty) return;
    await _destinations.doc(docId).delete();
  }

  Future<List<Destination>> fetchByIds(List<String> ids) async {
    final unique = ids
        .where((e) => e.trim().isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (unique.isEmpty) return const [];

    final chunks = <List<String>>[];
    for (var i = 0; i < unique.length; i += 10) {
      chunks.add(unique.sublist(i, (i + 10).clamp(0, unique.length)));
    }

    final results = <Destination>[];
    for (final c in chunks) {
      final snap = await _destinations
          .where(FieldPath.documentId, whereIn: c)
          .get();
      results.addAll(snap.docs.map((d) => Destination.fromMap(d.id, d.data())));
    }

    return results;
  }
}
