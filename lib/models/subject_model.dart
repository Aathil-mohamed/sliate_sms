class SubjectModel {
  final String id;
  final String code;
  final String name;
  final String department;
  final String academicYear;
  final String semester;

  SubjectModel({
    required this.id,
    required this.code,
    required this.name,
    required this.department,
    required this.academicYear,
    required this.semester,
  });

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'department': department,
      'academicYear': academicYear,
      'semester': semester,
    };
  }

  factory SubjectModel.fromMap(String id, Map<String, dynamic> map) {
    return SubjectModel(
      id: id,
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      department: map['department'] ?? '',
      academicYear: map['academicYear'] ?? '',
      semester: map['semester'] ?? '',
    );
  }
}
