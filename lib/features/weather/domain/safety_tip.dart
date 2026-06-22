import 'package:cloud_firestore/cloud_firestore.dart';

class SafetyTip {
  const SafetyTip({
    required this.id,
    required this.title,
    required this.body,
    required this.country,
    required this.destinationId,
  });

  final String id;
  final String title;
  final String body;
  final String country;
  final String destinationId;

  factory SafetyTip.fromMap(String id, Map<String, dynamic> map) {
    return SafetyTip(
      id: id,
      title: (map['title'] as String?)?.trim() ?? '',
      body: (map['body'] as String?)?.trim() ?? '',
      country: (map['country'] as String?)?.trim() ?? '',
      destinationId: (map['destinationId'] as String?)?.trim() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'country': country,
      'destinationId': destinationId,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
