import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:sliate_sms/models/student_model.dart';

void main() {
  group('Student Model Resilience & Edge-Case Tests', () {
    test('photoBytes handles valid raw base64 and data URI prefixes', () {
      final sampleBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
      final rawBase64 = base64Encode(sampleBytes);
      final dataUriBase64 = 'data:image/jpeg;base64,$rawBase64';

      final studentRaw = Student(
        id: '1',
        name: 'Test Student',
        regNumber: 'KAN/IT/2024/001',
        course: 'HND IT',
        faceImageBase64: rawBase64,
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );

      final studentDataUri = Student(
        id: '2',
        name: 'Test Student 2',
        regNumber: 'KAN/IT/2024/002',
        course: 'HND IT',
        faceImageBase64: dataUriBase64,
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );

      expect(studentRaw.photoBytes, isNotNull);
      expect(studentRaw.photoBytes, equals(sampleBytes));

      expect(studentDataUri.photoBytes, isNotNull);
      expect(studentDataUri.photoBytes, equals(sampleBytes));
    });

    test('photoBytes safely catches corrupted strings and whitespace without throwing', () {
      final studentEmpty = Student(
        id: '3',
        name: 'Empty Image',
        regNumber: 'KAN/IT/2024/003',
        course: 'HND IT',
        faceImageBase64: '   \n  ',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );

      final studentCorrupted = Student(
        id: '4',
        name: 'Corrupted Image',
        regNumber: 'KAN/IT/2024/004',
        course: 'HND IT',
        faceImageBase64: 'this_is_not_valid_base64!!!@@@###',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );

      expect(studentEmpty.photoBytes, isNull);
      expect(studentCorrupted.photoBytes, isNull);
    });

    test('displayDepartment normalizes compact and space-separated department strings', () {
      final sHndIt = Student(
        id: '5',
        name: 'IT',
        regNumber: '1',
        course: 'HNDIT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );
      final sHndE = Student(
        id: '6',
        name: 'E',
        regNumber: '2',
        course: 'hnde',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );
      final sHndA = Student(
        id: '7',
        name: 'A',
        regNumber: '3',
        course: 'HndA',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );

      expect(sHndIt.displayDepartment, 'HND IT');
      expect(sHndE.displayDepartment, 'HND E');
      expect(sHndA.displayDepartment, 'HND A');
    });

    test('initials generates accurate monogram across single, double, and whitespace names', () {
      final s1 = Student(
        id: '8',
        name: 'John Doe',
        regNumber: '1',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );
      final s2 = Student(
        id: '9',
        name: '  Alice  Bob  Charlie  ',
        regNumber: '2',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );
      final s3 = Student(
        id: '10',
        name: 'Madonna',
        regNumber: '3',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );
      final s4 = Student(
        id: '11',
        name: '',
        regNumber: '4',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: DateTime.now(),
      );

      expect(s1.initials, 'JD');
      expect(s2.initials, 'AC');
      expect(s3.initials, 'M');
      expect(s4.initials, '?');
    });

    test('Student progression in training belongs to institutional academic year', () {
      final now = DateTime.now();
      final trainingStudentIT = Student(
        id: '12',
        name: 'Training Student IT',
        regNumber: 'KAN/IT/2023/001',
        course: 'HND IT',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year - 2, now.month - 2, 1),
        isTrainingEligible: true,
      );

      final trainingStudentHNDA = Student(
        id: '13',
        name: 'Training Student HNDA',
        regNumber: 'KAN/ACC/2021/001',
        course: 'HND A',
        faceImageBase64: '',
        faceFeatures: [],
        registeredAt: now,
        admissionDate: DateTime(now.year - 4, now.month - 2, 1),
        isTrainingEligible: true,
      );

      expect(trainingStudentIT.displayAcademicYear, 'Second Year');
      expect(trainingStudentIT.displayAcademicStatus, 'Training Eligible');
      expect(trainingStudentIT.displaySemester, 'Training Period (6 Months)');

      expect(trainingStudentHNDA.displayAcademicYear, 'Fourth Year');
      expect(trainingStudentHNDA.displayAcademicStatus, 'Training Eligible');
      expect(trainingStudentHNDA.displaySemester, 'Training Period (6 Months)');
    });
  });
}
