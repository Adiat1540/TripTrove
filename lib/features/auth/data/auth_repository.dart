import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../shared/validators.dart';
import '../domain/app_user.dart';

class AuthRepository {
  AuthRepository({required FirebaseAuth auth, required FirebaseFirestore firestore})
      : _auth = auth,
        _firestore = firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> signOut() => _auth.signOut();

  Stream<AppUser?> userProfileStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return null;
      return AppUser.fromMap(doc.id, data);
    });
  }

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!isValidGmail(email)) {
      throw ArgumentError('Use a valid Gmail address');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw StateError('Sign up failed: user is null');
    }

    final profile = AppUser(
      uid: user.uid,
      name: name,
      email: email,
      role: AppUserRole.user,
      photoUrl: '',
      riderVehicleType: '',
      riderVehicleNumber: '',
    );

    await _firestore.collection('users').doc(user.uid).set(
      {
        ...profile.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await user.sendEmailVerification();

    return profile;
  }

  Future<void> signIn({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw StateError('Login failed: user is null');
    }

    final userDoc = _firestore.collection('users').doc(user.uid);
    final snapshot = await userDoc.get();

    if (!snapshot.exists) {
      await userDoc.set(
        {
          'name': user.displayName ?? '',
          'email': user.email ?? email,
          'role': 'user',
          'photoUrl': '',
          'riderVehicleType': '',
          'riderVehicleNumber': '',
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
  }
}
