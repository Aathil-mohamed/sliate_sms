import 'package:cloud_firestore/cloud_firestore.dart';

class Student {
  String id;
  String name;
  String regNumber;
  String course;
  String faceImageBase64;
  List<double> faceFeatures;
  DateTime registeredAt;
  bool isActive;

  Student({
    required this.id,
    required this.name,
    required this.regNumber,
    required this.course,
    required this.faceImageBase64,
    required this.faceFeatures,
    required this.registeredAt,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'regNumber': regNumber,
      'course': course,
      'faceImageBase64': faceImageBase64,
      'faceFeatures': faceFeatures,
      'registeredAt': registeredAt,
      'isActive': isActive,
    };
  }

  factory Student.fromMap(String id, Map<String, dynamic> map) {
    dynamic registeredAtValue = map['registeredAt'];
    DateTime registeredAt;

    if (registeredAtValue is Timestamp) {
      registeredAt = registeredAtValue.toDate();
    } else if (registeredAtValue is DateTime) {
      registeredAt = registeredAtValue;
    } else {
      registeredAt = DateTime.now();
    }

    return Student(
      id: id,
      name: map['name'] ?? '',
      regNumber: map['regNumber'] ?? '',
      course: map['course'] ?? '',
      faceImageBase64: map['faceImageBase64'] ?? '',
      faceFeatures: (map['faceFeatures'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
      registeredAt: registeredAt,
      isActive: map['isActive'] ?? true,
    );
  }
}