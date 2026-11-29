import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/programme_config_model.dart';
import '../models/exam_result_model.dart';
import '../models/curriculum_subject_model.dart';
import '../models/student_subject_record_model.dart';
import 'programme_service.dart';
import 'curriculum_service.dart';

/// Detailed course completion report for a student across all academic semesters and training.
class CourseCompletionReport {
  final Student student;
  final String programmeCode;
  final int totalRequiredSubjects;
  final int passedSubjectsCount;
  final int failedSubjectsCount;
  final int repeatSubjectsCount;
  final int remainingSubjectsCount;
  final List<CurriculumSubject> passedSubjects;
  final List<CurriculumSubject> failedSubjects;
  final List<CurriculumSubject> remainingSubjects;
  final Map<int, List<CurriculumSubject>> semesterWiseSubjects;
  final Map<String, StudentSubjectRecord> subjectRecordsMap;
  final bool isTrainingEligible;
  final bool isTrainingCompleted;
  final bool isCourseCompleted;
  final String finalStatus; // 'PROGRAMME COMPLETED' or 'COMPLETION PENDING'
  final List<String> outstandingRequirements;

  CourseCompletionReport({
    required this.student,
    required this.programmeCode,
    required this.totalRequiredSubjects,
    required this.passedSubjectsCount,
    required this.failedSubjectsCount,
    required this.repeatSubjectsCount,
    required this.remainingSubjectsCount,
    required this.passedSubjects,
    required this.failedSubjects,
    required this.remainingSubjects,
    required this.semesterWiseSubjects,
    required this.subjectRecordsMap,
    required this.isTrainingEligible,
    required this.isTrainingCompleted,
    required this.isCourseCompleted,
    required this.finalStatus,
    required this.outstandingRequirements,
  });

  double get completionPercentage {
    if (totalRequiredSubjects <= 0) return 0.0;
    // Coursework accounts for 85%, Training accounts for 15%
    final double subjectRatio = (passedSubjectsCount / totalRequiredSubjects).clamp(0.0, 1.0);
    final double trainingRatio = isTrainingCompleted ? 1.0 : 0.0;
    return (subjectRatio * 0.85 + trainingRatio * 0.15).clamp(0.0, 1.0);
  }
}

/// Represents the evaluated academic state of a student at SLIATE ATI.
class AcademicProgressionEvaluation {
  final Student student;
  final ProgrammeConfig programmeConfig;
  final List<StudentSemesterResult> results;
  final List<String> failedSubjects;
  final bool hasFailedSubjects;
  final bool isEligibleForProgression;
  final bool isEligibleForTraining;
  final bool isEligibleForGraduation;
  final String recommendedStatus;
  final String evaluationSummary;
  final int recommendedSemesterNumber;
  final int recommendedYearNumber;

  AcademicProgressionEvaluation({
    required this.student,
    required this.programmeConfig,
    required this.results,
    required this.failedSubjects,
    required this.hasFailedSubjects,
    required this.isEligibleForProgression,
    required this.isEligibleForTraining,
    required this.isEligibleForGraduation,
    required this.recommendedStatus,
    required this.evaluationSummary,
    required this.recommendedSemesterNumber,
    required this.recommendedYearNumber,
  });
}

/// Service governing student academic progression, subject pass/fail tracking,
/// repeat examination resolution, and final course completion verification.
class AcademicProgressionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ProgrammeService _programmeService = ProgrammeService();
  final CurriculumService _curriculumService = CurriculumService();

  CollectionReference get _resultsCol => _firestore.collection('exam_results');
  CollectionReference get _studentsCol => _firestore.collection('students');
  CollectionReference get _recordsCol => _firestore.collection('student_subject_records');

  // ── 1. Non-Destructive Subject Result Recording ───────────────────────────

  /// Records an examination result sitting for a specific subject.
  /// If the subject was previously failed, passing it updates the status to 'Passed'
  /// while preserving previous attempt records in attemptHistory.
  Future<void> recordSubjectResult({
    required String studentId,
    required String regNumber,
    required String subjectCode,
    required String subjectName,
    required int semesterNumber,
    required double marks,
    required String grade,
    required String resultStatus, // 'Pass' or 'Fail'
    required String batch,
  }) async {
    final cleanReg = regNumber.toUpperCase().trim();
    final cleanCode = subjectCode.toUpperCase().trim();
    final docId = '${cleanReg}_$cleanCode';

    try {
      final doc = await _recordsCol.doc(docId).get();
      final now = DateTime.now();
      final isPassing = resultStatus.trim().toLowerCase() == 'pass' ||
          (grade.trim().toUpperCase() != 'F' && marks >= 40);

      if (doc.exists && doc.data() != null) {
        final existing = StudentSubjectRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
        final updatedHistory = List<Map<String, dynamic>>.from(existing.attemptHistory);
        final newAttempt = existing.attemptCount + 1;

        updatedHistory.add({
          'attempt': newAttempt,
          'marks': marks,
          'grade': grade,
          'status': isPassing ? 'Pass' : 'Fail',
          'batch': batch,
          'date': Timestamp.fromDate(now),
        });

        await _recordsCol.doc(docId).update({
          'finalMarks': marks,
          'finalGrade': grade,
          'status': isPassing ? 'Passed' : 'Repeat Required',
          'attemptCount': newAttempt,
          'attemptHistory': updatedHistory,
          'lastEvaluatedAt': Timestamp.fromDate(now),
        });
      } else {
        // First attempt record
        final newRecord = StudentSubjectRecord(
          id: docId,
          studentId: studentId,
          regNumber: cleanReg,
          subjectCode: cleanCode,
          subjectName: subjectName,
          semesterNumber: semesterNumber,
          status: isPassing ? 'Passed' : 'Repeat Required',
          finalMarks: marks,
          finalGrade: grade,
          attemptCount: 1,
          attemptHistory: [
            {
              'attempt': 1,
              'marks': marks,
              'grade': grade,
              'status': isPassing ? 'Pass' : 'Fail',
              'batch': batch,
              'date': Timestamp.fromDate(now),
            }
          ],
          lastEvaluatedAt: now,
        );

        await _recordsCol.doc(docId).set(newRecord.toMap());
      }
    } catch (e) {
      throw Exception('Failed to record subject result: $e');
    }
  }

  /// Retrieves all recorded subject statuses and history for a student.
  Future<Map<String, StudentSubjectRecord>> getStudentSubjectRecords(String regNumber) async {
    final cleanReg = regNumber.toUpperCase().trim();
    try {
      final snap = await _recordsCol.where('regNumber', isEqualTo: cleanReg).get();
      final Map<String, StudentSubjectRecord> map = {};
      for (final doc in snap.docs) {
        final rec = StudentSubjectRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
        map[rec.subjectCode.toUpperCase()] = rec;
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  // ── 2. Final Course Completion Verification Engine ────────────────────────

  /// Performs an exhaustive audit of all degree requirements across semesters,
  /// electives, specialisation streams, and industrial training.
  Future<CourseCompletionReport> verifyCourseCompletion(Student student) async {
    final progCode = student.displayProgrammeCode;
    final cleanReg = student.regNumber.toUpperCase().trim();

    // 1. Fetch curriculum requirements
    final allProgrammeSubjects = await _curriculumService.getSubjectsForProgramme(progCode);
    final subjectRecords = await getStudentSubjectRecords(cleanReg);

    // Also scan legacy exam_results collection to ensure backwards compatibility
    final legacyResultsSnap = await _resultsCol.where('regNumber', isEqualTo: cleanReg).get();
    for (final doc in legacyResultsSnap.docs) {
      final res = StudentSemesterResult.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      for (final g in res.subjectGrades) {
        final code = g.subjectCode.toUpperCase().trim();
        if (!subjectRecords.containsKey(code)) {
          final isPass = g.status.trim().toLowerCase() == 'pass' || (g.marks >= 40 && g.grade != 'F');
          subjectRecords[code] = StudentSubjectRecord(
            id: '${cleanReg}_$code',
            studentId: student.id,
            regNumber: cleanReg,
            subjectCode: code,
            subjectName: g.subjectName,
            semesterNumber: _parseSemesterNumber(res.semester),
            status: isPass ? 'Passed' : 'Repeat Required',
            finalMarks: g.marks,
            finalGrade: g.grade,
          );
        }
      }
    }

    // 2. Identify required subjects based on programme rules
    final List<CurriculumSubject> requiredSubjects = [];
    final List<String> outstanding = [];

    // Group subjects by semester
    final Map<int, List<CurriculumSubject>> semesterWise = {};
    for (int sem = 1; sem <= (progCode == 'HNDA' ? 8 : 4); sem++) {
      semesterWise[sem] = [];
    }

    for (final s in allProgrammeSubjects) {
      if (s.code.contains('5992') || s.code.contains('3101') || s.code.contains('TRAIN')) {
        continue; // Handled in training check
      }

      if (s.isCompulsory && s.specialisation == null) {
        requiredSubjects.add(s);
        semesterWise[s.semesterNumber]?.add(s);
      } else if (progCode == 'HNDE' && s.specialisation != null) {
        // HNDE Specialisation filter
        final targetSpecialisation = student.specialisation ?? 'English Language Teaching';
        if (s.specialisation!.toLowerCase() == targetSpecialisation.toLowerCase()) {
          requiredSubjects.add(s);
          semesterWise[s.semesterNumber]?.add(s);
        }
      } else if (progCode == 'HNDIT' && s.isElective) {
        // HNDIT Electives: included if selected by student
        if (student.selectedElectiveCodes.contains(s.code)) {
          requiredSubjects.add(s);
          semesterWise[s.semesterNumber]?.add(s);
        }
      }
    }

    // 3. Evaluate each required subject
    final List<CurriculumSubject> passedList = [];
    final List<CurriculumSubject> failedList = [];
    final List<CurriculumSubject> remainingList = [];

    for (final req in requiredSubjects) {
      final rec = subjectRecords[req.code.toUpperCase()];
      if (rec != null) {
        if (rec.isPassed) {
          passedList.add(req);
        } else {
          failedList.add(req);
          outstanding.add('${req.code} (${req.name}) — Repeat Required');
        }
      } else {
        remainingList.add(req);
        outstanding.add('${req.code} (${req.name}) — Not Completed');
      }
    }

    // 4. Special rule: HNDIT Electives Count Check (must pass at least 2)
    if (progCode == 'HNDIT') {
      int passedElectives = 0;
      final hnditElectives = allProgrammeSubjects.where((s) => s.isElective).toList();
      for (final el in hnditElectives) {
        final rec = subjectRecords[el.code.toUpperCase()];
        if (rec != null && rec.isPassed) passedElectives++;
      }
      if (passedElectives < 2) {
        outstanding.add('Elective Requirement: 2 Approved Electives required (Passed: $passedElectives of 2)');
      }
    }

    // 5. Special rule: Industrial Training Gate
    final bool isTrainingComplete = student.isTrainingCompleted;
    if (!isTrainingComplete) {
      outstanding.add('Industrial Training: 6-Month Placement & Evaluation Incomplete');
    }

    // 6. Overall Course Completion Decision
    final bool isAllCourseworkPassed = failedList.isEmpty && remainingList.isEmpty;
    final bool isCourseComplete = isAllCourseworkPassed && isTrainingComplete;
    final String finalStatus = isCourseComplete ? 'PROGRAMME COMPLETED' : 'COMPLETION PENDING';

    final int currentSem = student.currentSemesterNumber ?? _estimateSemesterFromDate(student);
    final int requiredTrainingSem = progCode == 'HNDA' ? 4 : 4;
    final bool isEligibleForTraining = currentSem >= requiredTrainingSem && failedList.isEmpty;

    return CourseCompletionReport(
      student: student,
      programmeCode: progCode,
      totalRequiredSubjects: requiredSubjects.length,
      passedSubjectsCount: passedList.length,
      failedSubjectsCount: failedList.length,
      repeatSubjectsCount: failedList.length,
      remainingSubjectsCount: remainingList.length,
      passedSubjects: passedList,
      failedSubjects: failedList,
      remainingSubjects: remainingList,
      semesterWiseSubjects: semesterWise,
      subjectRecordsMap: subjectRecords,
      isTrainingEligible: isEligibleForTraining,
      isTrainingCompleted: isTrainingComplete,
      isCourseCompleted: isCourseComplete,
      finalStatus: finalStatus,
      outstandingRequirements: outstanding,
    );
  }

  /// Evaluates degree standing and synchronizes verified state to Firestore.
  Future<CourseCompletionReport> evaluateAndSyncStudentProgress(Student student) async {
    final report = await verifyCourseCompletion(student);

    final String newAcademicStatus = report.isCourseCompleted
        ? 'Programme Completed'
        : (report.failedSubjects.isNotEmpty
            ? 'Repeat Required'
            : (report.isTrainingCompleted
                ? 'Training Completed'
                : (student.trainingPlacementId != null && student.trainingPlacementId!.isNotEmpty
                    ? 'Training in Progress'
                    : (report.isTrainingEligible ? 'Training Eligible' : 'Semester in Progress'))));

    await _studentsCol.doc(student.id).update({
      'academicStatus': newAcademicStatus,
      'programmeCompletionStatus': report.finalStatus,
      'isProgrammeCompleted': report.isCourseCompleted,
      'isTrainingEligible': report.isTrainingEligible,
      'failedSubjectCodes': report.failedSubjects.map((s) => s.code).toList(),
      'outstandingRequirements': report.outstandingRequirements,
      if (report.isCourseCompleted) 'status': 'Graduated',
    });

    return report;
  }

  // ── 3. Academic Progression Evaluation ────────────────────────────────────

  Future<AcademicProgressionEvaluation> evaluateProgression(Student student) async {
    final report = await verifyCourseCompletion(student);
    final programmeConfig = await _programmeService.getProgrammeConfig(
      student.displayProgrammeCode,
      studyMode: student.displayStudyMode,
    );

    final int currentSem = student.currentSemesterNumber ?? _estimateSemesterFromDate(student);
    final int currentYear = student.currentYearNumber ?? ((currentSem + 1) ~/ 2);

    final bool eligibleForProgression = report.failedSubjects.isEmpty && currentSem < programmeConfig.totalSemesters;
    String summary = '';

    if (report.isCourseCompleted) {
      summary = 'All academic coursework and industrial training completed successfully.';
    } else if (report.failedSubjects.isNotEmpty) {
      summary = 'Progression blocked: ${report.failedSubjects.length} subject(s) require repeat examination.';
    } else if (report.isTrainingEligible && !student.isTrainingCompleted) {
      summary = 'Eligible for 6-Month Industrial Training placement.';
    } else {
      summary = 'Eligible for promotion to Semester ${currentSem + 1}.';
    }

    return AcademicProgressionEvaluation(
      student: student,
      programmeConfig: programmeConfig,
      results: [],
      failedSubjects: report.failedSubjects.map((s) => '${s.code} (${s.name})').toList(),
      hasFailedSubjects: report.failedSubjects.isNotEmpty,
      isEligibleForProgression: eligibleForProgression,
      isEligibleForTraining: report.isTrainingEligible,
      isEligibleForGraduation: report.isCourseCompleted,
      recommendedStatus: report.finalStatus == 'PROGRAMME COMPLETED' ? 'Programme Completed' : (report.failedSubjects.isNotEmpty ? 'Repeat Required' : 'Semester in Progress'),
      evaluationSummary: summary,
      recommendedSemesterNumber: currentSem,
      recommendedYearNumber: currentYear,
    );
  }

  Future<void> applyEvaluationToStudent(AcademicProgressionEvaluation eval) async {
    await evaluateAndSyncStudentProgress(eval.student);
  }

  Future<void> promoteToNextSemester(Student student) async {
    final eval = await evaluateProgression(student);
    if (eval.hasFailedSubjects) {
      throw Exception('Cannot promote student: ${eval.failedSubjects.length} subject(s) must be passed first.');
    }

    final currentSem = student.currentSemesterNumber ?? _estimateSemesterFromDate(student);
    if (currentSem >= eval.programmeConfig.totalSemesters) {
      throw Exception('Student has already reached the final semester of this programme.');
    }

    final nextSem = currentSem + 1;
    final nextYear = (nextSem + 1) ~/ 2;

    await _studentsCol.doc(student.id).update({
      'currentSemesterNumber': nextSem,
      'currentYearNumber': nextYear,
      'academicYear': nextYear == 1
          ? 'First Year'
          : (nextYear == 2 ? 'Second Year' : (nextYear == 3 ? 'Third Year' : 'Fourth Year')),
      'academicStatus': 'Semester in Progress',
    });
  }

  int _estimateSemesterFromDate(Student student) {
    final date = student.admissionDate ?? student.registeredAt;
    final diff = DateTime.now().difference(date).inDays;
    final months = diff / 30.4375;
    if (months < 6) return 1;
    if (months < 12) return 2;
    if (months < 18) return 3;
    return 4;
  }

  int _parseSemesterNumber(String sem) {
    final match = RegExp(r'(\d+)').firstMatch(sem);
    return match != null ? int.parse(match.group(1)!) : 1;
  }
}
