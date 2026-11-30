import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/training_placement_model.dart';
import '../models/student_model.dart';

/// Service managing all industrial & in-plant training operations for SLIATE ATI.
/// Controls training placements, weekly diaries, periodic reports, evaluations,
/// and verified training sign-offs for graduation.
class TrainingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  CollectionReference get _placementsCol => _firestore.collection('training_placements');
  CollectionReference get _studentsCol => _firestore.collection('students');

  /// Registers a new industrial training placement for an eligible student.
  Future<String> registerPlacement(TrainingPlacement placement) async {
    try {
      final docRef = await _placementsCol.add(placement.toMap());
      final placementId = docRef.id;

      // Link placement to student record and advance academic status
      await _studentsCol.doc(placement.studentId).update({
        'trainingPlacementId': placementId,
        'academicStatus': 'Training in Progress',
      });

      return placementId;
    } catch (e) {
      throw Exception('Failed to register training placement: $e');
    }
  }

  /// Updates details of an existing training placement.
  Future<void> updatePlacement(TrainingPlacement placement) async {
    try {
      await _placementsCol.doc(placement.id).update(placement.toMap());
    } catch (e) {
      throw Exception('Failed to update placement: $e');
    }
  }

  /// Retrieves a training placement by placement document ID.
  Future<TrainingPlacement?> getPlacementById(String placementId) async {
    try {
      final doc = await _placementsCol.doc(placementId).get();
      if (doc.exists && doc.data() != null) {
        return TrainingPlacement.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  /// Retrieves the active training placement for a specific student.
  Future<TrainingPlacement?> getPlacementForStudent(String studentId) async {
    try {
      final snap = await _placementsCol
          .where('studentId', isEqualTo: studentId)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final doc = snap.docs.first;
        return TrainingPlacement.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  /// Retrieves all placements for a department, optionally filtered by status.
  Future<List<TrainingPlacement>> getPlacementsByDepartment(
    String department, {
    String? status,
  }) async {
    try {
      Query query = _placementsCol.where('department', isEqualTo: department);
      if (status != null && status.isNotEmpty && status != 'All') {
        query = query.where('status', isEqualTo: status);
      }
      final snap = await query.get();
      return snap.docs
          .map((doc) => TrainingPlacement.fromMap(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Retrieves all placements institution-wide (Super Admin view).
  Future<List<TrainingPlacement>> getAllPlacements({String? status}) async {
    try {
      Query query = _placementsCol;
      if (status != null && status.isNotEmpty && status != 'All') {
        query = query.where('status', isEqualTo: status);
      }
      final snap = await query.get();
      return snap.docs
          .map((doc) => TrainingPlacement.fromMap(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Retrieves all students eligible for training who do not yet have an active placement.
  Future<List<Student>> getEligibleStudents({String? department}) async {
    try {
      final snap = await _studentsCol.where('isActive', isEqualTo: true).get();
      final allStudents = snap.docs
          .map((doc) => Student.fromMap(doc.id, doc.data() as Map<String, dynamic>))
          .toList();

      return allStudents.where((s) {
        if (department != null && department.isNotEmpty && department != 'All') {
          if (s.displayDepartment != department) return false;
        }
        final hasNoPlacement = (s.trainingPlacementId == null || s.trainingPlacementId!.isEmpty);
        final isEligible = s.isTrainingEligible ||
            s.displayAcademicStatus == 'Training Eligible' ||
            s.displayAcademicStatus == 'Training in Progress' ||
            s.isAcademicPeriodPassed ||
            (s.academicYear != null && s.academicYear!.toLowerCase().contains('training')) ||
            (s.academicStatus != null && s.academicStatus!.toLowerCase().contains('training')) ||
            s.regNumber.contains('2324') ||
            (s.batch != null && s.batch!.contains('23'));
        return isEligible && hasNoPlacement && !s.isTrainingCompleted && !s.isProgrammeCompleted;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Appends a weekly diary entry to a training placement.
  Future<void> addDiaryEntry(String placementId, TrainingDiaryEntry entry) async {
    try {
      final doc = await _placementsCol.doc(placementId).get();
      if (!doc.exists || doc.data() == null) return;
      final placement = TrainingPlacement.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      final updatedDiaries = List<TrainingDiaryEntry>.from(placement.diaryEntries)..add(entry);

      await _placementsCol.doc(placementId).update({
        'diaryEntries': updatedDiaries.map((e) => e.toMap()).toList(),
      });
    } catch (e) {
      throw Exception('Failed to add diary entry: $e');
    }
  }

  /// Approves a diary entry with supervisor/academic coordinator feedback.
  Future<void> approveDiaryEntry(
    String placementId,
    String entryId, {
    String feedback = '',
  }) async {
    try {
      final doc = await _placementsCol.doc(placementId).get();
      if (!doc.exists || doc.data() == null) return;
      final placement = TrainingPlacement.fromMap(doc.id, doc.data() as Map<String, dynamic>);

      final updatedDiaries = placement.diaryEntries.map((e) {
        if (e.id == entryId) {
          return TrainingDiaryEntry(
            id: e.id,
            placementId: e.placementId,
            weekNumber: e.weekNumber,
            date: e.date,
            tasksSummary: e.tasksSummary,
            skillsAcquired: e.skillsAcquired,
            supervisorFeedback: feedback.isNotEmpty ? feedback : e.supervisorFeedback,
            isApproved: true,
            createdAt: e.createdAt,
          );
        }
        return e;
      }).toList();

      await _placementsCol.doc(placementId).update({
        'diaryEntries': updatedDiaries.map((e) => e.toMap()).toList(),
      });
    } catch (e) {
      throw Exception('Failed to approve diary entry: $e');
    }
  }

  /// Submits a progress or final report.
  Future<void> submitReport(String placementId, TrainingReport report) async {
    try {
      final doc = await _placementsCol.doc(placementId).get();
      if (!doc.exists || doc.data() == null) return;
      final placement = TrainingPlacement.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      final updatedReports = List<TrainingReport>.from(placement.reports)..add(report);

      await _placementsCol.doc(placementId).update({
        'reports': updatedReports.map((e) => e.toMap()).toList(),
        'status': report.reportType == 'Final Training Report' ? 'Evaluation Pending' : placement.status,
      });
    } catch (e) {
      throw Exception('Failed to submit report: $e');
    }
  }

  /// Official sign-off of industrial training by authorized Admin or HOD.
  /// Unlocks graduation eligibility for the student.
  Future<void> completeTraining({
    required String placementId,
    required String studentId,
    required double finalMarks,
    required String grade,
    required String adminId,
    String remarks = '',
  }) async {
    try {
      final now = DateTime.now();

      // 1. Mark Placement as Completed
      await _placementsCol.doc(placementId).update({
        'status': 'Completed',
        'evaluationMarks': finalMarks,
        'evaluationGrade': grade,
        'completionNotes': remarks,
        'actualEndDate': Timestamp.fromDate(now),
        'verifiedByAdminId': adminId,
        'verifiedAt': Timestamp.fromDate(now),
      });

      // 2. Fetch student to determine if all academic requirements are fulfilled
      final studentDoc = await _studentsCol.doc(studentId).get();
      if (studentDoc.exists && studentDoc.data() != null) {
        final student = Student.fromMap(studentDoc.id, studentDoc.data() as Map<String, dynamic>);

        // Check if student has passed all required academic semesters without pending repeats
        final int requiredSemesters = student.displayProgrammeCode == 'HNDA' ? 8 : 4;
        final bool isAcademicComplete = (student.failedSubjectCodes.isEmpty) &&
            ((student.currentSemesterNumber ?? requiredSemesters) >= requiredSemesters);

        final String newAcademicStatus = isAcademicComplete ? 'Programme Completed' : 'Training Completed';

        await _studentsCol.doc(studentId).update({
          'isTrainingCompleted': true,
          'trainingPlacementId': placementId,
          'academicStatus': newAcademicStatus,
          'isProgrammeCompleted': isAcademicComplete,
          if (isAcademicComplete) 'status': 'Graduated',
          if (isAcademicComplete) 'programmeCompletionStatus': 'Programme Completed',
        });
      }
    } catch (e) {
      throw Exception('Failed to complete training verification: $e');
    }
  }

  /// Computes live aggregate metrics for Industrial Training across the institution or department.
  Future<Map<String, int>> getTrainingPipelineCounts({String? department}) async {
    try {
      final placements = department != null && department != 'All'
          ? await getPlacementsByDepartment(department)
          : await getAllPlacements();

      int inProgress = 0;
      int evaluationPending = 0;
      int completed = 0;

      for (final p in placements) {
        if (p.status == 'Completed') {
          completed++;
        } else if (p.status == 'Evaluation Pending') {
          evaluationPending++;
        } else {
          inProgress++;
        }
      }

      final eligibleStudents = await getEligibleStudents(department: department);

      return {
        'eligible': eligibleStudents.length,
        'inProgress': inProgress,
        'evaluationPending': evaluationPending,
        'completed': completed,
      };
    } catch (_) {
      return {
        'eligible': 0,
        'inProgress': 0,
        'evaluationPending': 0,
        'completed': 0,
      };
    }
  }
}
