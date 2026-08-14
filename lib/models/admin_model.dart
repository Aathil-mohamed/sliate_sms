import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';

/// Admin user model — stored in Firestore `admins/{uid}` collection.
class AdminModel {
  final String id; // Firebase Auth UID
  final String name;
  final String email;
  final String role; // 'superAdmin' | 'deptAdmin'
  final String? department; // null for superAdmin
  final DateTime createdAt;

  AdminModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.department,
    required this.createdAt,
  });

  bool get isSuperAdmin => role == AdminRole.superAdmin.value;
  bool get isDeptAdmin => role == AdminRole.deptAdmin.value;

  String get roleDisplayName => AdminRole.fromString(role).displayName;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
      if (department != null) 'department': department,
      'createdAt': createdAt,
    };
  }

  factory AdminModel.fromMap(String id, Map<String, dynamic> map) {
    return AdminModel(
      id: id,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? AdminRole.deptAdmin.value,
      department: map['department'],
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
