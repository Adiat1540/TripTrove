import 'package:cloud_firestore/cloud_firestore.dart';

enum CabRequestStatus { requested, assigned, completed, cancelled }

enum CabProposalStatus { pending, accepted, rejected }

enum CabPaymentStatus { none, pending, verification, accepted }

enum RideStatus { pending, inProgress, completed }

class CabRequest {
  const CabRequest({
    required this.id,
    required this.userId,
    required this.customerName,
    required this.vehicleType,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.price,
    required this.status,
    required this.paymentStatus,
    required this.paymentTransactionId,
    required this.rideStatus,
    required this.createdAt,
    required this.tripAt,
    required this.assignedRiderId,
    required this.assignedRiderName,
    required this.assignedPrice,
    required this.assignedMessage,
  });

  final String id;
  final String userId;
  final String customerName;
  final String vehicleType;
  final String pickupLabel;
  final String dropoffLabel;
  final int price;
  final CabRequestStatus status;
  final CabPaymentStatus paymentStatus;
  final String paymentTransactionId;
  final RideStatus rideStatus;
  final DateTime createdAt;
  final DateTime tripAt;
  final String assignedRiderId;
  final String assignedRiderName;
  final int assignedPrice;
  final String assignedMessage;

  factory CabRequest.fromMap(String id, Map<String, dynamic> map) {
    final statusRaw = (map['status'] as String?)?.toLowerCase();
    final status = switch (statusRaw) {
      'assigned' => CabRequestStatus.assigned,
      'completed' => CabRequestStatus.completed,
      'cancelled' => CabRequestStatus.cancelled,
      _ => CabRequestStatus.requested,
    };
    final paymentRaw = (map['paymentStatus'] as String?)?.toLowerCase();
    final paymentStatus = switch (paymentRaw) {
      'pending' => CabPaymentStatus.pending,
      'verification' => CabPaymentStatus.verification,
      'accepted' => CabPaymentStatus.accepted,
      _ => CabPaymentStatus.none,
    };
    final rideRaw = (map['rideStatus'] as String?)?.toLowerCase();
    final rideStatus = switch (rideRaw) {
      'in_progress' => RideStatus.inProgress,
      'completed' => RideStatus.completed,
      _ => RideStatus.pending,
    };

    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return CabRequest(
      id: id,
      userId: (map['userId'] as String?)?.trim() ?? '',
      customerName: (map['customerName'] as String?)?.trim() ?? '',
      vehicleType: (map['vehicleType'] as String?)?.trim() ?? '',
      pickupLabel: (map['pickupLabel'] as String?)?.trim() ?? '',
      dropoffLabel: (map['dropoffLabel'] as String?)?.trim() ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      status: status,
      paymentStatus: paymentStatus,
      paymentTransactionId:
          (map['paymentTransactionId'] as String?)?.trim() ?? '',
      rideStatus: rideStatus,
      createdAt: toDate(map['createdAt']),
      tripAt: toDate(map['tripAt']),
      assignedRiderId: (map['assignedRiderId'] as String?)?.trim() ?? '',
      assignedRiderName: (map['assignedRiderName'] as String?)?.trim() ?? '',
      assignedPrice: (map['assignedPrice'] as num?)?.toInt() ?? 0,
      assignedMessage: (map['assignedMessage'] as String?)?.trim() ?? '',
    );
  }
}

class CabProposal {
  const CabProposal({
    required this.id,
    required this.riderId,
    required this.riderName,
    required this.price,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String riderId;
  final String riderName;
  final int price;
  final String message;
  final CabProposalStatus status;
  final DateTime createdAt;

  factory CabProposal.fromMap(String id, Map<String, dynamic> map) {
    final statusRaw = (map['status'] as String?)?.toLowerCase();
    final status = switch (statusRaw) {
      'accepted' => CabProposalStatus.accepted,
      'rejected' => CabProposalStatus.rejected,
      _ => CabProposalStatus.pending,
    };

    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return CabProposal(
      id: id,
      riderId: (map['riderId'] as String?)?.trim() ?? '',
      riderName: (map['riderName'] as String?)?.trim() ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      message: (map['message'] as String?)?.trim() ?? '',
      status: status,
      createdAt: toDate(map['createdAt']),
    );
  }
}

class AcceptedCabProposal {
  const AcceptedCabProposal({
    required this.id,
    required this.requestId,
    required this.riderId,
    required this.riderName,
    required this.customerName,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.vehicleType,
    required this.price,
    required this.message,
    required this.paymentStatus,
    required this.paymentTransactionId,
    required this.rideStatus,
    required this.createdAt,
    required this.tripAt,
  });

  final String id;
  final String requestId;
  final String riderId;
  final String riderName;
  final String customerName;
  final String pickupLabel;
  final String dropoffLabel;
  final String vehicleType;
  final int price;
  final String message;
  final CabPaymentStatus paymentStatus;
  final String paymentTransactionId;
  final RideStatus rideStatus;
  final DateTime createdAt;
  final DateTime tripAt;

  factory AcceptedCabProposal.fromMap(String id, Map<String, dynamic> map) {
    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return AcceptedCabProposal(
      id: id,
      requestId: (map['requestId'] as String?)?.trim() ?? '',
      riderId: (map['riderId'] as String?)?.trim() ?? '',
      riderName: (map['riderName'] as String?)?.trim() ?? '',
      customerName: (map['customerName'] as String?)?.trim() ?? '',
      pickupLabel: (map['pickupLabel'] as String?)?.trim() ?? '',
      dropoffLabel: (map['dropoffLabel'] as String?)?.trim() ?? '',
      vehicleType: (map['vehicleType'] as String?)?.trim() ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      message: (map['message'] as String?)?.trim() ?? '',
      paymentStatus: switch ((map['paymentStatus'] as String?)?.toLowerCase()) {
        'pending' => CabPaymentStatus.pending,
        'verification' => CabPaymentStatus.verification,
        'accepted' => CabPaymentStatus.accepted,
        _ => CabPaymentStatus.none,
      },
      paymentTransactionId:
          (map['paymentTransactionId'] as String?)?.trim() ?? '',
      rideStatus: switch ((map['rideStatus'] as String?)?.toLowerCase()) {
        'in_progress' => RideStatus.inProgress,
        'completed' => RideStatus.completed,
        _ => RideStatus.pending,
      },
      createdAt: toDate(map['createdAt']),
      tripAt: toDate(map['tripAt']),
    );
  }
}

class RejectedCabProposal {
  const RejectedCabProposal({
    required this.id,
    required this.requestId,
    required this.riderId,
    required this.riderName,
    required this.customerName,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.vehicleType,
    required this.price,
    required this.message,
    required this.createdAt,
    required this.tripAt,
  });

  final String id;
  final String requestId;
  final String riderId;
  final String riderName;
  final String customerName;
  final String pickupLabel;
  final String dropoffLabel;
  final String vehicleType;
  final int price;
  final String message;
  final DateTime createdAt;
  final DateTime tripAt;

  factory RejectedCabProposal.fromMap(String id, Map<String, dynamic> map) {
    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return RejectedCabProposal(
      id: id,
      requestId: (map['requestId'] as String?)?.trim() ?? '',
      riderId: (map['riderId'] as String?)?.trim() ?? '',
      riderName: (map['riderName'] as String?)?.trim() ?? '',
      customerName: (map['customerName'] as String?)?.trim() ?? '',
      pickupLabel: (map['pickupLabel'] as String?)?.trim() ?? '',
      dropoffLabel: (map['dropoffLabel'] as String?)?.trim() ?? '',
      vehicleType: (map['vehicleType'] as String?)?.trim() ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      message: (map['message'] as String?)?.trim() ?? '',
      createdAt: toDate(map['createdAt']),
      tripAt: toDate(map['tripAt']),
    );
  }
}
