import 'dart:convert';
import 'dart:typed_data';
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

  /// Effective date of admission, inferred from explicit admissionDate or parsed from batch/regNumber
  DateTime get effectiveAdmissionDate {
    if (admissionDate != null) return admissionDate!;
    final rawBatch = batch ?? '';
    final reg = regNumber;
    if (rawBatch.contains('2023') || rawBatch.contains('2324') || reg.contains('/2324/') || reg.contains('/2023/')) {
      return DateTime(2023, 1, 1);
    }
    if (rawBatch.contains('2024') || rawBatch.contains('2425') || reg.contains('/2425/') || reg.contains('/2024/')) {
      return DateTime(2024, 1, 1);
    }
    if (rawBatch.contains('2022') || rawBatch.contains('2223') || reg.contains('/2223/') || reg.contains('/2022/')) {
      return DateTime(2022, 1, 1);
    }
    if (rawBatch.contains('2025') || rawBatch.contains('2526') || reg.contains('/2526/') || reg.contains('/2025/')) {
      return DateTime(2025, 1, 1);
    }
    final match = RegExp(r'20\d\d').firstMatch('$rawBatch $reg');
    if (match != null) {
      final y = int.tryParse(match.group(0)!);
      if (y != null) return DateTime(y, 1, 1);
    }
    return registeredAt;
  }

  /// Elapsed full months since joining (based on effectiveAdmissionDate)
  int get elapsedMonthsFromJoining {
    final date = effectiveAdmissionDate;
    final now = DateTime.now();
    int months = (now.year - date.year) * 12 + (now.month - date.month);
    if (now.day < date.day) {
      months--;
    }
    return months < 0 ? 0 : months;
  }

  /// Total academic semesters required before industrial training (8 for HNDA, 4 for HNDIT/HNDE)
  int get totalAcademicSemesters => displayProgrammeCode == 'HNDA' ? 8 : 4;

  /// Total academic years required before industrial training (4 for HNDA, 2 for HNDIT/HNDE)
  int get totalAcademicYears => displayProgrammeCode == 'HNDA' ? 4 : 2;

  /// Total academic coursework duration in months (24 months for HNDIT/HNDE, 48 months for HNDA)
  int get totalAcademicMonths => totalAcademicSemesters * 6;

  /// Whether the student has completed their academic coursework duration
  bool get isAcademicPeriodPassed {
    if (isProgrammeCompleted || isTrainingCompleted || isTrainingEligible) return true;
    if (academicYear != null && academicYear!.toLowerCase().contains('training')) return true;
    if (currentSemesterNumber != null && currentSemesterNumber! >= totalAcademicSemesters) return true;
    return elapsedMonthsFromJoining >= totalAcademicMonths;
  }

  /// Official Academic Status with complete priority resolution
  String get displayAcademicStatus {
    if (isProgrammeCompleted || status == 'Graduated') {
      return 'Programme Completed';
    }
    if (isTrainingCompleted) {
      return failedSubjectCodes.isEmpty ? 'Programme Completed' : 'Training Completed (Repeats Pending)';
    }
    if (trainingPlacementId != null && trainingPlacementId!.isNotEmpty) {
      return 'Training in Progress';
    }
    if (isTrainingEligible ||
        (academicYear != null && academicYear!.toLowerCase().contains('training')) ||
        (academicStatus != null && academicStatus!.toLowerCase().contains('training'))) {
      return 'Training Eligible';
    }
    if (failedSubjectCodes.isNotEmpty) {
      return 'Repeat Required';
    }
    if (!isActive || status == 'Inactive') {
      return 'Withdrawn';
    }

    if (academicStatus != null && academicStatus!.isNotEmpty && academicStatus != 'Registered') {
      return academicStatus!;
    }

    // Dynamic timeline status based on elapsed time when not explicitly enrolled in an earlier semester:
    if ((currentSemesterNumber == null && elapsedMonthsFromJoining >= totalAcademicMonths) ||
        (currentSemesterNumber != null && currentSemesterNumber! >= totalAcademicSemesters)) {
      return 'Training Eligible';
    }

    return 'Semester in Progress';
  }

  /// Falls back to isActive for old records
  String get displayStatus => status ?? (isActive ? 'Active' : 'Inactive');

  /// Dynamic calculation of Batch based on Admission Date or regNumber
  String get displayBatch {
    if (batch != null && batch!.trim().isNotEmpty) {
      return batch!;
    }
    final match = RegExp(r'/(\d{4}|\d{2}\d{2})/').firstMatch(regNumber);
    if (match != null) {
      final val = match.group(1)!;
      if (val.length == 4 && val.startsWith('23')) return '2023/2024';
      if (val.length == 4 && val.startsWith('24')) return '2024/2025';
      return val;
    }
    final date = effectiveAdmissionDate;
    return '${date.year}';
  }

  /// Dynamic calculation of Academic Year based on current progression, programme and join date
  String get displayAcademicYear {
    // If student record has an explicit standard academic year stored:
    if (academicYear != null && academicYear!.trim().isNotEmpty) {
      final clean = academicYear!.trim();
      if (clean == 'First Year' || clean == 'Second Year' || clean == 'Third Year' || clean == 'Fourth Year') {
        return clean;
      }
      // If legacy data has 'Industrial Training' stored as academicYear, normalize to Second/Fourth Year
      if (clean.toLowerCase().contains('training')) {
        return displayProgrammeCode == 'HNDA' ? 'Fourth Year' : 'Second Year';
      }
    }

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

    if (currentSemesterNumber != null) {
      final s = currentSemesterNumber!;
      if (s <= 2) return 'First Year';
      if (s <= 4) return 'Second Year';
      if (s <= 6) return 'Third Year';
      if (s <= 8) return 'Fourth Year';
    }

    // Time-based calculation from effective join date
    final months = elapsedMonthsFromJoining;
    if (months < 12) return 'First Year';
    if (displayProgrammeCode == 'HNDA') {
      if (months < 24) return 'Second Year';
      if (months < 36) return 'Third Year';
      return 'Fourth Year';
    }
    return 'Second Year';
  }

  /// Dynamic calculation of current Semester
  String get displaySemester {
    if (isProgrammeCompleted || status == 'Graduated') {
      return 'Completed';
    }
    if (isTrainingCompleted) {
      return failedSubjectCodes.isEmpty ? 'Completed' : 'Training Done (Repeats Pending)';
    }
    if (trainingPlacementId != null && trainingPlacementId!.isNotEmpty) {
      return 'Training in Progress';
    }
    if (isTrainingEligible) {
      return 'Training Period (6 Months)';
    }

    if (currentSemesterNumber != null) {
      if (currentSemesterNumber! > totalAcademicSemesters) {
        return 'Training Period (6 Months)';
      }
      return 'Semester $currentSemesterNumber';
    }

    // Time-based calculation from join date
    final months = elapsedMonthsFromJoining;
    if (months < 6) return 'Semester 1';
    if (months < 12) return 'Semester 2';
    if (months < 18) return 'Semester 3';
    if (months < 24) return 'Semester 4';

    if (displayProgrammeCode == 'HNDA') {
      if (months < 30) return 'Semester 5';
      if (months < 36) return 'Semester 6';
      if (months < 42) return 'Semester 7';
      if (months < 48) return 'Semester 8';
      return 'Training Period (6 Months)';
    }

    return 'Training Period (6 Months)';
  }

  /// Initials for avatar placeholder
  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  Uint8List? _cachedPhotoBytes;
  bool _hasDecodedPhoto = false;

  /// Safely decoded image bytes with support for raw base64 and data URI prefixes.
  /// Memoized so base64 decoding runs only once per student instance instead of on every frame/rebuild.
  Uint8List? get photoBytes {
    if (_hasDecodedPhoto) return _cachedPhotoBytes;
    _hasDecodedPhoto = true;
    if (faceImageBase64.trim().isEmpty) return null;
    try {
      final clean = faceImageBase64.contains(',')
          ? faceImageBase64.split(',').last
          : faceImageBase64;
      _cachedPhotoBytes = base64Decode(clean.trim());
      return _cachedPhotoBytes;
    } catch (_) {
      return null;
    }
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
