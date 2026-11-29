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

    test('HNDIT 2-year academic and 6-month training timeline dynamically calculates correctly from join date', () {
      final now = DateTime.now();

      // Joined 3 months ago -> Year 1, Semester 1
      final sSem1 = Student(
        id: 's1',
        name: 'Student 1',
        regNumber: 'KAN/IT/2026/001',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year, now.month - 3, 1),
      );
      expect(sSem1.displayAcademicYear, 'First Year');
      expect(sSem1.displaySemester, 'Semester 1');

      // Joined 15 months ago -> Year 2, Semester 3
      final sSem3 = Student(
        id: 's3',
        name: 'Student 3',
        regNumber: 'KAN/IT/2025/003',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year - 1, now.month - 3, 1),
      );
      expect(sSem3.displayAcademicYear, 'Second Year');
      expect(sSem3.displaySemester, 'Semester 3');

      // Joined 26 months ago (2 years coursework finished, now in 6 months training period)
      final sTraining = Student(
        id: 'sTrain',
        name: 'Student Training',
        regNumber: 'KAN/IT/2024/005',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year - 2, now.month - 2, 1),
      );
      expect(sTraining.displayAcademicYear, 'Industrial Training');
      expect(sTraining.displaySemester, 'Training Period (6 Months)');
      expect(sTraining.displayAcademicStatus, 'Training Eligible');
    });

    test('HNDA 4-year academic and 6-month training timeline dynamically calculates correctly from join date', () {
      final now = DateTime.now();

      // Joined 33 months ago (Year 3, Semester 6)
      final sSem6 = Student(
        id: 'sHnda6',
        name: 'HNDA Student Sem 6',
        regNumber: 'KAN/ACC/2024/006',
        course: 'HND A',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year - 2, now.month - 9, 1),
      );
      expect(sSem6.displayAcademicYear, 'Third Year');
      expect(sSem6.displaySemester, 'Semester 6');

      // Joined 45 months ago (Year 4, Semester 8)
      final sSem8 = Student(
        id: 'sHnda8',
        name: 'HNDA Student Sem 8',
        regNumber: 'KAN/ACC/2023/008',
        course: 'HND A',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year - 3, now.month - 9, 1),
      );
      expect(sSem8.displayAcademicYear, 'Fourth Year');
      expect(sSem8.displaySemester, 'Semester 8');

      // Joined 50 months ago (4 years coursework finished, now in 6-month accounting training)
      final sHndaTraining = Student(
        id: 'sHndaTrain',
        name: 'HNDA Student Training',
        regNumber: 'KAN/ACC/2022/050',
        course: 'HND A',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year - 4, now.month - 2, 1),
      );
      expect(sHndaTraining.displayAcademicYear, 'Industrial Training');
      expect(sHndaTraining.displaySemester, 'Training Period (6 Months)');
      expect(sHndaTraining.displayAcademicStatus, 'Training Eligible');
    });
  });
}
