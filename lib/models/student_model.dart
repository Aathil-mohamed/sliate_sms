import 'package:cloud_firestore/cloud_firestore.dart';

/// Extended Student model — fully backward-compatible with existing Firestore data.
/// All new fields are nullable so old records without them won't crash.
class Student {
  // ── Original fields (preserved) ─────────────────────────────────────────
  String id;
  String name;
  String regNumber;
  String course; // kept for backward compat with old records
  String faceImageBase64;
  List<double> faceFeatures;
  DateTime registeredAt;
  bool isActive;

  // ── New personal info fields (nullable) ──────────────────────────────────
  String? nicNumber;
  DateTime? dateOfBirth;
  String? gender;
  String? phone;
  String? email;
  String? address;
  String? parentName;
  String? emergencyContact;

  // ── New academic fields (nullable) ───────────────────────────────────────
  String? department; // 'HND IT', 'HND E', 'HND A'
  String? academicYear; // 'First Year', 'Second Year'
  String? batch;
  DateTime? admissionDate;
  String? status; // 'Active', 'Inactive', 'Graduated'

  Student({
    required this.id,
    required this.name,
    required this.regNumber,
    required this.course,
    required this.faceImageBase64,
    required this.faceFeatures,
    required this.registeredAt,
    this.isActive = true,
    // New optional fields
    this.nicNumber,
    this.dateOfBirth,
    this.gender,
    this.phone,
    this.email,
    this.address,
    this.parentName,
    this.emergencyContact,
    this.department,
    this.academicYear,
    this.batch,
    this.admissionDate,
    this.status,
  });

  // ── Computed properties ──────────────────────────────────────────────────

  /// Auto-calculated age from date of birth
  int? get age {
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    int a = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month ||
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      a--;
    }
    return a;
  }

  /// Falls back to legacy 'course' field for old records.
  /// Also normalizes old compact values (HNDIT → HND IT, HNDE → HND E, HNDA → HND A)
  /// so that department filters work correctly on pre-upgrade Firestore records.
  String get displayDepartment {
    final raw = department ?? course;
    switch (raw.toUpperCase().replaceAll(' ', '')) {
      case 'HNDIT':
        return 'HND IT';
      case 'HNDE':
        return 'HND E';
      case 'HNDA':
        return 'HND A';
      default:
        return raw;
    }
  }

  /// Falls back to isActive for old records
  String get displayStatus => status ?? (isActive ? 'Active' : 'Inactive');

  /// Dynamic calculation of Batch based on Admission Date (or registration date as fallback)
  String get displayBatch {
    if (batch != null && batch!.trim().isNotEmpty) {
      return batch!;
    }
    final date = admissionDate ?? registeredAt;
    return '${date.year}';
  }

  /// Dynamic calculation of Academic Year based on calculated Semester
  String get displayAcademicYear {
    final sem = displaySemester;
    if (sem == 'Semester 1' || sem == 'Semester 2') {
      return 'First Year';
    } else {
      return 'Second Year';
    }
  }

  /// Dynamic calculation of current Semester based on 6-month cycles from joining date (capped at 4 semesters)
  String get displaySemester {
    final date = admissionDate ?? registeredAt;
    final differenceInDays = DateTime.now().difference(date).inDays;
    final approximateMonths = differenceInDays / 30.4375; // average days in a month

    if (approximateMonths < 6) {
      return 'Semester 1';
    } else if (approximateMonths < 12) {
      return 'Semester 2';
    } else if (approximateMonths < 18) {
      return 'Semester 3';
    } else {
      return 'Semester 4';
    }
  }

  /// Initials for avatar placeholder
  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  // ── Serialization ─────────────────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'regNumber': regNumber,
      'course': course,
      'faceImageBase64': faceImageBase64,
      'faceFeatures': faceFeatures,
      'registeredAt': registeredAt,
      'isActive': isActive,
      // New fields — only write if set
      if (nicNumber != null) 'nicNumber': nicNumber,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
      if (gender != null) 'gender': gender,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
      if (parentName != null) 'parentName': parentName,
      if (emergencyContact != null) 'emergencyContact': emergencyContact,
      if (department != null) 'department': department,
      if (academicYear != null) 'academicYear': academicYear,
      if (batch != null) 'batch': batch,
      if (admissionDate != null) 'admissionDate': admissionDate,
      if (status != null) 'status': status,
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
      // New optional fields
      nicNumber: map['nicNumber'],
      dateOfBirth: map['dateOfBirth'] is Timestamp
          ? (map['dateOfBirth'] as Timestamp).toDate()
          : null,
      gender: map['gender'],
      phone: map['phone'],
      email: map['email'],
      address: map['address'],
      parentName: map['parentName'],
      emergencyContact: map['emergencyContact'],
      department: map['department'],
      academicYear: map['academicYear'],
      batch: map['batch'],
      admissionDate: map['admissionDate'] is Timestamp
          ? (map['admissionDate'] as Timestamp).toDate()
          : null,
      status: map['status'],
    );
  }
}
