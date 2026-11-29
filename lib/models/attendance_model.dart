import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a lecture or lab attendance session
class AttendanceSession {
  final String id;
  final String department;
  final String batch;
  final String academicYear;
  final String semester;
  final String subjectCode;
  final String subjectName;
  final String date; // YYYY-MM-DD
  final DateTime startTime;
  final int presentCount;
  final int totalStudents;
  final bool isOpen;

  AttendanceSession({
    required this.id,
    required this.department,
    required this.batch,
    required this.academicYear,
    required this.semester,
    required this.subjectCode,
    required this.subjectName,
    required this.date,
    required this.startTime,
    this.presentCount = 0,
    this.totalStudents = 0,
    this.isOpen = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'department': department,
      'batch': batch,
      'academicYear': academicYear,
      'semester': semester,
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'date': date,
      'startTime': Timestamp.fromDate(startTime),
      'presentCount': presentCount,
      'totalStudents': totalStudents,
      'isOpen': isOpen,
    };
  }

  factory AttendanceSession.fromMap(String id, Map<String, dynamic> map) {
    return AttendanceSession(
      id: id,
      department: map['department'] ?? '',
      batch: map['batch'] ?? '',
      academicYear: map['academicYear'] ?? '',
      semester: map['semester'] ?? '',
      subjectCode: map['subjectCode'] ?? '',
      subjectName: map['subjectName'] ?? '',
      date: map['date'] ?? '',
      startTime: (map['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      presentCount: (map['presentCount'] as num?)?.toInt() ?? 0,
      totalStudents: (map['totalStudents'] as num?)?.toInt() ?? 0,
      isOpen: map['isOpen'] ?? true,
    );
  }
}

/// Represents an individual student check-in record within a session
class AttendanceRecord {
  final String id;
  final String sessionId;
  final String studentId;
  final String regNumber;
  final String studentName;
  final DateTime timestamp;
  final String status; // 'Present', 'Late', 'Absent'
  final String method; // 'Face', 'QR', 'Manual'
  final double confidence;

  AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.regNumber,
    required this.studentName,
    required this.timestamp,
    this.status = 'Present',
    this.method = 'Face',
    this.confidence = 100.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'studentId': studentId,
      'regNumber': regNumber.toUpperCase(),
      'studentName': studentName,
      'timestamp': Timestamp.fromDate(timestamp),
      'status': status,
      'method': method,
      'confidence': confidence,
    };
  }

  factory AttendanceRecord.fromMap(String id, Map<String, dynamic> map) {
    return AttendanceRecord(
      id: id,
      sessionId: map['sessionId'] ?? '',
      studentId: map['studentId'] ?? '',
      regNumber: map['regNumber'] ?? '',
      studentName: map['studentName'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: map['status'] ?? 'Present',
      method: map['method'] ?? 'Face',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 100.0,
    );
  }
}

/// Evaluates attendance for the mandatory 80% SLIATE exam eligibility rule
class StudentAttendanceStats {
  final String regNumber;
  final int totalSessions;
  final int attendedSessions;

  StudentAttendanceStats({
    required this.regNumber,
    required this.totalSessions,
    required this.attendedSessions,
  });

  double get percentage {
    if (totalSessions == 0) return 100.0;
    return (attendedSessions / totalSessions) * 100.0;
  }

  bool get isExamEligible => percentage >= 80.0;
}
