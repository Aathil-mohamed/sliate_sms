import 'package:cloud_firestore/cloud_firestore.dart';

/// ID Card template — created only by Super Admin, used by Dept Admins to generate cards.
class IdCardTemplate {
  final String id;
  final String name;
  final String primaryColor; // hex string e.g. '#2D2680'
  final String? secondaryColor;
  final String createdBy; // admin UID
  final DateTime createdAt;
  final bool isDefault;

  IdCardTemplate({
    required this.id,
    required this.name,
    required this.primaryColor,
    this.secondaryColor,
    required this.createdBy,
    required this.createdAt,
    this.isDefault = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'primaryColor': primaryColor,
      if (secondaryColor != null) 'secondaryColor': secondaryColor,
      'createdBy': createdBy,
      'createdAt': createdAt,
      'isDefault': isDefault,
    };
  }

  factory IdCardTemplate.fromMap(String id, Map<String, dynamic> map) {
    return IdCardTemplate(
      id: id,
      name: map['name'] ?? 'Default Template',
      primaryColor: map['primaryColor'] ?? '#2D2680',
      secondaryColor: map['secondaryColor'],
      createdBy: map['createdBy'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      isDefault: map['isDefault'] ?? false,
    );
  }
}
