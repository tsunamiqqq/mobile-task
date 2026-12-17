import '../constants/db_constants.dart';

class AppUser {
  final int? id;
  final String name;
  final String email;
  final String role;

  const AppUser({
    this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  AppUser copyWith({
    int? id,
    String? name,
    String? email,
    String? role,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colUserId: id,
      DbConstants.colUserName: name,
      DbConstants.colUserEmail: email,
      DbConstants.colUserRole: role,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map[DbConstants.colUserId] as int?,
      name: map[DbConstants.colUserName] as String,
      email: map[DbConstants.colUserEmail] as String,
      role: map[DbConstants.colUserRole] as String,
    );
  }
}
