import 'package:cloud_firestore/cloud_firestore.dart';

/// Weekly diary entry logged by a student during industrial / in-plant training.
class TrainingDiaryEntry {
  final String id;
  final String placementId;
  final int weekNumber;
  final DateTime date;
  final String tasksSummary;
  final String skillsAcquired;
  final String supervisorFeedback;
  final bool isApproved;
  final DateTime createdAt;

  TrainingDiaryEntry({
    required this.id,
    required this.placementId,
    required this.weekNumber,
    required this.date,
    required this.tasksSummary,
    this.skillsAcquired = '',
    this.supervisorFeedback = '',
    this.isApproved = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'placementId': placementId,
      'weekNumber': weekNumber,
      'date': date,
      'tasksSummary': tasksSummary,
      'skillsAcquired': skillsAcquired,
      'supervisorFeedback': supervisorFeedback,
      'isApproved': isApproved,
      'createdAt': createdAt,
    };
  }

  factory TrainingDiaryEntry.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic d) {
      if (d is Timestamp) return d.toDate();
      if (d is DateTime) return d;
      if (d is String && d.isNotEmpty) return DateTime.tryParse(d) ?? DateTime.now();
      return DateTime.now();
    }

    return TrainingDiaryEntry(
      id: map['id'] ?? '',
      placementId: map['placementId'] ?? '',
      weekNumber: (map['weekNumber'] as num?)?.toInt() ?? 1,
      date: parseDate(map['date']),
      tasksSummary: map['tasksSummary'] ?? '',
      skillsAcquired: map['skillsAcquired'] ?? '',
      supervisorFeedback: map['supervisorFeedback'] ?? '',
      isApproved: map['isApproved'] ?? false,
      createdAt: parseDate(map['createdAt']),
    );
  }
}

/// Periodic progress report or final comprehensive training report.
class TrainingReport {
  final String id;
  final String placementId;
  final String reportTitle;
  final String reportType; // 'Monthly Progress', 'Mid-Term Report', 'Final Training Report'
  final String fileUrlOrData; // Base64 or download URL
  final DateTime submittedAt;
  final double? score; // Marks (0-100)
  final String? remarks;
  final String status; // 'Submitted', 'Under Review', 'Approved', 'Needs Revision'

  TrainingReport({
    required this.id,
    required this.placementId,
    required this.reportTitle,
    this.reportType = 'Monthly Progress',
    this.fileUrlOrData = '',
    required this.submittedAt,
    this.score,
    this.remarks,
    this.status = 'Submitted',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'placementId': placementId,
      'reportTitle': reportTitle,
      'reportType': reportType,
      'fileUrlOrData': fileUrlOrData,
      'submittedAt': submittedAt,
      if (score != null) 'score': score,
      if (remarks != null) 'remarks': remarks,
      'status': status,
    };
  }

  factory TrainingReport.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic d) {
      if (d is Timestamp) return d.toDate();
      if (d is DateTime) return d;
      if (d is String && d.isNotEmpty) return DateTime.tryParse(d) ?? DateTime.now();
      return DateTime.now();
    }

    return TrainingReport(
      id: map['id'] ?? '',
      placementId: map['placementId'] ?? '',
      reportTitle: map['reportTitle'] ?? '',
      reportType: map['reportType'] ?? 'Monthly Progress',
      fileUrlOrData: map['fileUrlOrData'] ?? '',
      submittedAt: parseDate(map['submittedAt']),
      score: (map['score'] as num?)?.toDouble(),
      remarks: map['remarks'],
      status: map['status'] ?? 'Submitted',
    );
  }
}

/// Official Industrial / In-Plant Training Placement Record for SLIATE ATI students.
class TrainingPlacement {
  final String id;
  final String studentId;
  final String regNumber;
  final String studentName;
  final String programmeCode; // HNDIT, HNDE, HNDA
  final String department; // HND IT, HND E, HND A
  final String studyMode; // Full-Time, Part-Time

  // Organisation / Company details
  final String organisationName;
  final String organisationAddress;
  final String industrySector;

  // External Supervisor details
  final String supervisorName;
  final String supervisorDesignation;
  final String supervisorEmail;
  final String supervisorPhone;

  // Internal Academic Coordinator / Supervisor
  final String? internalSupervisorName;

  // Timeline
  final DateTime? startDate;
  final DateTime? expectedEndDate;
  final DateTime? actualEndDate;
  final int durationMonths; // usually 6

  // Lifecycle Status:
  // 'Eligible' -> 'Registered' -> 'In Progress' -> 'Evaluation Pending' -> 'Completed' -> 'Terminated'
  final String status;

  // Evaluation & Final Grading
  final double? evaluationMarks; // 0 - 100
  final String? evaluationGrade; // 'Distinction', 'Merit', 'Pass', 'Fail'
  final String? completionNotes;
  final String? verifiedByAdminId;
  final DateTime? verifiedAt;

  // Embedded or sub-collection entries
  final List<TrainingDiaryEntry> diaryEntries;
  final List<TrainingReport> reports;

  TrainingPlacement({
    required this.id,
    required this.studentId,
    required this.regNumber,
    required this.studentName,
    required this.programmeCode,
    required this.department,
    this.studyMode = 'Full-Time',
    required this.organisationName,
    this.organisationAddress = '',
    this.industrySector = '',
    required this.supervisorName,
    this.supervisorDesignation = '',
    this.supervisorEmail = '',
    this.supervisorPhone = '',
    this.internalSupervisorName,
    this.startDate,
    this.expectedEndDate,
    this.actualEndDate,
    this.durationMonths = 6,
    this.status = 'Registered',
    this.evaluationMarks,
    this.evaluationGrade,
    this.completionNotes,
    this.verifiedByAdminId,
    this.verifiedAt,
    this.diaryEntries = const [],
    this.reports = const [],
  });

  // ── Convenience Helpers ───────────────────────────────────────────────────

  bool get isInProgress => status == 'In Progress' || status == 'Registered';
  bool get isCompleted => status == 'Completed';
  bool get isEvaluationPending => status == 'Evaluation Pending';

  /// Calculate completed months based on start date and current date (capped at durationMonths)
  double get completedMonths {
    if (startDate == null) return 0.0;
    final end = actualEndDate ?? DateTime.now();
    final days = end.difference(startDate!).inDays;
    final months = days / 30.4375;
    return months.clamp(0.0, durationMonths.toDouble());
  }

  /// Completion percentage from 0.0 to 1.0
  double get progressPercentage {
    if (isCompleted) return 1.0;
    if (durationMonths <= 0) return 1.0;
    return (completedMonths / durationMonths).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'regNumber': regNumber,
      'studentName': studentName,
      'programmeCode': programmeCode,
      'department': department,
      'studyMode': studyMode,
      'organisationName': organisationName,
      'organisationAddress': organisationAddress,
      'industrySector': industrySector,
      'supervisorName': supervisorName,
      'supervisorDesignation': supervisorDesignation,
      'supervisorEmail': supervisorEmail,
      'supervisorPhone': supervisorPhone,
      if (internalSupervisorName != null) 'internalSupervisorName': internalSupervisorName,
      if (startDate != null) 'startDate': startDate,
      if (expectedEndDate != null) 'expectedEndDate': expectedEndDate,
      if (actualEndDate != null) 'actualEndDate': actualEndDate,
      'durationMonths': durationMonths,
      'status': status,
      if (evaluationMarks != null) 'evaluationMarks': evaluationMarks,
      if (evaluationGrade != null) 'evaluationGrade': evaluationGrade,
      if (completionNotes != null) 'completionNotes': completionNotes,
      if (verifiedByAdminId != null) 'verifiedByAdminId': verifiedByAdminId,
      if (verifiedAt != null) 'verifiedAt': verifiedAt,
      'diaryEntries': diaryEntries.map((e) => e.toMap()).toList(),
      'reports': reports.map((e) => e.toMap()).toList(),
    };
  }

  static DateTime? _parseDate(dynamic d) {
    if (d == null) return null;
    if (d is Timestamp) return d.toDate();
    if (d is DateTime) return d;
    if (d is String && d.isNotEmpty) return DateTime.tryParse(d);
    return null;
  }

  factory TrainingPlacement.fromMap(String id, Map<String, dynamic> map) {
    final diaryList = map['diaryEntries'] as List<dynamic>? ?? [];
    final diaries = diaryList
        .map((e) => TrainingDiaryEntry.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    final reportList = map['reports'] as List<dynamic>? ?? [];
    final reports = reportList
        .map((e) => TrainingReport.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    return TrainingPlacement(
      id: id,
      studentId: map['studentId'] ?? '',
      regNumber: map['regNumber'] ?? '',
      studentName: map['studentName'] ?? '',
      programmeCode: map['programmeCode'] ?? 'HNDIT',
      department: map['department'] ?? 'HND IT',
      studyMode: map['studyMode'] ?? 'Full-Time',
      organisationName: map['organisationName'] ?? '',
      organisationAddress: map['organisationAddress'] ?? '',
      industrySector: map['industrySector'] ?? '',
      supervisorName: map['supervisorName'] ?? '',
      supervisorDesignation: map['supervisorDesignation'] ?? '',
      supervisorEmail: map['supervisorEmail'] ?? '',
      supervisorPhone: map['supervisorPhone'] ?? '',
      internalSupervisorName: map['internalSupervisorName'],
      startDate: _parseDate(map['startDate']),
      expectedEndDate: _parseDate(map['expectedEndDate']),
      actualEndDate: _parseDate(map['actualEndDate']),
      durationMonths: (map['durationMonths'] as num?)?.toInt() ?? 6,
      status: map['status'] ?? 'Registered',
      evaluationMarks: (map['evaluationMarks'] as num?)?.toDouble(),
      evaluationGrade: map['evaluationGrade'],
      completionNotes: map['completionNotes'],
      verifiedByAdminId: map['verifiedByAdminId'],
      verifiedAt: _parseDate(map['verifiedAt']),
      diaryEntries: diaries,
      reports: reports,
    );
  }
}
