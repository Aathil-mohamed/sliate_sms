import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the configuration for a specific semester in a programme.
class SemesterStructureConfig {
  final int semesterNumber; // 1 to 8
  final int academicYear; // 1 to 4
  final String scheduleType; // 'Weekday', 'Weekend', 'Evening'
  final String title; // 'Year 1 - Semester 1'
  final List<String> coreSubjectCodes;

  SemesterStructureConfig({
    required this.semesterNumber,
    required this.academicYear,
    required this.scheduleType,
    required this.title,
    this.coreSubjectCodes = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'semesterNumber': semesterNumber,
      'academicYear': academicYear,
      'scheduleType': scheduleType,
      'title': title,
      'coreSubjectCodes': coreSubjectCodes,
    };
  }

  factory SemesterStructureConfig.fromMap(Map<String, dynamic> map) {
    return SemesterStructureConfig(
      semesterNumber: (map['semesterNumber'] as num?)?.toInt() ?? 1,
      academicYear: (map['academicYear'] as num?)?.toInt() ?? 1,
      scheduleType: map['scheduleType'] ?? 'Weekday',
      title: map['title'] ?? 'Semester ${(map['semesterNumber'] ?? 1)}',
      coreSubjectCodes: (map['coreSubjectCodes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

/// Represents the configurable structure of an academic programme at SLIATE ATI.
/// Completely data-driven to eliminate hardcoding across HNDIT, HNDE, and HNDA.
class ProgrammeConfig {
  final String id; // document ID or programme code: 'HNDIT-FT', 'HNDE-FT', 'HNDA-FT', etc.
  final String code; // 'HNDIT', 'HNDE', 'HNDA'
  final String title; // 'Higher National Diploma in Information Technology'
  final String department; // 'HND IT', 'HND E', 'HND A'
  final String studyMode; // 'Full-Time', 'Part-Time'
  final int totalAcademicYears; // 2 for HNDIT/HNDE, 4 for HNDA
  final int totalSemesters; // 4 for HNDIT/HNDE, 8 for HNDA
  final bool hasIndustrialTraining; // true
  final int trainingDurationMonths; // 6
  final int trainingEligibleAfterSemester; // 4 for IT/E, 4 or 6 for A
  final String trainingSpecialization; // e.g., 'IT Industrial Training'
  final String defaultSchedule; // 'Weekday', 'Weekend', 'Hybrid'
  final List<SemesterStructureConfig> semesters;
  final DateTime? updatedAt;

  ProgrammeConfig({
    required this.id,
    required this.code,
    required this.title,
    required this.department,
    this.studyMode = 'Full-Time',
    required this.totalAcademicYears,
    required this.totalSemesters,
    this.hasIndustrialTraining = true,
    this.trainingDurationMonths = 6,
    required this.trainingEligibleAfterSemester,
    required this.trainingSpecialization,
    this.defaultSchedule = 'Weekday',
    required this.semesters,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'title': title,
      'department': department,
      'studyMode': studyMode,
      'totalAcademicYears': totalAcademicYears,
      'totalSemesters': totalSemesters,
      'hasIndustrialTraining': hasIndustrialTraining,
      'trainingDurationMonths': trainingDurationMonths,
      'trainingEligibleAfterSemester': trainingEligibleAfterSemester,
      'trainingSpecialization': trainingSpecialization,
      'defaultSchedule': defaultSchedule,
      'semesters': semesters.map((s) => s.toMap()).toList(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  factory ProgrammeConfig.fromMap(String id, Map<String, dynamic> map) {
    final semList = map['semesters'] as List<dynamic>? ?? [];
    final semesters = semList
        .map((s) => SemesterStructureConfig.fromMap(Map<String, dynamic>.from(s)))
        .toList();

    DateTime? updated;
    if (map['updatedAt'] is Timestamp) {
      updated = (map['updatedAt'] as Timestamp).toDate();
    } else if (map['updatedAt'] is DateTime) {
      updated = map['updatedAt'];
    }

    return ProgrammeConfig(
      id: id,
      code: map['code'] ?? '',
      title: map['title'] ?? '',
      department: map['department'] ?? '',
      studyMode: map['studyMode'] ?? 'Full-Time',
      totalAcademicYears: (map['totalAcademicYears'] as num?)?.toInt() ?? 2,
      totalSemesters: (map['totalSemesters'] as num?)?.toInt() ?? 4,
      hasIndustrialTraining: map['hasIndustrialTraining'] ?? true,
      trainingDurationMonths: (map['trainingDurationMonths'] as num?)?.toInt() ?? 6,
      trainingEligibleAfterSemester:
          (map['trainingEligibleAfterSemester'] as num?)?.toInt() ?? 4,
      trainingSpecialization: map['trainingSpecialization'] ?? '',
      defaultSchedule: map['defaultSchedule'] ?? 'Weekday',
      semesters: semesters,
      updatedAt: updated,
    );
  }

  // ── Default Institutional SLIATE ATI Configurations ───────────────────────

  static ProgrammeConfig defaultHnditFullTime() {
    return ProgrammeConfig(
      id: 'HNDIT-FT',
      code: 'HNDIT',
      title: 'Higher National Diploma in Information Technology',
      department: 'HND IT',
      studyMode: 'Full-Time',
      totalAcademicYears: 2,
      totalSemesters: 4,
      hasIndustrialTraining: true,
      trainingDurationMonths: 6,
      trainingEligibleAfterSemester: 4,
      trainingSpecialization: 'IT Industrial Training & Software Placement',
      defaultSchedule: 'Weekday',
      semesters: [
        SemesterStructureConfig(semesterNumber: 1, academicYear: 1, scheduleType: 'Weekday', title: 'Year 1 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 2, academicYear: 1, scheduleType: 'Weekday', title: 'Year 1 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 3, academicYear: 2, scheduleType: 'Weekday', title: 'Year 2 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 4, academicYear: 2, scheduleType: 'Weekday', title: 'Year 2 - Semester 2'),
      ],
    );
  }

  static ProgrammeConfig defaultHndeFullTime() {
    return ProgrammeConfig(
      id: 'HNDE-FT',
      code: 'HNDE',
      title: 'Higher National Diploma in English',
      department: 'HND E',
      studyMode: 'Full-Time',
      totalAcademicYears: 2,
      totalSemesters: 4,
      hasIndustrialTraining: true,
      trainingDurationMonths: 6,
      trainingEligibleAfterSemester: 4,
      trainingSpecialization: 'English Language In-Plant / School Teaching Placement',
      defaultSchedule: 'Weekday',
      semesters: [
        SemesterStructureConfig(semesterNumber: 1, academicYear: 1, scheduleType: 'Weekday', title: 'Year 1 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 2, academicYear: 1, scheduleType: 'Weekday', title: 'Year 1 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 3, academicYear: 2, scheduleType: 'Weekday', title: 'Year 2 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 4, academicYear: 2, scheduleType: 'Weekday', title: 'Year 2 - Semester 2'),
      ],
    );
  }

  static ProgrammeConfig defaultHndePartTime() {
    return ProgrammeConfig(
      id: 'HNDE-PT',
      code: 'HNDE',
      title: 'Higher National Diploma in English (Part-Time)',
      department: 'HND E',
      studyMode: 'Part-Time',
      totalAcademicYears: 2,
      totalSemesters: 4,
      hasIndustrialTraining: false, // Part-time follows separate arrangement
      trainingDurationMonths: 0,
      trainingEligibleAfterSemester: 4,
      trainingSpecialization: 'Part-Time Professional Project Arrangement',
      defaultSchedule: 'Weekend',
      semesters: [
        SemesterStructureConfig(semesterNumber: 1, academicYear: 1, scheduleType: 'Weekend', title: 'Year 1 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 2, academicYear: 1, scheduleType: 'Weekend', title: 'Year 1 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 3, academicYear: 2, scheduleType: 'Weekend', title: 'Year 2 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 4, academicYear: 2, scheduleType: 'Weekend', title: 'Year 2 - Semester 2'),
      ],
    );
  }

  static ProgrammeConfig defaultHndaFullTime() {
    return ProgrammeConfig(
      id: 'HNDA-FT',
      code: 'HNDA',
      title: 'Higher National Diploma in Accountancy',
      department: 'HND A',
      studyMode: 'Full-Time',
      totalAcademicYears: 4,
      totalSemesters: 8,
      hasIndustrialTraining: true,
      trainingDurationMonths: 6,
      trainingEligibleAfterSemester: 4, // Eligible from 2nd year completion or final year
      trainingSpecialization: 'Accounting & Auditing Industrial Placement',
      defaultSchedule: 'Hybrid',
      semesters: [
        SemesterStructureConfig(semesterNumber: 1, academicYear: 1, scheduleType: 'Weekday', title: 'Year 1 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 2, academicYear: 1, scheduleType: 'Weekday', title: 'Year 1 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 3, academicYear: 2, scheduleType: 'Weekday', title: 'Year 2 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 4, academicYear: 2, scheduleType: 'Weekday', title: 'Year 2 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 5, academicYear: 3, scheduleType: 'Weekend', title: 'Year 3 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 6, academicYear: 3, scheduleType: 'Weekend', title: 'Year 3 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 7, academicYear: 4, scheduleType: 'Weekend', title: 'Year 4 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 8, academicYear: 4, scheduleType: 'Weekend', title: 'Year 4 - Semester 2'),
      ],
    );
  }

  static ProgrammeConfig defaultHndaPartTime() {
    return ProgrammeConfig(
      id: 'HNDA-PT',
      code: 'HNDA',
      title: 'Higher National Diploma in Accountancy (Part-Time)',
      department: 'HND A',
      studyMode: 'Part-Time',
      totalAcademicYears: 4,
      totalSemesters: 8,
      hasIndustrialTraining: true,
      trainingDurationMonths: 6,
      trainingEligibleAfterSemester: 4,
      trainingSpecialization: 'Accounting Professional Practice & Project',
      defaultSchedule: 'Weekend',
      semesters: [
        SemesterStructureConfig(semesterNumber: 1, academicYear: 1, scheduleType: 'Weekend', title: 'Year 1 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 2, academicYear: 1, scheduleType: 'Weekend', title: 'Year 1 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 3, academicYear: 2, scheduleType: 'Weekend', title: 'Year 2 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 4, academicYear: 2, scheduleType: 'Weekend', title: 'Year 2 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 5, academicYear: 3, scheduleType: 'Weekend', title: 'Year 3 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 6, academicYear: 3, scheduleType: 'Weekend', title: 'Year 3 - Semester 2'),
        SemesterStructureConfig(semesterNumber: 7, academicYear: 4, scheduleType: 'Weekend', title: 'Year 4 - Semester 1'),
        SemesterStructureConfig(semesterNumber: 8, academicYear: 4, scheduleType: 'Weekend', title: 'Year 4 - Semester 2'),
      ],
    );
  }

  static List<ProgrammeConfig> initialDefaults() {
    return [
      defaultHnditFullTime(),
      defaultHndeFullTime(),
      defaultHndePartTime(),
      defaultHndaFullTime(),
      defaultHndaPartTime(),
    ];
  }
}
