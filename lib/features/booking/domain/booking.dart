import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus { upcoming, past, cancelled }

class Booking {
  const Booking({
    required this.id,
    required this.userId,
    required this.destinationId,
    required this.destinationName,
    required this.startDate,
    required this.endDate,
    required this.status,
  });

  final String id;
  final String userId;
  final String destinationId;
  final String destinationName;
  final DateTime startDate;
  final DateTime endDate;
  final BookingStatus status;

  factory Booking.fromMap(String id, Map<String, dynamic> map) {
    final statusRaw = (map['status'] as String?)?.toLowerCase();
    final status = switch (statusRaw) {
      'cancelled' => BookingStatus.cancelled,
      'past' => BookingStatus.past,
      _ => BookingStatus.upcoming,
    };

    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return Booking(
      id: id,
      userId: (map['userId'] as String?) ?? '',
      destinationId: (map['destinationId'] as String?) ?? '',
      destinationName: (map['destinationName'] as String?) ?? '',
      startDate: toDate(map['startDate']),
      endDate: toDate(map['endDate']),
      status: status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'destinationId': destinationId,
      'destinationName': destinationName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'status': switch (status) {
        BookingStatus.upcoming => 'upcoming',
        BookingStatus.past => 'past',
        BookingStatus.cancelled => 'cancelled',
      },
    };
  }
}
