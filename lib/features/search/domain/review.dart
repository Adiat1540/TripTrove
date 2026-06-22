import 'package:cloud_firestore/cloud_firestore.dart';

class DestinationReview {
  const DestinationReview({
    required this.id,
    required this.userId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final int rating;
  final String comment;
  final DateTime createdAt;

  factory DestinationReview.fromMap(String id, Map<String, dynamic> map) {
    DateTime toDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return DestinationReview(
      id: id,
      userId: (map['userId'] as String?)?.trim() ?? '',
      rating: (map['rating'] as num?)?.toInt() ?? 0,
      comment: (map['comment'] as String?)?.trim() ?? '',
      createdAt: toDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
