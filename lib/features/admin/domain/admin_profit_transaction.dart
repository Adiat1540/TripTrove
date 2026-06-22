import 'package:cloud_firestore/cloud_firestore.dart';

class AdminProfitTransaction {
  const AdminProfitTransaction({
    required this.id,
    required this.requestId,
    required this.riderId,
    required this.riderName,
    required this.customerName,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.vehicleType,
    required this.fare,
    required this.commissionRate,
    required this.commissionAmount,
    required this.netFare,
    required this.transactionId,
    required this.tripAt,
    required this.completedAt,
    required this.createdAt,
  });

  final String id;
  final String requestId;
  final String riderId;
  final String riderName;
  final String customerName;
  final String pickupLabel;
  final String dropoffLabel;
  final String vehicleType;
  final int fare;
  final double commissionRate;
  final int commissionAmount;
  final int netFare;
  final String transactionId;
  final DateTime tripAt;
  final DateTime completedAt;
  final DateTime createdAt;

  factory AdminProfitTransaction.fromMap(String id, Map<String, dynamic> map) {
    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return AdminProfitTransaction(
      id: id,
      requestId: (map['requestId'] as String?)?.trim() ?? '',
      riderId: (map['riderId'] as String?)?.trim() ?? '',
      riderName: (map['riderName'] as String?)?.trim() ?? '',
      customerName: (map['customerName'] as String?)?.trim() ?? '',
      pickupLabel: (map['pickupLabel'] as String?)?.trim() ?? '',
      dropoffLabel: (map['dropoffLabel'] as String?)?.trim() ?? '',
      vehicleType: (map['vehicleType'] as String?)?.trim() ?? '',
      fare: (map['fare'] as num?)?.toInt() ?? 0,
      commissionRate: (map['commissionRate'] as num?)?.toDouble() ?? 0.15,
      commissionAmount: (map['commissionAmount'] as num?)?.toInt() ?? 0,
      netFare: (map['netFare'] as num?)?.toInt() ?? 0,
      transactionId: (map['transactionId'] as String?)?.trim() ?? '',
      tripAt: toDate(map['tripAt']),
      completedAt: toDate(map['completedAt']),
      createdAt: toDate(map['createdAt']),
    );
  }
}

