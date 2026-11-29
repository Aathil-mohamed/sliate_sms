import 'package:cloud_firestore/cloud_firestore.dart';

/// Comprehensive individual subject status and attempt tracker for a student.
/// Supports non-destructive repeat examinations: passing a repeat marks the subject
/// as 'Passed' while strictly preserving previous attempt audit logs.
class StudentSubjectRecord {
  final String id;
  final String studentId;
  final String regNumber;
  final String subjectCode;
  final String subjectName;
  final int semesterNumber;

  /// Official subject status:
  /// 'Not Registered', 'Registered', 'In Progress', 'Examination Pending',
  /// 'Passed', 'Failed', 'Repeat Required', 'Exempted'
  final String status;

  final double? finalMarks;
  final String? finalGrade;
  final int attemptCount;
  final List<Map<String, dynamic>> attemptHistory;
  final DateTime? lastEvaluatedAt;

  StudentSubjectRecord({
    required this.id,
    required this.studentId,
    required this.regNumber,
    required this.subjectCode,
    required this.subjectName,
    required this.semesterNumber,
    this.status = 'Registered',
    this.finalMarks,
    this.finalGrade,
    this.attemptCount = 1,
    this.attemptHistory = const [],
    this.lastEvaluatedAt,
  });

  bool get isPassed => status == 'Passed' || status == 'Exempted';
  bool get isFailedOrRepeat => status == 'Failed' || status == 'Repeat Required';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentId': studentId,
      'regNumber': regNumber,
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'semesterNumber': semesterNumber,
      'status': status,
      if (finalMarks != null) 'finalMarks': finalMarks,
      if (finalGrade != null) 'finalGrade': finalGrade,
      'attemptCount': attemptCount,
      'attemptHistory': attemptHistory,
      if (lastEvaluatedAt != null) 'lastEvaluatedAt': lastEvaluatedAt,
    };
  }

  factory StudentSubjectRecord.fromMap(String id, Map<String, dynamic> map) {
    DateTime? parseDate(dynamic d) {
      if (d is Timestamp) return d.toDate();
      if (d is DateTime) return d;
      if (d is String && d.isNotEmpty) return DateTime.tryParse(d);
      return null;
    }

    final historyList = map['attemptHistory'] as List<dynamic>? ?? [];
    final history = historyList
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return StudentSubjectRecord(
      id: id,
      studentId: map['studentId'] ?? '',
      regNumber: map['regNumber'] ?? '',
      subjectCode: map['subjectCode'] ?? '',
      subjectName: map['subjectName'] ?? '',
      semesterNumber: (map['semesterNumber'] as num?)?.toInt() ?? 1,
      status: map['status'] ?? 'Registered',
      finalMarks: (map['finalMarks'] as num?)?.toDouble(),
      finalGrade: map['finalGrade'],
      attemptCount: (map['attemptCount'] as num?)?.toInt() ?? 1,
      attemptHistory: history,
      lastEvaluatedAt: parseDate(map['lastEvaluatedAt']),
    );
  }
}
