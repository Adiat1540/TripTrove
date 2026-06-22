import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../domain/admin_profit_transaction.dart';

class AdminProfitRepository {
  AdminProfitRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _summary =>
      _firestore.collection('adminProfitSummary').doc('main');

  CollectionReference<Map<String, dynamic>> get _transactions =>
      _firestore.collection('adminProfitTransactions');

  Stream<int> watchTotalCommission() {
    return _summary.snapshots().map((snap) {
      final data = snap.data();
      return (data?['totalCommission'] as num?)?.toInt() ?? 0;
    });
  }

  Future<FirestorePage<AdminProfitTransaction>> fetchTransactions({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 30,
  }) async {
    Query<Map<String, dynamic>> query = _transactions
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => AdminProfitTransaction.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }
}

