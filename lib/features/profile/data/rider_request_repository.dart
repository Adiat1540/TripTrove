import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';

enum RiderRequestStatus { requested, approved, rejected }

class RiderRequest {
  const RiderRequest({
    required this.id,
    required this.userId,
    required this.vehicleType,
    required this.vehicleNumber,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String vehicleType;
  final String vehicleNumber;
  final RiderRequestStatus status;
  final DateTime createdAt;

  factory RiderRequest.fromMap(String id, Map<String, dynamic> map) {
    final statusRaw = (map['status'] as String?)?.toLowerCase();
    final status = switch (statusRaw) {
      'approved' => RiderRequestStatus.approved,
      'rejected' => RiderRequestStatus.rejected,
      _ => RiderRequestStatus.requested,
    };

    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return RiderRequest(
      id: id,
      userId: (map['userId'] as String?)?.trim() ?? '',
      vehicleType: (map['vehicleType'] as String?)?.trim() ?? '',
      vehicleNumber: (map['vehicleNumber'] as String?)?.trim() ?? '',
      status: status,
      createdAt: toDate(map['createdAt']),
    );
  }
}

class RiderRequestRepository {
  RiderRequestRepository({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection('riderRequests');

  Future<String> createRequest({
    required String userId,
    required String vehicleType,
    required String vehicleNumber,
  }) async {
    final doc = _requests.doc();
    await doc.set({
      'userId': userId,
      'vehicleType': vehicleType.trim(),
      'vehicleNumber': vehicleNumber.trim(),
      'status': 'requested',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return doc.id;
  }

  Stream<RiderRequest?> watchLatestForUser(String userId) {
    return _requests
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          final doc = snapshot.docs.isEmpty ? null : snapshot.docs.first;
          if (doc == null) return null;
          return RiderRequest.fromMap(doc.id, doc.data());
        });
  }

  Future<FirestorePage<RiderRequest>> fetchAll({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _requests
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => RiderRequest.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<void> updateStatus({
    required String requestId,
    required RiderRequestStatus status,
  }) async {
    await _requests.doc(requestId).set({
      'status': _statusToString(status),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _statusToString(RiderRequestStatus status) {
    return switch (status) {
      RiderRequestStatus.requested => 'requested',
      RiderRequestStatus.approved => 'approved',
      RiderRequestStatus.rejected => 'rejected',
    };
  }
}
