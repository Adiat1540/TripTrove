import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../domain/safety_tip.dart';

class SafetyRepository {
  SafetyRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _tips => _firestore.collection('safetyTips');

  Future<FirestorePage<SafetyTip>> fetchTips({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _tips.orderBy('updatedAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs.map((d) => SafetyTip.fromMap(d.id, d.data())).toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<String> create(SafetyTip tip) async {
    final doc = _tips.doc();
    await doc.set(
      {
        ...tip.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    return doc.id;
  }

  Future<void> update(SafetyTip tip) async {
    await _tips.doc(tip.id).set(
      tip.toMap(),
      SetOptions(merge: true),
    );
  }

  Future<void> delete(String id) async {
    await _tips.doc(id).delete();
  }
}
