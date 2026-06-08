import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceRecord {
  String id;
  String studentId;
  String studentName;
  String regNumber;
  DateTime date;
  DateTime timestamp;
  String status;
  double confidence;

  AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.regNumber,
    required this.date,
    required this.timestamp,
    required this.status,
    this.confidence = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'regNumber': regNumber,
      'date': date,
      'timestamp': timestamp,
      'status': status,
      'confidence': confidence,
    };
  }

  static DateTime _parseFirestoreDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  factory AttendanceRecord.fromMap(String id, Map<String, dynamic> map) {
    return AttendanceRecord(
      id: id,
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      regNumber: map['regNumber'] ?? '',
      date: _parseFirestoreDate(map['date']),
      timestamp: _parseFirestoreDate(map['timestamp']),
      status: map['status'] ?? 'absent',
      confidence: (map['confidence'] ?? 0.0).toDouble(),
    );
  }
}
