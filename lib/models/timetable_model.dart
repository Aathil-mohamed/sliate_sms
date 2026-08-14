import 'package:cloud_firestore/cloud_firestore.dart';

class TimetableSlot {
  final String day; // 'Monday', 'Tuesday', etc.
  final String time; // '08.30 - 09.30'
  final String subjectCode;
  final String subjectName;
  final String lecturer;
  final String classroom;

  TimetableSlot({
    required this.day,
    required this.time,
    required this.subjectCode,
    required this.subjectName,
    required this.lecturer,
    required this.classroom,
  });

  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'time': time,
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'lecturer': lecturer,
      'classroom': classroom,
    };
  }

  factory TimetableSlot.fromMap(Map<String, dynamic> map) {
    return TimetableSlot(
      day: map['day'] ?? '',
      time: map['time'] ?? '',
      subjectCode: map['subjectCode'] ?? '',
      subjectName: map['subjectName'] ?? '',
      lecturer: map['lecturer'] ?? '',
      classroom: map['classroom'] ?? '',
    );
  }
}

class TimetableData {
  final String id;
  final String department;
  final String academicYear;
  final String semester;
  final List<TimetableSlot> slots;
  final DateTime uploadedAt;

  TimetableData({
    required this.id,
    required this.department,
    required this.academicYear,
    required this.semester,
    required this.slots,
    required this.uploadedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'department': department,
      'academicYear': academicYear,
      'semester': semester,
      'slots': slots.map((e) => e.toMap()).toList(),
      'uploadedAt': uploadedAt,
    };
  }

  factory TimetableData.fromMap(String id, Map<String, dynamic> map) {
    var slotsList = map['slots'] as List<dynamic>? ?? [];
    List<TimetableSlot> slots = slotsList
        .map((e) => TimetableSlot.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    DateTime uploadedAt;
    if (map['uploadedAt'] is Timestamp) {
      uploadedAt = (map['uploadedAt'] as Timestamp).toDate();
    } else if (map['uploadedAt'] is DateTime) {
      uploadedAt = map['uploadedAt'];
    } else {
      uploadedAt = DateTime.now();
    }

    return TimetableData(
      id: id,
      department: map['department'] ?? '',
      academicYear: map['academicYear'] ?? '',
      semester: map['semester'] ?? '',
      slots: slots,
      uploadedAt: uploadedAt,
    );
  }
}

class TimetableFile {
  final String id;
  final String fileName;
  final String fileData; // Base64
  final String fileType; // 'pdf', 'xlsx', 'xls', 'png', 'jpeg', etc.
  final String department;
  final String academicYear;
  final String semester;
  final DateTime uploadedAt;

  TimetableFile({
    required this.id,
    required this.fileName,
    required this.fileData,
    required this.fileType,
    required this.department,
    required this.academicYear,
    required this.semester,
    required this.uploadedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'fileName': fileName,
      'fileData': fileData,
      'fileType': fileType,
      'department': department,
      'academicYear': academicYear,
      'semester': semester,
      'uploadedAt': uploadedAt,
    };
  }

  factory TimetableFile.fromMap(String id, Map<String, dynamic> map) {
    DateTime uploadedAt;
    if (map['uploadedAt'] is Timestamp) {
      uploadedAt = (map['uploadedAt'] as Timestamp).toDate();
    } else if (map['uploadedAt'] is DateTime) {
      uploadedAt = map['uploadedAt'];
    } else {
      uploadedAt = DateTime.now();
    }

    return TimetableFile(
      id: id,
      fileName: map['fileName'] ?? '',
      fileData: map['fileData'] ?? '',
      fileType: map['fileType'] ?? '',
      department: map['department'] ?? '',
      academicYear: map['academicYear'] ?? '',
      semester: map['semester'] ?? '',
      uploadedAt: uploadedAt,
    );
  }
}
