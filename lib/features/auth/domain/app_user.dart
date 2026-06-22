enum AppUserRole { user, admin, rider }

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.photoUrl,
    required this.riderVehicleType,
    required this.riderVehicleNumber,
  });

  final String uid;
  final String name;
  final String email;
  final AppUserRole role;
  final String photoUrl;
  final String riderVehicleType;
  final String riderVehicleNumber;

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    final roleRaw = (map['role'] as String?)?.toLowerCase();
    final role = switch (roleRaw) {
      'admin' => AppUserRole.admin,
      'rider' => AppUserRole.rider,
      _ => AppUserRole.user,
    };

    return AppUser(
      uid: uid,
      name: (map['name'] as String?)?.trim() ?? '',
      email: (map['email'] as String?)?.trim() ?? '',
      role: role,
      photoUrl: (map['photoUrl'] as String?)?.trim() ?? '',
      riderVehicleType: (map['riderVehicleType'] as String?)?.trim() ?? '',
      riderVehicleNumber: (map['riderVehicleNumber'] as String?)?.trim() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    final roleLabel = switch (role) {
      AppUserRole.admin => 'admin',
      AppUserRole.rider => 'rider',
      AppUserRole.user => 'user',
    };
    return {
      'name': name,
      'email': email,
      'role': roleLabel,
      'photoUrl': photoUrl,
      'riderVehicleType': riderVehicleType,
      'riderVehicleNumber': riderVehicleNumber,
    };
  }
}
