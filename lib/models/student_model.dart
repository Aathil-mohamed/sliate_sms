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

  // ── Personal info fields (nullable) ──────────────────────────────────────
  String? nicNumber;
  DateTime? dateOfBirth;
  String? gender;
  String? phone;
  String? email;
  String? address;
  String? parentName;
  String? emergencyContact;

  // ── Academic progression & Programme fields ──────────────────────────────
  String? department; // 'HND IT', 'HND E', 'HND A'
  String? academicYear; // 'First Year', 'Second Year', 'Third Year', 'Fourth Year'
  String? batch; // e.g. '2024'
  DateTime? admissionDate;
  String? status; // Legacy status ('Active', 'Inactive', 'Graduated')

  // ── Official SLIATE ATI Workflow Fields ──────────────────────────────────
  String? programmeCode; // 'HNDIT', 'HNDE', 'HNDA'
  String? studyMode; // 'Full-Time', 'Part-Time'
  int? currentSemesterNumber; // 1 to 8
  int? currentYearNumber; // 1 to 4

  /// Official SLIATE Academic Status:
  /// 'Registered', 'Active', 'Semester in Progress', 'Examination Pending',
  /// 'Repeat Required', 'Academic Progression Pending', 'Training Eligible',
  /// 'Training in Progress', 'Training Completed', 'Programme Completed',
  /// 'Suspended', 'Withdrawn'
  String? academicStatus;

  String? trainingPlacementId;
  bool isTrainingEligible;
  bool isTrainingCompleted;
  bool isProgrammeCompleted;
  List<String> failedSubjectCodes;

  /// HNDE specialisation stream: 'English Language Teaching', 'Journalism', 'Translation', or null
  String? specialisation;

  /// HNDIT selected elective subject codes: e.g. ['HNDIT4212', 'HNDIT4252']
  List<String> selectedElectiveCodes;

  /// Programme completion standing: 'In Progress', 'Completion Pending', 'Programme Completed'
  String? programmeCompletionStatus;

  /// Detailed checklist of any outstanding curriculum subjects or training items
  List<String> outstandingRequirements;

  Student({
    required this.id,
    required this.name,
    required this.regNumber,
    required this.course,
    required this.faceImageBase64,
    required this.faceFeatures,
    required this.registeredAt,
    this.isActive = true,
    // Personal fields
    this.nicNumber,
    this.dateOfBirth,
    this.gender,
    this.phone,
    this.email,
    this.address,
    this.parentName,
    this.emergencyContact,
    // Academic fields
    this.department,
    this.academicYear,
    this.batch,
    this.admissionDate,
    this.status,
    // SLIATE Workflow fields
    this.programmeCode,
    this.studyMode = 'Full-Time',
    this.currentSemesterNumber,
    this.currentYearNumber,
    this.academicStatus,
    this.trainingPlacementId,
    this.isTrainingEligible = false,
    this.isTrainingCompleted = false,
    this.isProgrammeCompleted = false,
    this.failedSubjectCodes = const [],
    this.specialisation,
    this.selectedElectiveCodes = const [],
    this.programmeCompletionStatus,
    this.outstandingRequirements = const [],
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

  /// Normalized Programme Code (HNDIT, HNDE, HNDA)
  String get displayProgrammeCode {
    if (programmeCode != null && programmeCode!.trim().isNotEmpty) {
      return programmeCode!.trim().toUpperCase();
    }
    final raw = department ?? course;
    final clean = raw.toUpperCase().replaceAll(' ', '');
    if (clean.contains('IT')) return 'HNDIT';
    if (clean.contains('E')) return 'HNDE';
    if (clean.contains('A')) return 'HNDA';
    return clean;
  }

  /// Study Mode ('Full-Time' or 'Part-Time')
  String get displayStudyMode => studyMode ?? 'Full-Time';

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

  /// Official Academic Status with intelligent fallback for older records
  String get displayAcademicStatus {
    if (academicStatus != null && academicStatus!.isNotEmpty) {
      return academicStatus!;
    }
    if (isProgrammeCompleted || status == 'Graduated') {
      return 'Programme Completed';
    }
    if (isTrainingCompleted) {
      return 'Training Completed';
    }
    if (trainingPlacementId != null && trainingPlacementId!.isNotEmpty) {
      return 'Training in Progress';
    }
    if (isTrainingEligible) {
      return 'Training Eligible';
    }
    if (failedSubjectCodes.isNotEmpty) {
      return 'Repeat Required';
    }
    if (!isActive || status == 'Inactive') {
      return 'Withdrawn';
    }
    return 'Semester in Progress';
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

  /// Dynamic calculation of Academic Year based on current semester or progression
  String get displayAcademicYear {
    if (currentYearNumber != null) {
      switch (currentYearNumber) {
        case 1:
          return 'First Year';
        case 2:
          return 'Second Year';
        case 3:
          return 'Third Year';
        case 4:
          return 'Fourth Year';
        default:
          return 'Year $currentYearNumber';
      }
    }

    final semNum = currentSemesterNumber;
    if (semNum != null) {
      if (semNum <= 2) return 'First Year';
      if (semNum <= 4) return 'Second Year';
      if (semNum <= 6) return 'Third Year';
      return 'Fourth Year';
    }

    final sem = displaySemester;
    if (sem == 'Semester 1' || sem == 'Semester 2') {
      return 'First Year';
    } else {
      return 'Second Year';
    }
  }

  /// Dynamic calculation of current Semester
  String get displaySemester {
    if (currentSemesterNumber != null) {
      return 'Semester $currentSemesterNumber';
    }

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
      // Personal fields
      if (nicNumber != null) 'nicNumber': nicNumber,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
      if (gender != null) 'gender': gender,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
      if (parentName != null) 'parentName': parentName,
      if (emergencyContact != null) 'emergencyContact': emergencyContact,
      // Academic fields
      if (department != null) 'department': department,
      if (academicYear != null) 'academicYear': academicYear,
      if (batch != null) 'batch': batch,
      if (admissionDate != null) 'admissionDate': admissionDate,
      if (status != null) 'status': status,
      // SLIATE Workflow fields
      if (programmeCode != null) 'programmeCode': programmeCode,
      if (studyMode != null) 'studyMode': studyMode,
      if (currentSemesterNumber != null) 'currentSemesterNumber': currentSemesterNumber,
      if (currentYearNumber != null) 'currentYearNumber': currentYearNumber,
      if (academicStatus != null) 'academicStatus': academicStatus,
      if (trainingPlacementId != null) 'trainingPlacementId': trainingPlacementId,
      'isTrainingEligible': isTrainingEligible,
      'isTrainingCompleted': isTrainingCompleted,
      'isProgrammeCompleted': isProgrammeCompleted,
      'failedSubjectCodes': failedSubjectCodes,
      if (specialisation != null) 'specialisation': specialisation,
      'selectedElectiveCodes': selectedElectiveCodes,
      if (programmeCompletionStatus != null) 'programmeCompletionStatus': programmeCompletionStatus,
      'outstandingRequirements': outstandingRequirements,
    };
  }

  static DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    if (val is String && val.trim().isNotEmpty) return DateTime.tryParse(val.trim());
    return null;
  }

  factory Student.fromMap(String id, Map<String, dynamic> map) {
    final registeredAt = _parseDate(map['registeredAt']) ?? DateTime.now();

    final failedList = map['failedSubjectCodes'] as List<dynamic>? ?? [];
    final failedCodes = failedList.map((e) => e.toString()).toList();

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
      // Personal fields
      nicNumber: map['nicNumber'],
      dateOfBirth: _parseDate(map['dateOfBirth']),
      gender: map['gender'],
      phone: map['phone'],
      email: map['email'],
      address: map['address'],
      parentName: map['parentName'],
      emergencyContact: map['emergencyContact'],
      // Academic fields
      department: map['department'],
      academicYear: map['academicYear'],
      batch: map['batch'],
      admissionDate: _parseDate(map['admissionDate']),
      status: map['status'],
      // SLIATE Workflow fields
      programmeCode: map['programmeCode'],
      studyMode: map['studyMode'] ?? 'Full-Time',
      currentSemesterNumber: (map['currentSemesterNumber'] as num?)?.toInt(),
      currentYearNumber: (map['currentYearNumber'] as num?)?.toInt(),
      academicStatus: map['academicStatus'],
      trainingPlacementId: map['trainingPlacementId'],
      isTrainingEligible: map['isTrainingEligible'] ?? false,
      isTrainingCompleted: map['isTrainingCompleted'] ?? false,
      isProgrammeCompleted: map['isProgrammeCompleted'] ?? false,
      failedSubjectCodes: failedCodes,
      specialisation: map['specialisation'],
      selectedElectiveCodes: (map['selectedElectiveCodes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      programmeCompletionStatus: map['programmeCompletionStatus'],
      outstandingRequirements: (map['outstandingRequirements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
