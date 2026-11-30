import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/admin_model.dart';
import '../models/id_card_template_model.dart';
import '../models/subject_model.dart';
import '../models/exam_result_model.dart';
import '../models/timetable_model.dart';
import '../models/attendance_model.dart';
import '../core/constants.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ══════════════════════════════════════════════════════════════════════════
  // STUDENT CRUD
  // ══════════════════════════════════════════════════════════════════════════

  Future<String> addStudent(Student student) async {
    try {
      final docRef =
          await _firestore.collection('students').add(student.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add student: $e');
    }
  }

  Future<void> updateStudent(Student student) async {
    try {
      await _firestore
          .collection('students')
          .doc(student.id)
          .update(student.toMap());
    } catch (e) {
      throw Exception('Failed to update student: $e');
    }
  }

  /// Optimized update method that excludes large faceImageBase64 and faceFeatures payload
  /// for lightning-fast edits of text fields.
  Future<void> updateStudentDetails(Student student) async {
    try {
      await _firestore.collection('students').doc(student.id).update({
        'name': student.name,
        'regNumber': student.regNumber.toUpperCase(),
        'course': student.course,
        'nicNumber': student.nicNumber,
        'dateOfBirth': student.dateOfBirth != null ? Timestamp.fromDate(student.dateOfBirth!) : null,
        'gender': student.gender,
        'phone': student.phone,
        'email': student.email,
        'address': student.address,
        'parentName': student.parentName,
        'emergencyContact': student.emergencyContact,
        'department': student.department,
        'academicYear': student.academicYear,
        'batch': student.batch,
        'admissionDate': student.admissionDate != null ? Timestamp.fromDate(student.admissionDate!) : null,
        'status': student.status,
        'programmeCode': student.programmeCode,
        'studyMode': student.studyMode,
        'currentSemesterNumber': student.currentSemesterNumber,
        'currentYearNumber': student.currentYearNumber,
        'academicStatus': student.academicStatus,
        'trainingPlacementId': student.trainingPlacementId,
        'isTrainingEligible': student.isTrainingEligible,
        'isTrainingCompleted': student.isTrainingCompleted,
        'isProgrammeCompleted': student.isProgrammeCompleted,
        'failedSubjectCodes': student.failedSubjectCodes,
        'specialisation': student.specialisation,
        'selectedElectiveCodes': student.selectedElectiveCodes,
        'programmeCompletionStatus': student.programmeCompletionStatus,
        'outstandingRequirements': student.outstandingRequirements,
      });
    } catch (e) {
      throw Exception('Failed to update student details: $e');
    }
  }

  Future<void> deleteStudent(String studentId) async {
    try {
      await _firestore.collection('students').doc(studentId).update({
        'isActive': false,
      });
    } catch (e) {
      throw Exception('Failed to delete student: $e');
    }
  }

  Future<List<Student>> getAllStudents() async {
    try {
      final snapshot = await _firestore
          .collection('students')
          .where('isActive', isEqualTo: true)
          .get();
      return snapshot.docs
          .map((doc) => Student.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get students filtered by department (supporting both legacy 'HNDIT' and new 'HND IT' formats)
  Future<List<Student>> getStudentsByDepartment(String department) async {
    try {
      final legacyDeptName = department.replaceAll(' ', '');

      // Execute both queries concurrently with whereIn for 100% legacy/modern format coverage
      final results = await Future.wait([
        _firestore
            .collection('students')
            .where('isActive', isEqualTo: true)
            .where('department', whereIn: [department, legacyDeptName])
            .get(),
        _firestore
            .collection('students')
            .where('isActive', isEqualTo: true)
            .where('course', whereIn: [department, legacyDeptName])
            .get(),
      ]);

      final Map<String, Student> studentsMap = {};
      for (final doc in results[0].docs) {
        studentsMap[doc.id] = Student.fromMap(doc.id, doc.data());
      }
      for (final doc in results[1].docs) {
        studentsMap[doc.id] = Student.fromMap(doc.id, doc.data());
      }
      return studentsMap.values.toList();
    } catch (e) {
      return [];
    }
  }

  Future<Student?> getStudentById(String studentId) async {
    try {
      final doc =
          await _firestore.collection('students').doc(studentId).get();
      if (doc.exists) {
        return Student.fromMap(doc.id, doc.data()!);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Student?> getStudentByRegNumber(String regNumber) async {
    try {
      final snapshot = await _firestore
          .collection('students')
          .where('regNumber', isEqualTo: regNumber.toUpperCase())
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) {
        return Student.fromMap(
            snapshot.docs.first.id, snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Update specific fields of a student record (used by edit dialogs)
  Future<void> updateStudentInfo({
    required String studentId,
    required String name,
    required String regNumber,
    required String course,
    String? department,
  }) async {
    try {
      await _firestore.collection('students').doc(studentId).update({
        'name': name,
        'regNumber': regNumber.toUpperCase(),
        'course': course,
        'department': department ?? course,
        'programmeCode': (department ?? course).replaceAll(' ', ''),
      });
    } catch (e) {
      throw Exception('Failed to update student info: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ANALYTICS & STATS
  // ══════════════════════════════════════════════════════════════════════════

  /// Returns real attendance counts per day for the last [days] days
  Future<Map<String, int>> getAttendanceTrendLastDays(int days) async {
    final now = DateTime.now();
    final Map<String, int> trend = {};
    for (int i = 0; i < days; i++) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final key = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      trend[key] = 0;
    }

    try {
      final startDate = DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
      final startKey = '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
      
      final snap = await _firestore
          .collection('attendance_sessions')
          .where('date', isGreaterThanOrEqualTo: startKey)
          .get();

      for (final doc in snap.docs) {
        final d = doc.data();
        final dateKey = d['date'] as String?;
        final count = (d['presentCount'] as num?)?.toInt() ?? 0;
        if (dateKey != null && trend.containsKey(dateKey)) {
          trend[dateKey] = (trend[dateKey] ?? 0) + count;
        }
      }
    } catch (_) {
      // Fallback gracefully to initialized trend map
    }
    return trend;
  }

  /// Returns a map of {department -> studentCount} for all active students
  /// Uses parallel queries per department instead of loading all students.
  Future<Map<String, int>> getStudentCountByDepartment() async {
    final depts = AppDepartment.values.map((e) => e.displayName).toList();
    final counts = <String, int>{};
    final futures = depts.map((dept) => getStudentsByDepartment(dept));
    final results = await Future.wait(futures);
    for (int i = 0; i < depts.length; i++) {
      counts[depts[i]] = results[i].length;
    }
    return counts;
  }

  /// Returns detailed counts (Total, 1st Year, 2nd Year) department-wise
  /// Uses the computed displayAcademicYear getter so students without a stored
  /// academicYear field are still correctly bucketed by time since joining.
  Future<Map<String, Map<String, int>>> getStudentCountStats() async {
    final depts = AppDepartment.values.map((e) => e.displayName).toList();
    final stats = <String, Map<String, int>>{};
    final results = await Future.wait(depts.map((d) => getStudentsByDepartment(d)));
    for (int i = 0; i < depts.length; i++) {
      final dept = depts[i];
      final students = results[i];
      final depStat = {
        'total': students.length,
        '1stYear': 0,
        '2ndYear': 0,
        '3rdYear': 0,
        '4thYear': 0,
        'training': 0,
        'graduated': 0,
        'repeatRequired': 0,
      };
      for (final s in students) {
        if (s.isProgrammeCompleted || s.status == 'Graduated') {
          depStat['graduated'] = depStat['graduated']! + 1;
        } else if (s.displayAcademicYear == 'Industrial Training' ||
                   s.displayAcademicStatus == 'Training in Progress' ||
                   s.displayAcademicStatus == 'Training Completed' ||
                   s.displayAcademicStatus == 'Training Eligible') {
          depStat['training'] = depStat['training']! + 1;
        } else if (s.displayAcademicStatus == 'Repeat Required') {
          depStat['repeatRequired'] = depStat['repeatRequired']! + 1;
        }

        if (s.displayAcademicYear == 'First Year') depStat['1stYear'] = depStat['1stYear']! + 1;
        if (s.displayAcademicYear == 'Second Year') depStat['2ndYear'] = depStat['2ndYear']! + 1;
        if (s.displayAcademicYear == 'Third Year') depStat['3rdYear'] = depStat['3rdYear']! + 1;
        if (s.displayAcademicYear == 'Fourth Year') depStat['4thYear'] = depStat['4thYear']! + 1;
      }
      stats[dept] = depStat;
    }
    return stats;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ADMIN MANAGEMENT
  // ══════════════════════════════════════════════════════════════════════════

  Stream<List<AdminModel>> getAdminsStream() {
    return _firestore.collection('admins').snapshots().map((snapshot) {
      final Map<String, AdminModel> uniqueAdmins = {};
      for (final doc in snapshot.docs) {
        final admin = AdminModel.fromMap(doc.id, doc.data());
        final emailKey = admin.email.trim().toLowerCase();
        if (emailKey.isNotEmpty) {
          // If there are duplicates, prioritize the one where the document ID matches the admin ID (uid),
          // otherwise take the first one.
          if (!uniqueAdmins.containsKey(emailKey) || doc.id == admin.id) {
            uniqueAdmins[emailKey] = admin;
          }
        }
      }
      final list = uniqueAdmins.values.toList();
      // Sort admins so they appear in a consistent order (e.g., by name or creation date)
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  Stream<List<Student>> getAllStudentsStream() {
    return _firestore
        .collection('students')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Student.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<List<AdminModel>> getAllAdmins() async {
    try {
      final snap = await _firestore.collection('admins').get();
      final Map<String, AdminModel> uniqueAdmins = {};
      for (final doc in snap.docs) {
        final admin = AdminModel.fromMap(doc.id, doc.data());
        final emailKey = admin.email.trim().toLowerCase();
        if (emailKey.isNotEmpty) {
          if (!uniqueAdmins.containsKey(emailKey) || doc.id == admin.id) {
            uniqueAdmins[emailKey] = admin;
          }
        }
      }
      return uniqueAdmins.values.toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> createAdminProfile(AdminModel admin) async {
    await _firestore.collection('admins').doc(admin.id).set(admin.toMap());
  }

  Future<void> updateAdminProfile(AdminModel admin) async {
    await _firestore
        .collection('admins')
        .doc(admin.id)
        .set(admin.toMap());
  }

  Future<void> deleteAdminProfile(String adminId) async {
    await _firestore.collection('admins').doc(adminId).delete();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ID CARD TEMPLATES
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<IdCardTemplate>> getIdCardTemplates() async {
    try {
      final snap = await _firestore.collection('idTemplates').get();
      return snap.docs
          .map((doc) => IdCardTemplate.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<String> createIdCardTemplate(IdCardTemplate template) async {
    final ref =
        await _firestore.collection('idTemplates').add(template.toMap());
    return ref.id;
  }

  Future<void> deleteIdCardTemplate(String templateId) async {
    await _firestore.collection('idTemplates').doc(templateId).delete();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SUBJECTS CRUD
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveSubject(SubjectModel subject) async {
    try {
      if (subject.id.isEmpty) {
        await _firestore.collection('subjects').add(subject.toMap());
      } else {
        await _firestore.collection('subjects').doc(subject.id).set(subject.toMap());
      }
    } catch (e) {
      throw Exception('Failed to save subject: $e');
    }
  }

  Future<List<SubjectModel>> getSubjects(String department, String academicYear, String semester) async {
    try {
      final snap = await _firestore
          .collection('subjects')
          .where('department', isEqualTo: department)
          .where('academicYear', isEqualTo: academicYear)
          .where('semester', isEqualTo: semester)
          .get();
      return snap.docs.map((doc) => SubjectModel.fromMap(doc.id, doc.data())).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteSubject(String subjectId) async {
    try {
      await _firestore.collection('subjects').doc(subjectId).delete();
    } catch (e) {
      throw Exception('Failed to delete subject: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // EXAM RESULTS CRUD
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveExamResultFile(ExamResultFile file) async {
    try {
      if (file.id.isEmpty) {
        await _firestore.collection('exam_result_files').add(file.toMap());
      } else {
        await _firestore.collection('exam_result_files').doc(file.id).set(file.toMap());
      }
    } catch (e) {
      throw Exception('Failed to save exam result file: $e');
    }
  }

  Future<List<ExamResultFile>> getExamResultFiles(String department, String batch, String semester) async {
    try {
      final snap = await _firestore
          .collection('exam_result_files')
          .where('department', isEqualTo: department)
          .where('batch', isEqualTo: batch)
          .where('semester', isEqualTo: semester)
          .get();
      return snap.docs.map((doc) => ExamResultFile.fromMap(doc.id, doc.data())).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteExamResultFile(String fileId) async {
    try {
      await _firestore.collection('exam_result_files').doc(fileId).delete();
    } catch (e) {
      throw Exception('Failed to delete exam result file: $e');
    }
  }

  Future<void> saveStudentSemesterResult(StudentSemesterResult result) async {
    try {
      // Find if a result for this student, dept, batch, semester already exists to replace it
      final query = await _firestore
          .collection('exam_results')
          .where('regNumber', isEqualTo: result.regNumber)
          .where('department', isEqualTo: result.department)
          .where('batch', isEqualTo: result.batch)
          .where('semester', isEqualTo: result.semester)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        await _firestore.collection('exam_results').doc(query.docs.first.id).set(result.toMap());
      } else {
        await _firestore.collection('exam_results').add(result.toMap());
      }
    } catch (e) {
      throw Exception('Failed to save student result: $e');
    }
  }

  Future<List<StudentSemesterResult>> getStudentSemesterResults(String regNumber) async {
    try {
      final snap = await _firestore
          .collection('exam_results')
          .where('regNumber', isEqualTo: regNumber.toUpperCase())
          .get();
      return snap.docs.map((doc) => StudentSemesterResult.fromMap(doc.id, doc.data())).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<StudentSemesterResult>> getSemesterResults(String department, String batch, String semester) async {
    try {
      final snap = await _firestore
          .collection('exam_results')
          .where('department', isEqualTo: department)
          .where('batch', isEqualTo: batch)
          .where('semester', isEqualTo: semester)
          .get();
      return snap.docs.map((doc) => StudentSemesterResult.fromMap(doc.id, doc.data())).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteStudentSemesterResult(String id) async {
    try {
      await _firestore.collection('exam_results').doc(id).delete();
    } catch (e) {
      throw Exception('Failed to delete result: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TIMETABLES CRUD
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveTimetableFile(TimetableFile file) async {
    try {
      if (file.id.isEmpty) {
        await _firestore.collection('timetable_files').add(file.toMap());
      } else {
        await _firestore.collection('timetable_files').doc(file.id).set(file.toMap());
      }
    } catch (e) {
      throw Exception('Failed to save timetable file: $e');
    }
  }

  Future<List<TimetableFile>> getTimetableFiles(String department, String academicYear, String semester) async {
    try {
      final snap = await _firestore
          .collection('timetable_files')
          .where('department', isEqualTo: department)
          .where('academicYear', isEqualTo: academicYear)
          .where('semester', isEqualTo: semester)
          .get();
      return snap.docs.map((doc) => TimetableFile.fromMap(doc.id, doc.data())).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteTimetableFile(String fileId) async {
    try {
      await _firestore.collection('timetable_files').doc(fileId).delete();
    } catch (e) {
      throw Exception('Failed to delete timetable file: $e');
    }
  }

  Future<void> saveTimetableData(TimetableData data) async {
    try {
      final query = await _firestore
          .collection('timetables')
          .where('department', isEqualTo: data.department)
          .where('academicYear', isEqualTo: data.academicYear)
          .where('semester', isEqualTo: data.semester)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        await _firestore.collection('timetables').doc(query.docs.first.id).set(data.toMap());
      } else {
        await _firestore.collection('timetables').add(data.toMap());
      }
    } catch (e) {
      throw Exception('Failed to save timetable data: $e');
    }
  }

  Future<TimetableData?> getTimetableData(String department, String academicYear, String semester) async {
    try {
      final query = await _firestore
          .collection('timetables')
          .where('department', isEqualTo: department)
          .where('academicYear', isEqualTo: academicYear)
          .where('semester', isEqualTo: semester)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return TimetableData.fromMap(query.docs.first.id, query.docs.first.data());
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ATTENDANCE ENGINE & 80% ELIGIBILITY
  // ══════════════════════════════════════════════════════════════════════════

  /// Creates a new attendance session or returns the active one for today
  Future<AttendanceSession> createOrGetActiveSession({
    required String department,
    required String batch,
    required String academicYear,
    required String semester,
    required String subjectCode,
    required String subjectName,
    int totalStudents = 0,
  }) async {
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    try {
      final query = await _firestore
          .collection('attendance_sessions')
          .where('department', isEqualTo: department)
          .where('subjectCode', isEqualTo: subjectCode)
          .where('date', isEqualTo: todayStr)
          .where('isOpen', isEqualTo: true)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        return AttendanceSession.fromMap(doc.id, doc.data());
      }

      final newSession = AttendanceSession(
        id: '',
        department: department,
        batch: batch,
        academicYear: academicYear,
        semester: semester,
        subjectCode: subjectCode,
        subjectName: subjectName,
        date: todayStr,
        startTime: now,
        totalStudents: totalStudents,
        presentCount: 0,
        isOpen: true,
      );

      final docRef = await _firestore.collection('attendance_sessions').add(newSession.toMap());
      return AttendanceSession.fromMap(docRef.id, newSession.toMap());
    } catch (e) {
      throw Exception('Failed to initialize attendance session: $e');
    }
  }

  /// Records attendance for a student. Returns true if newly marked, false if already marked.
  Future<bool> markAttendance({
    required String sessionId,
    required Student student,
    String method = 'Face',
    double confidence = 100.0,
  }) async {
    try {
      final recordRef = _firestore
          .collection('attendance_sessions')
          .doc(sessionId)
          .collection('records')
          .doc(student.regNumber.toUpperCase());

      final existing = await recordRef.get();
      if (existing.exists) {
        return false; // Already marked
      }

      final now = DateTime.now();
      final record = AttendanceRecord(
        id: recordRef.id,
        sessionId: sessionId,
        studentId: student.id,
        regNumber: student.regNumber.toUpperCase(),
        studentName: student.name,
        timestamp: now,
        status: 'Present',
        method: method,
        confidence: confidence,
      );

      await recordRef.set(record.toMap());

      // Atomically increment session counter
      await _firestore.collection('attendance_sessions').doc(sessionId).update({
        'presentCount': FieldValue.increment(1),
      });

      // Also record in student's personal attendance index for fast lookup
      await _firestore
          .collection('students')
          .doc(student.id)
          .collection('attendance_logs')
          .doc(sessionId)
          .set({
        'sessionId': sessionId,
        'date': '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
        'timestamp': Timestamp.fromDate(now),
        'method': method,
      });

      return true;
    } catch (e) {
      throw Exception('Failed to record attendance: $e');
    }
  }

  /// Calculates student attendance statistics and checks the 80% SLIATE exam eligibility rule
  Future<StudentAttendanceStats> getStudentAttendanceStats(Student student) async {
    try {
      // 1. Get total sessions conducted for this student's department
      final sessionsSnap = await _firestore
          .collection('attendance_sessions')
          .where('department', isEqualTo: student.displayDepartment)
          .get();

      final totalSessions = sessionsSnap.docs.length;

      // 2. Get sessions attended by this student
      final attendedSnap = await _firestore
          .collection('students')
          .doc(student.id)
          .collection('attendance_logs')
          .get();

      final attendedSessions = attendedSnap.docs.length;

      return StudentAttendanceStats(
        regNumber: student.regNumber,
        totalSessions: totalSessions > 0 ? totalSessions : 1, // Avoid division by zero
        attendedSessions: attendedSessions,
      );
    } catch (_) {
      return StudentAttendanceStats(
        regNumber: student.regNumber,
        totalSessions: 1,
        attendedSessions: 1,
      );
    }
  }
}
