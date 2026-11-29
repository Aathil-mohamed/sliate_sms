import 'package:flutter_test/flutter_test.dart';
import 'package:sliate_sms/models/curriculum_subject_model.dart';
import 'package:sliate_sms/models/student_subject_record_model.dart';
import 'package:sliate_sms/models/student_model.dart';
import 'package:sliate_sms/services/curriculum_service.dart';

void main() {
  group('CurriculumService Catalog Tests', () {
    test('HNDIT default syllabus contains all compulsory subjects and 5 electives', () {
      final subjects = CurriculumService.officialDefaultCurriculum()
          .where((s) => s.programmeCode == 'HNDIT')
          .toList();

      expect(subjects.length, greaterThanOrEqualTo(26));

      // Verify Year 1 Sem 1
      expect(subjects.any((s) => s.code == 'HNDIT1012' && s.name == 'Visual Application Programming'), true);
      expect(subjects.any((s) => s.code == 'HNDIT1062' && s.name == 'Communication Skills'), true);

      // Verify Year 2 Sem 2 Compulsory
      expect(subjects.any((s) => s.code == 'HNDIT4012' && s.isCompulsory), true);
      expect(subjects.any((s) => s.code == 'HNDIT4052' && s.isCompulsory), true);

      // Verify Year 2 Sem 2 Electives (5 options)
      final electives = subjects.where((s) => s.semesterNumber == 4 && s.isElective).toList();
      expect(electives.length, 5);
      expect(electives.any((s) => s.code == 'HNDIT4212' && s.name == 'Machine Learning'), true);
      expect(electives.any((s) => s.code == 'HNDIT4252' && s.name == 'Mobile Application Development'), true);

      // Verify Industrial Training
      expect(subjects.any((s) => s.code == 'HNDIT5992' && s.name.contains('Internship')), true);
    });

    test('HNDE syllabus contains 3 specialisations in Year 2 Semester 2', () {
      final subjects = CurriculumService.officialDefaultCurriculum()
          .where((s) => s.programmeCode == 'HNDE')
          .toList();

      // Common subjects
      expect(subjects.any((s) => s.code == 'ENGL1101'), true);
      expect(subjects.any((s) => s.code == 'ENGL2201' && s.name == 'Presentation Skills'), true);

      // ELT Specialisation
      final elt = subjects.where((s) => s.specialisation == 'English Language Teaching').toList();
      expect(elt.length, 5);
      expect(elt.any((s) => s.code == 'ENGL2205'), true);

      // Journalism Specialisation
      final journalism = subjects.where((s) => s.specialisation == 'Journalism').toList();
      expect(journalism.length, 5);
      expect(journalism.any((s) => s.code == 'ENGL2210'), true);

      // Translation Specialisation
      final translation = subjects.where((s) => s.specialisation == 'Translation').toList();
      expect(translation.length, 5);
      expect(translation.any((s) => s.code == 'ENGL2215'), true);

      // In-Plant Training
      expect(subjects.any((s) => s.code == 'ENGL3101'), true);
    });

    test('HNDA syllabus contains 36 required subjects across 8 semesters', () {
      final subjects = CurriculumService.officialDefaultCurriculum()
          .where((s) => s.programmeCode == 'HNDA' && !s.code.contains('TRAIN'))
          .toList();

      expect(subjects.length, 36);

      // Verify Sem 1 (Y1)
      expect(subjects.any((s) => s.code == 'HNDA1101' && s.semesterNumber == 1), true);
      // Verify Sem 4 (Y2)
      expect(subjects.any((s) => s.code == 'HNDA2201' && s.semesterNumber == 4), true);
      // Verify Sem 6 (Y3 Weekend)
      expect(subjects.any((s) => s.code == 'HNDA3201' && s.semesterNumber == 6), true);
      // Verify Sem 8 (Y4 Weekend)
      expect(subjects.any((s) => s.code == 'HNDA4201' && s.semesterNumber == 8), true);
    });
  });

  group('StudentSubjectRecord Non-Destructive Attempt History Tests', () {
    test('Maintains attempt history and marks status accurately', () {
      final record = StudentSubjectRecord(
        id: 'KAN/IT/2024/001_HNDIT1012',
        studentId: 's1',
        regNumber: 'KAN/IT/2024/001',
        subjectCode: 'HNDIT1012',
        subjectName: 'Visual Application Programming',
        semesterNumber: 1,
        status: 'Passed',
        finalMarks: 72.0,
        finalGrade: 'A',
        attemptCount: 2,
        attemptHistory: [
          {'attempt': 1, 'marks': 32.0, 'grade': 'F', 'status': 'Fail'},
          {'attempt': 2, 'marks': 72.0, 'grade': 'A', 'status': 'Pass'},
        ],
      );

      expect(record.isPassed, true);
      expect(record.isFailedOrRepeat, false);
      expect(record.attemptCount, 2);
      expect(record.attemptHistory.length, 2);
      expect(record.attemptHistory[0]['status'], 'Fail');
      expect(record.attemptHistory[1]['status'], 'Pass');
    });

    test('Flags Repeat Required on failure', () {
      final record = StudentSubjectRecord(
        id: 'KAN/IT/2024/002_HNDIT2012',
        studentId: 's2',
        regNumber: 'KAN/IT/2024/002',
        subjectCode: 'HNDIT2012',
        subjectName: 'Fundamentals of Programming',
        semesterNumber: 2,
        status: 'Repeat Required',
        finalMarks: 28.0,
        finalGrade: 'F',
        attemptCount: 1,
      );

      expect(record.isPassed, false);
      expect(record.isFailedOrRepeat, true);
    });
  });

  group('Student Model Specialisation & Elective Fields Tests', () {
    test('Correctly serializes and deserializes specialisation and electives', () {
      final student = Student(
        id: 's_special',
        name: 'Niluka Dilrukshi',
        regNumber: 'KAN/ENG/2023/040',
        course: 'HND E',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
        programmeCode: 'HNDE',
        specialisation: 'Journalism',
        selectedElectiveCodes: ['HNDIT4212', 'HNDIT4252'],
        programmeCompletionStatus: 'Completion Pending',
        outstandingRequirements: ['ENGL3101 - In-Plant Training Incomplete'],
      );

      final map = student.toMap();
      expect(map['specialisation'], 'Journalism');
      expect(map['selectedElectiveCodes'], ['HNDIT4212', 'HNDIT4252']);
      expect(map['programmeCompletionStatus'], 'Completion Pending');
      expect(map['outstandingRequirements'].length, 1);

      final reconstructed = Student.fromMap('s_special', map);
      expect(reconstructed.specialisation, 'Journalism');
      expect(reconstructed.selectedElectiveCodes, ['HNDIT4212', 'HNDIT4252']);
      expect(reconstructed.programmeCompletionStatus, 'Completion Pending');
      expect(reconstructed.outstandingRequirements[0], contains('In-Plant Training'));
    });
  });
}
