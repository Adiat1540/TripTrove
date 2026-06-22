import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/firestore_paging.dart';
import '../../auth/domain/app_user.dart';

class AdminUserRepository {
  AdminUserRepository({required FirebaseFirestore firestore}) : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users => _firestore.collection('users');

  Future<FirestorePage<AppUser>> fetchUsers({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> query = _users.orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final items = docs.map((d) => AppUser.fromMap(d.id, d.data())).toList(growable: false);

    return FirestorePage(
      items: items,
      lastDoc: docs.isEmpty ? null : docs.last,
      hasMore: docs.length == limit,
    );
  }

  Future<void> setRole({required String uid, required AppUserRole role}) async {
    final roleLabel = switch (role) {
      AppUserRole.admin => 'admin',
      AppUserRole.rider => 'rider',
      AppUserRole.user => 'user',
    };
    await _users.doc(uid).set(
      {
        'role': roleLabel,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> setRiderRole({
    required String uid,
    required String vehicleType,
    required String vehicleNumber,
  }) async {
    await _users.doc(uid).set(
      {
        'role': 'rider',
        'riderVehicleType': vehicleType.trim(),
        'riderVehicleNumber': vehicleNumber.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
