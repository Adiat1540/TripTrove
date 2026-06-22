import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../domain/booking.dart';

class BookingRepository {
  BookingRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _bookings => _firestore.collection('bookings');

  Future<FirestorePage<Booking>> fetchForUser({
    required String userId,
    BookingStatus? status,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _bookings
        .where('userId', isEqualTo: userId)
        .orderBy('startDate', descending: true)
        .limit(limit);

    if (status != null) {
      query = query.where('status', isEqualTo: _statusToString(status));
    }

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs.map((d) => Booking.fromMap(d.id, d.data())).toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<FirestorePage<Booking>> fetchAll({
    BookingStatus? status,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _bookings.orderBy('startDate', descending: true).limit(limit);

    if (status != null) {
      query = query.where('status', isEqualTo: _statusToString(status));
    }

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs.map((d) => Booking.fromMap(d.id, d.data())).toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<void> cancelBooking({required String bookingId}) async {
    await _bookings.doc(bookingId).set(
      {'status': 'cancelled', 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  Future<void> updateStatus({required String bookingId, required BookingStatus status}) async {
    await _bookings.doc(bookingId).set(
      {'status': _statusToString(status), 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  String _statusToString(BookingStatus status) {
    return switch (status) {
      BookingStatus.upcoming => 'upcoming',
      BookingStatus.past => 'past',
      BookingStatus.cancelled => 'cancelled',
    };
  }
}
