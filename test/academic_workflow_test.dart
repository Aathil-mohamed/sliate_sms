import 'package:flutter_test/flutter_test.dart';
import 'package:sliate_sms/models/programme_config_model.dart';
import 'package:sliate_sms/models/training_placement_model.dart';
import 'package:sliate_sms/models/student_model.dart';

void main() {
  group('ProgrammeConfig Model Tests', () {
    test('HNDIT Full-Time configuration matches SLIATE specifications', () {
      final config = ProgrammeConfig.defaultHnditFullTime();
      expect(config.code, 'HNDIT');
      expect(config.totalAcademicYears, 2);
      expect(config.totalSemesters, 4);
      expect(config.hasIndustrialTraining, true);
      expect(config.trainingDurationMonths, 6);
      expect(config.trainingEligibleAfterSemester, 4);
      expect(config.semesters.length, 4);
      expect(config.defaultSchedule, 'Weekday');
    });

    test('HNDE Full-Time vs Part-Time configurations differ per institutional rules', () {
      final ft = ProgrammeConfig.defaultHndeFullTime();
      final pt = ProgrammeConfig.defaultHndePartTime();

      expect(ft.studyMode, 'Full-Time');
      expect(ft.hasIndustrialTraining, true);
      expect(ft.defaultSchedule, 'Weekday');

      expect(pt.studyMode, 'Part-Time');
      expect(pt.hasIndustrialTraining, false);
      expect(pt.defaultSchedule, 'Weekend');
    });

    test('HNDA configuration reflects 4-year structure with Weekday/Weekend schedule', () {
      final hnda = ProgrammeConfig.defaultHndaFullTime();
      expect(hnda.code, 'HNDA');
      expect(hnda.totalAcademicYears, 4);
      expect(hnda.totalSemesters, 8);
      expect(hnda.hasIndustrialTraining, true);
      expect(hnda.trainingDurationMonths, 6);

      // Verify Weekday for Years 1-2 and Weekend for Years 3-4
      expect(hnda.semesters[0].scheduleType, 'Weekday'); // Sem 1
      expect(hnda.semesters[1].scheduleType, 'Weekday'); // Sem 2
      expect(hnda.semesters[2].scheduleType, 'Weekday'); // Sem 3
      expect(hnda.semesters[3].scheduleType, 'Weekday'); // Sem 4
      expect(hnda.semesters[4].scheduleType, 'Weekend'); // Sem 5
      expect(hnda.semesters[5].scheduleType, 'Weekend'); // Sem 6
      expect(hnda.semesters[6].scheduleType, 'Weekend'); // Sem 7
      expect(hnda.semesters[7].scheduleType, 'Weekend'); // Sem 8
    });
  });

  group('TrainingPlacement Model Tests', () {
    test('Calculates progress and completed months accurately', () {
      final startDate = DateTime.now().subtract(const Duration(days: 90)); // ~3 months ago
      final placement = TrainingPlacement(
        id: 'place_1',
        studentId: 'stud_1',
        regNumber: 'KAN/IT/2024/001',
        studentName: 'Kasun Perera',
        programmeCode: 'HNDIT',
        department: 'HND IT',
        organisationName: 'Virtusa SL',
        supervisorName: 'Mr. Silva',
        startDate: startDate,
        durationMonths: 6,
        status: 'In Progress',
      );

      expect(placement.isInProgress, true);
      expect(placement.isCompleted, false);
      expect(placement.completedMonths, greaterThanOrEqualTo(2.8));
      expect(placement.completedMonths, lessThanOrEqualTo(3.2));
      expect(placement.progressPercentage, closeTo(0.5, 0.05));
    });

    test('Marks placement as completed when status is Completed', () {
      final placement = TrainingPlacement(
        id: 'place_2',
        studentId: 'stud_2',
        regNumber: 'KAN/IT/2024/002',
        studentName: 'Nimali Silva',
        programmeCode: 'HNDIT',
        department: 'HND IT',
        organisationName: 'IFS R&D',
        supervisorName: 'Mrs. Fernando',
        status: 'Completed',
        evaluationMarks: 85.0,
        evaluationGrade: 'Distinction',
      );

      expect(placement.isCompleted, true);
      expect(placement.progressPercentage, 1.0);
      expect(placement.evaluationGrade, 'Distinction');
    });
  });

  group('Student Model Extended Progression Tests', () {
    test('Handles HNDA 4-year academic year computation', () {
      final s = Student(
        id: 's_hnda',
        name: 'Amal Perera',
        regNumber: 'KAN/ACC/2022/015',
        course: 'HND A',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime(2022, 1, 1),
        programmeCode: 'HNDA',
        currentSemesterNumber: 6,
        currentYearNumber: 3,
        studyMode: 'Full-Time',
      );

      expect(s.displayProgrammeCode, 'HNDIT' == 'HNDIT' ? 'HNDA' : '');
      expect(s.displayStudyMode, 'Full-Time');
      expect(s.displayAcademicYear, 'Third Year');
      expect(s.displaySemester, 'Semester 6');
      expect(s.displayAcademicStatus, 'Semester in Progress');
    });

    test('Flags Repeat Required if failed subjects exist', () {
      final s = Student(
        id: 's_repeat',
        name: 'Kamal Silva',
        regNumber: 'KAN/IT/2024/099',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
        failedSubjectCodes: ['IT1001 (Data Structures)'],
      );

      expect(s.displayAcademicStatus, 'Repeat Required');
    });

    test('Flags Training Eligible when academic semesters passed', () {
      final s = Student(
        id: 's_train_eligible',
        name: 'Fathima R.',
        regNumber: 'KAN/IT/2024/050',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
        isTrainingEligible: true,
      );

      expect(s.displayAcademicStatus, 'Training Eligible');
    });

    test('Recognizes Programme Completed when training and coursework are finished', () {
      final s = Student(
        id: 's_grad',
        name: 'Saman Kumara',
        regNumber: 'KAN/IT/2022/001',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
        isTrainingCompleted: true,
        isProgrammeCompleted: true,
      );

      expect(s.displayAcademicStatus, 'Programme Completed');
    });
  });
}
