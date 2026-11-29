import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/programme_config_model.dart';
import '../models/exam_result_model.dart';
import 'programme_service.dart';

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

/// Service that governs student academic progression across SLIATE ATI programmes.
/// Ensures compliance with institutional progression rules:
/// - Strictly prevents automatic promotion if core subjects are failed or pending.
/// - Unlocks Industrial Training eligibility only after prerequisite semesters are passed.
/// - Determines Programme Completion only when both academic studies & training are verified.
class AcademicProgressionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ProgrammeService _programmeService = ProgrammeService();

  CollectionReference get _resultsCol => _firestore.collection('exam_results');
  CollectionReference get _studentsCol => _firestore.collection('students');

  /// Evaluates a student's current standing based on published examination results and programme configuration.
  Future<AcademicProgressionEvaluation> evaluateProgression(Student student) async {
    // 1. Fetch dynamic programme configuration
    final programmeConfig = await _programmeService.getProgrammeConfig(
      student.displayProgrammeCode,
      studyMode: student.displayStudyMode,
    );

    // 2. Fetch all examination results for this student
    final resultsSnap = await _resultsCol
        .where('regNumber', isEqualTo: student.regNumber.toUpperCase())
        .get();

    final results = resultsSnap.docs
        .map((doc) =>
            StudentSemesterResult.fromMap(doc.id, doc.data() as Map<String, dynamic>))
        .toList();

    // 3. Scan for failed subjects across all recorded semesters
    final Set<String> failed = {};
    final Set<String> passed = {};

    for (final res in results) {
      for (final sub in res.subjectGrades) {
        final isFail = sub.status.trim().toLowerCase() == 'fail' ||
            sub.grade.trim().toUpperCase() == 'F';
        if (isFail) {
          failed.add('${sub.subjectCode} (${sub.subjectName})');
        } else {
          passed.add(sub.subjectCode);
        }
      }
    }

    // Unresolved failures = subjects failed that haven't subsequently been passed in a repeat
    final unresolvedFailures = failed.where((f) {
      final code = f.split(' ').first;
      return !passed.contains(code);
    }).toList();

    final hasFailures = unresolvedFailures.isNotEmpty;
    final int currentSem = student.currentSemesterNumber ?? _estimateSemesterFromDate(student);
    final int currentYear = student.currentYearNumber ?? ((currentSem + 1) ~/ 2);

    bool eligibleForProgression = false;
    bool eligibleForTraining = false;
    bool eligibleForGraduation = false;
    String status = student.displayAcademicStatus;
    String summary = '';

    if (!student.isActive || student.status == 'Inactive') {
      status = 'Withdrawn';
      summary = 'Student enrollment is currently inactive.';
    } else if (hasFailures) {
      // RULE 1: If student has failed subjects, automatic promotion is blocked.
      status = 'Repeat Required';
      eligibleForProgression = false;
      summary = 'Progression blocked: ${unresolvedFailures.length} subject(s) require repeat examination.';
    } else {
      // RULE 2: No failures. Evaluate semester and training requirements.
      final bool completedRequiredTrainingSemesters =
          currentSem >= programmeConfig.trainingEligibleAfterSemester;

      if (programmeConfig.hasIndustrialTraining && completedRequiredTrainingSemesters) {
        eligibleForTraining = true;

        if (student.isTrainingCompleted) {
          // Completed training. Check if all academic semesters are finished.
          if (currentSem >= programmeConfig.totalSemesters) {
            eligibleForGraduation = true;
            status = 'Programme Completed';
            summary = 'All academic coursework ($currentSem semesters) and industrial training completed successfully.';
          } else {
            // e.g. HNDA after training during 3rd/4th year
            status = 'Semester in Progress';
            eligibleForProgression = true;
            summary = 'Industrial training completed. Academic coursework ongoing.';
          }
        } else if (student.trainingPlacementId != null && student.trainingPlacementId!.isNotEmpty) {
          status = 'Training in Progress';
          summary = 'Undergoing 6-month industrial placement.';
        } else {
          status = 'Training Eligible';
          summary = 'Eligible for Industrial Training placement.';
        }
      } else if (currentSem < programmeConfig.totalSemesters) {
        // Normal progression to next semester
        eligibleForProgression = true;
        status = 'Academic Progression Pending';
        summary = 'Eligible for promotion to Semester ${currentSem + 1}.';
      } else {
        // Reached end of programme
        if (!programmeConfig.hasIndustrialTraining) {
          eligibleForGraduation = true;
          status = 'Programme Completed';
          summary = 'All programme requirements completed.';
        }
      }
    }

    return AcademicProgressionEvaluation(
      student: student,
      programmeConfig: programmeConfig,
      results: results,
      failedSubjects: unresolvedFailures,
      hasFailedSubjects: hasFailures,
      isEligibleForProgression: eligibleForProgression,
      isEligibleForTraining: eligibleForTraining,
      isEligibleForGraduation: eligibleForGraduation,
      recommendedStatus: status,
      evaluationSummary: summary,
      recommendedSemesterNumber: currentSem,
      recommendedYearNumber: currentYear,
    );
  }

  /// Synchronizes the student's Firestore record with the verified evaluation results.
  Future<void> applyEvaluationToStudent(AcademicProgressionEvaluation eval) async {
    try {
      await _studentsCol.doc(eval.student.id).update({
        'academicStatus': eval.recommendedStatus,
        'failedSubjectCodes': eval.failedSubjects,
        'isTrainingEligible': eval.isEligibleForTraining,
        'isProgrammeCompleted': eval.isEligibleForGraduation,
        if (eval.isEligibleForGraduation) 'status': 'Graduated',
      });
    } catch (e) {
      throw Exception('Failed to apply progression evaluation: $e');
    }
  }

  /// Officially promotes an eligible student to the next semester.
  /// Strictly rejects promotion if the student has pending repeats or has reached final semester.
  Future<void> promoteToNextSemester(Student student) async {
    final eval = await evaluateProgression(student);

    if (eval.hasFailedSubjects) {
      throw Exception(
        'Cannot promote student: ${eval.failedSubjects.length} subject(s) must be passed first.',
      );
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
}
