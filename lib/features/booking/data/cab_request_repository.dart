import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../domain/cab_request.dart';

class CabRequestRepository {
  CabRequestRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  static int commissionForFare(int fare) {
    final safeFare = fare < 0 ? 0 : fare;
    return (safeFare * 15) ~/ 100;
  }

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _cabRequests =>
      _firestore.collection('cabRequests');

  CollectionReference<Map<String, dynamic>> _proposals(String requestId) {
    return _cabRequests.doc(requestId).collection('proposals');
  }

  CollectionReference<Map<String, dynamic>> _acceptedProposals(String riderId) {
    return _firestore
        .collection('users')
        .doc(riderId)
        .collection('acceptedProposals');
  }

  CollectionReference<Map<String, dynamic>> _rejectedProposals(String riderId) {
    return _firestore
        .collection('users')
        .doc(riderId)
        .collection('rejectedProposals');
  }

  Future<String> createRequest({
    required String userId,
    required String customerName,
    required String vehicleType,
    required String pickupLabel,
    required String dropoffLabel,
    required int price,
    required DateTime tripAt,
  }) async {
    final doc = _cabRequests.doc();
    await doc.set({
      'userId': userId,
      'customerName': customerName.trim(),
      'vehicleType': vehicleType.trim(),
      'pickupLabel': pickupLabel.trim(),
      'dropoffLabel': dropoffLabel.trim(),
      'price': price,
      'tripAt': Timestamp.fromDate(tripAt),
      'paymentStatus': 'none',
      'paymentTransactionId': '',
      'rideStatus': 'pending',
      'status': 'requested',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return doc.id;
  }

  Future<FirestorePage<CabRequest>> fetchForUser({
    required String userId,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _cabRequests
        .where('userId', isEqualTo: userId)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => CabRequest.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<FirestorePage<CabRequest>> fetchOpenRequests({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _cabRequests
        .where('status', isEqualTo: 'requested')
        .limit(limit);

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => CabRequest.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(items: items, lastDoc: null, hasMore: false);
  }

  Stream<List<CabRequest>> watchOpenRequests() {
    return _cabRequests.where('status', isEqualTo: 'requested').snapshots().map(
      (snapshot) {
        return snapshot.docs
            .map((d) => CabRequest.fromMap(d.id, d.data()))
            .toList(growable: false);
      },
    );
  }

  Future<FirestorePage<CabRequest>> fetchAll({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _cabRequests
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs
        .map((d) => CabRequest.fromMap(d.id, d.data()))
        .toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<void> updateStatus({
    required String requestId,
    required CabRequestStatus status,
  }) async {
    await _cabRequests.doc(requestId).set({
      'status': _statusToString(status),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteRequest({required String requestId}) async {
    await _cabRequests.doc(requestId).delete();
  }

  String _statusToString(CabRequestStatus status) {
    return switch (status) {
      CabRequestStatus.requested => 'requested',
      CabRequestStatus.assigned => 'assigned',
      CabRequestStatus.completed => 'completed',
      CabRequestStatus.cancelled => 'cancelled',
    };
  }

  Stream<List<CabProposal>> watchProposals({required String requestId}) {
    return _proposals(
      requestId,
    ).orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs
          .map((d) => CabProposal.fromMap(d.id, d.data()))
          .toList(growable: false);
    });
  }

  Future<CabProposal?> fetchProposalForRider({
    required String requestId,
    required String riderId,
  }) async {
    final snapshot = await _proposals(
      requestId,
    ).where('riderId', isEqualTo: riderId).limit(1).get();
    final doc = snapshot.docs.isEmpty ? null : snapshot.docs.first;
    if (doc == null) return null;
    return CabProposal.fromMap(doc.id, doc.data());
  }

  Stream<List<AcceptedCabProposal>> watchAcceptedForRider({
    required String riderId,
  }) {
    return _acceptedProposals(
      riderId,
    ).orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs
          .map((d) => AcceptedCabProposal.fromMap(d.id, d.data()))
          .toList(growable: false);
    });
  }

  Stream<List<AcceptedCabProposal>> watchCompletedForRider({
    required String riderId,
  }) {
    return _acceptedProposals(
      riderId,
    ).where('rideStatus', isEqualTo: 'completed').snapshots().map((snapshot) {
      return snapshot.docs
          .map((d) => AcceptedCabProposal.fromMap(d.id, d.data()))
          .toList(growable: false);
    });
  }

  Stream<List<RejectedCabProposal>> watchRejectedForRider({
    required String riderId,
  }) {
    return _rejectedProposals(
      riderId,
    ).orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs
          .map((d) => RejectedCabProposal.fromMap(d.id, d.data()))
          .toList(growable: false);
    });
  }

  Future<String> createProposal({
    required String requestId,
    required String riderId,
    required String riderName,
    required int price,
    required String message,
  }) async {
    final doc = _proposals(requestId).doc();
    await doc.set({
      'riderId': riderId.trim(),
      'riderName': riderName.trim(),
      'price': price,
      'message': message.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return doc.id;
  }

  Future<void> updateProposalStatus({
    required String requestId,
    required String proposalId,
    required CabProposalStatus status,
    CabProposal? proposal,
    CabRequest? request,
  }) async {
    final proposalRef = _proposals(requestId).doc(proposalId);
    if (status == CabProposalStatus.rejected &&
        proposal != null &&
        request != null) {
      final rejectedRef = _rejectedProposals(proposal.riderId).doc(requestId);
      final batch = _firestore.batch();
      batch.set(proposalRef, {
        'status': _proposalStatusToString(status),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      batch.set(rejectedRef, {
        'requestId': requestId,
        'riderId': proposal.riderId,
        'riderName': proposal.riderName,
        'customerName': request.customerName,
        'pickupLabel': request.pickupLabel,
        'dropoffLabel': request.dropoffLabel,
        'vehicleType': request.vehicleType,
        'price': proposal.price,
        'message': proposal.message,
        'createdAt': FieldValue.serverTimestamp(),
        'tripAt': Timestamp.fromDate(request.tripAt),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await batch.commit();
      return;
    }

    await proposalRef.set({
      'status': _proposalStatusToString(status),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> acceptProposal({
    required String requestId,
    required CabRequest request,
    required CabProposal proposal,
  }) async {
    final requestRef = _cabRequests.doc(requestId);
    final proposalRef = _proposals(requestId).doc(proposal.id);
    final acceptedRef = _acceptedProposals(proposal.riderId).doc(requestId);
    final batch = _firestore.batch();
    batch.set(proposalRef, {
      'status': 'accepted',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(requestRef, {
      'status': 'assigned',
      'assignedRiderId': proposal.riderId,
      'assignedRiderName': proposal.riderName,
      'assignedPrice': proposal.price,
      'assignedMessage': proposal.message,
      'paymentStatus': 'pending',
      'paymentTransactionId': '',
      'rideStatus': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(acceptedRef, {
      'requestId': requestId,
      'riderId': proposal.riderId,
      'riderName': proposal.riderName,
      'customerName': request.customerName,
      'pickupLabel': request.pickupLabel,
      'dropoffLabel': request.dropoffLabel,
      'vehicleType': request.vehicleType,
      'price': proposal.price,
      'message': proposal.message,
      'paymentStatus': 'pending',
      'paymentTransactionId': '',
      'rideStatus': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'tripAt': Timestamp.fromDate(request.tripAt),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> submitPayment({
    required CabRequest request,
    required String transactionId,
  }) async {
    final requestRef = _cabRequests.doc(request.id);
    final acceptedRef = _acceptedProposals(
      request.assignedRiderId,
    ).doc(request.id);
    final batch = _firestore.batch();
    batch.set(requestRef, {
      'paymentStatus': 'verification',
      'paymentTransactionId': transactionId.trim(),
      'paymentSubmittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(acceptedRef, {
      'paymentStatus': 'verification',
      'paymentTransactionId': transactionId.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> acceptPayment({required AcceptedCabProposal accepted}) async {
    final requestRef = _cabRequests.doc(accepted.requestId);
    final acceptedRef = _acceptedProposals(
      accepted.riderId,
    ).doc(accepted.requestId);
    final adminRef = _firestore
        .collection('paymentVerifications')
        .doc(accepted.requestId);
    final batch = _firestore.batch();
    batch.set(requestRef, {
      'paymentStatus': 'accepted',
      'paymentTransactionId': accepted.paymentTransactionId,
      'paymentAcceptedAt': FieldValue.serverTimestamp(),
      'rideStatus': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(acceptedRef, {
      'paymentStatus': 'accepted',
      'paymentTransactionId': accepted.paymentTransactionId,
      'rideStatus': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(adminRef, {
      'requestId': accepted.requestId,
      'transactionId': accepted.paymentTransactionId,
      'riderId': accepted.riderId,
      'riderName': accepted.riderName,
      'customerName': accepted.customerName,
      'pickupLabel': accepted.pickupLabel,
      'dropoffLabel': accepted.dropoffLabel,
      'vehicleType': accepted.vehicleType,
      'price': accepted.price,
      'tripAt': Timestamp.fromDate(accepted.tripAt),
      'status': 'accepted',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> startRide({required AcceptedCabProposal accepted}) async {
    final requestRef = _cabRequests.doc(accepted.requestId);
    final acceptedRef = _acceptedProposals(
      accepted.riderId,
    ).doc(accepted.requestId);
    final batch = _firestore.batch();
    batch.set(requestRef, {
      'rideStatus': 'in_progress',
      'rideStartedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(acceptedRef, {
      'rideStatus': 'in_progress',
      'rideStartedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> completeRide({required AcceptedCabProposal accepted}) async {
    final requestId = accepted.requestId.trim();
    final riderId = accepted.riderId.trim();
    if (requestId.isEmpty || riderId.isEmpty) return;

    final requestRef = _cabRequests.doc(requestId);
    final acceptedRef = _acceptedProposals(riderId).doc(requestId);
    final profitTxnRef = _firestore
        .collection('adminProfitTransactions')
        .doc(requestId);
    final profitSummaryRef = _firestore
        .collection('adminProfitSummary')
        .doc('main');

    await _firestore.runTransaction((tx) async {
      final profitSnap = await tx.get(profitTxnRef);

      tx.set(requestRef, {
        'rideStatus': 'completed',
        'status': _statusToString(CabRequestStatus.completed),
        'rideCompletedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      tx.set(acceptedRef, {
        'rideStatus': 'completed',
        'rideCompletedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (profitSnap.exists) return;

      final fare = accepted.price < 0 ? 0 : accepted.price;
      final commissionAmount = commissionForFare(fare);
      final netFare = fare - commissionAmount;

      tx.set(profitTxnRef, {
        'requestId': requestId,
        'riderId': riderId,
        'riderName': accepted.riderName,
        'customerName': accepted.customerName,
        'pickupLabel': accepted.pickupLabel,
        'dropoffLabel': accepted.dropoffLabel,
        'vehicleType': accepted.vehicleType,
        'fare': fare,
        'commissionRate': 0.15,
        'commissionAmount': commissionAmount,
        'netFare': netFare,
        'transactionId': accepted.paymentTransactionId,
        'tripAt': Timestamp.fromDate(accepted.tripAt),
        'completedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      tx.set(profitSummaryRef, {
        'totalCommission': FieldValue.increment(commissionAmount),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  String _proposalStatusToString(CabProposalStatus status) {
    return switch (status) {
      CabProposalStatus.pending => 'pending',
      CabProposalStatus.accepted => 'accepted',
      CabProposalStatus.rejected => 'rejected',
    };
  }
}
