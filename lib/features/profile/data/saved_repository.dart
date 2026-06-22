import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';

class SavedRepository {
  SavedRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _savedPlaces(String uid) {
    return _firestore.collection('users').doc(uid).collection('savedPlaces');
  }

  CollectionReference<Map<String, dynamic>> _savedFoods(String uid) {
    return _firestore.collection('users').doc(uid).collection('savedFoods');
  }

  Future<void> savePlace({required String uid, required String destinationId}) async {
    await _savedPlaces(uid).doc(destinationId).set(
      {'destinationId': destinationId, 'createdAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  Future<void> unsavePlace({required String uid, required String destinationId}) async {
    await _savedPlaces(uid).doc(destinationId).delete();
  }

  Future<void> saveFood({required String uid, required String foodId}) async {
    await _savedFoods(uid).doc(foodId).set(
      {'foodId': foodId, 'createdAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  Future<void> unsaveFood({required String uid, required String foodId}) async {
    await _savedFoods(uid).doc(foodId).delete();
  }

  Future<FirestorePage<String>> fetchSavedPlaceIds({
    required String uid,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query =
        _savedPlaces(uid).orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => (d.data()['destinationId'] as String?) ?? d.id)
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<FirestorePage<String>> fetchSavedFoodIds({
    required String uid,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query =
        _savedFoods(uid).orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => (d.data()['foodId'] as String?) ?? d.id)
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<void> addMyReviewIndex({
    required String uid,
    required String destinationId,
    required String reviewId,
    required int rating,
  }) async {
    final id = '${destinationId}_$reviewId';
    await _firestore.collection('users').doc(uid).collection('myReviews').doc(id).set(
      {
        'destinationId': destinationId,
        'reviewId': reviewId,
        'rating': rating,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<FirestorePage<Map<String, dynamic>>> fetchMyReviews({
    required String uid,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('users')
        .doc(uid)
        .collection('myReviews')
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs.map((d) => d.data()).toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }
}
