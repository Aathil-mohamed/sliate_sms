import 'package:cloud_firestore/cloud_firestore.dart';

class SubjectGrade {
  final String subjectCode;
  final String subjectName;
  final double marks;
  final String grade;
  final String status; // 'Pass', 'Fail'

  SubjectGrade({
    required this.subjectCode,
    required this.subjectName,
    required this.marks,
    required this.grade,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'marks': marks,
      'grade': grade,
      'status': status,
    };
  }

  factory SubjectGrade.fromMap(Map<String, dynamic> map) {
    return SubjectGrade(
      subjectCode: map['subjectCode'] ?? '',
      subjectName: map['subjectName'] ?? '',
      marks: (map['marks'] as num?)?.toDouble() ?? 0.0,
      grade: map['grade'] ?? '',
      status: map['status'] ?? 'Pass',
    );
  }
}

class StudentSemesterResult {
  final String id;
  final String regNumber;
  final String studentName;
  final String department;
  final String academicYear;
  final String semester;
  final String batch; // Added for batch-based result categorization
  final List<SubjectGrade> subjectGrades;
  final double? gpa;
  final DateTime uploadedAt;

  StudentSemesterResult({
    required this.id,
    required this.regNumber,
    required this.studentName,
    required this.department,
    required this.academicYear,
    required this.semester,
    required this.batch,
    required this.subjectGrades,
    this.gpa,
    required this.uploadedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'regNumber': regNumber,
      'studentName': studentName,
      'department': department,
      'academicYear': academicYear,
      'semester': semester,
      'batch': batch,
      'subjectGrades': subjectGrades.map((e) => e.toMap()).toList(),
      'gpa': gpa,
      'uploadedAt': uploadedAt,
    };
  }

  factory StudentSemesterResult.fromMap(String id, Map<String, dynamic> map) {
    var gradesList = map['subjectGrades'] as List<dynamic>? ?? [];
    List<SubjectGrade> grades = gradesList
        .map((e) => SubjectGrade.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    DateTime uploadedAt;
    if (map['uploadedAt'] is Timestamp) {
      uploadedAt = (map['uploadedAt'] as Timestamp).toDate();
    } else if (map['uploadedAt'] is DateTime) {
      uploadedAt = map['uploadedAt'];
    } else {
      uploadedAt = DateTime.now();
    }

    // Default to '2024' or parse from academicYear/regNumber if batch is missing
    String resultBatch = map['batch'] ?? '';
    if (resultBatch.isEmpty) {
      final reg = (map['regNumber'] ?? '').toString();
      final regMatch = RegExp(r'/(\d{4})/').firstMatch(reg);
      if (regMatch != null) {
        resultBatch = regMatch.group(1)!;
      } else {
        resultBatch = '2024';
      }
    }

    return StudentSemesterResult(
      id: id,
      regNumber: map['regNumber'] ?? '',
      studentName: map['studentName'] ?? '',
      department: map['department'] ?? '',
      academicYear: map['academicYear'] ?? '',
      semester: map['semester'] ?? '',
      batch: resultBatch,
      subjectGrades: grades,
      gpa: (map['gpa'] as num?)?.toDouble(),
      uploadedAt: uploadedAt,
    );
  }
}

class ExamResultFile {
  final String id;
  final String fileName;
  final String fileData; // Base64
  final String fileType; // 'pdf', 'xlsx', 'xls', 'csv'
  final String department;
  final String academicYear;
  final String semester;
  final String batch; // Added for batch-based result categorization
  final DateTime uploadedAt;

  ExamResultFile({
    required this.id,
    required this.fileName,
    required this.fileData,
    required this.fileType,
    required this.department,
    required this.academicYear,
    required this.semester,
    required this.batch,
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
      'batch': batch,
      'uploadedAt': uploadedAt,
    };
  }

  factory ExamResultFile.fromMap(String id, Map<String, dynamic> map) {
    DateTime uploadedAt;
    if (map['uploadedAt'] is Timestamp) {
      uploadedAt = (map['uploadedAt'] as Timestamp).toDate();
    } else if (map['uploadedAt'] is DateTime) {
      uploadedAt = map['uploadedAt'];
    } else {
      uploadedAt = DateTime.now();
    }

    return ExamResultFile(
      id: id,
      fileName: map['fileName'] ?? '',
      fileData: map['fileData'] ?? '',
      fileType: map['fileType'] ?? '',
      department: map['department'] ?? '',
      academicYear: map['academicYear'] ?? '',
      semester: map['semester'] ?? '',
      batch: map['batch'] ?? '2024',
      uploadedAt: uploadedAt,
    );
  }
}
