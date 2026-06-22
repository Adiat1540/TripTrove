import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ProfileRepository {
  ProfileRepository({required FirebaseFirestore firestore, required FirebaseStorage storage})
      : _firestore = firestore,
        _storage = storage;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  Future<void> updateName({required String uid, required String name}) async {
    await _firestore.collection('users').doc(uid).set(
      {'name': name.trim(), 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  Future<String> uploadProfileImage({
    required String uid,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final ref = _storage.ref('users/$uid/profile/$fileName');
    await ref.putData(bytes);
    return ref.getDownloadURL();
  }

  Future<void> updatePhotoUrl({required String uid, required String photoUrl}) async {
    await _firestore.collection('users').doc(uid).set(
      {'photoUrl': photoUrl.trim(), 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }
}
