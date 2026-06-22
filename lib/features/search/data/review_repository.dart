import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../domain/review.dart';

class ReviewRepository {
  ReviewRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _reviews(String destinationId) {
    return _firestore.collection('destinations').doc(destinationId).collection('reviews');
  }

  Future<String> createReview({
    required String destinationId,
    required String userId,
    required int rating,
    required String comment,
  }) async {
    final doc = _reviews(destinationId).doc();
    final userIndexDoc = _firestore
        .collection('users')
        .doc(userId)
        .collection('myReviews')
        .doc('${destinationId}_${doc.id}');

    final batch = _firestore.batch();
    batch.set(
      doc,
      {
        'userId': userId,
        'rating': rating,
        'comment': comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(
      userIndexDoc,
      {
        'destinationId': destinationId,
        'reviewId': doc.id,
        'rating': rating,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
    return doc.id;
  }

  Future<FirestorePage<DestinationReview>> fetchForDestination({
    required String destinationId,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query =
        _reviews(destinationId).orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs.map((d) => DestinationReview.fromMap(d.id, d.data())).toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }
}
