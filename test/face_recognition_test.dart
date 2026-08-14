import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sliate_sms/services/face_recognition_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('google_mlkit_face_detector'),
      (MethodCall methodCall) async {
        return null;
      },
    );
  });

  group('FaceRecognitionService Similarity Calculation Tests', () {
    late FaceRecognitionService faceService;

    setUp(() {
      faceService = FaceRecognitionService();
    });

    tearDown(() {
      faceService.dispose();
    });

    test('Empty or mismatched length vectors should return 0.0 similarity', () {
      final listEmpty = <double>[];
      final list191 = List.filled(191, 1.0);
      final list192 = List.filled(192, 1.0);

      expect(faceService.compareFeaturesForTest(listEmpty, list192), 0.0);
      expect(faceService.compareFeaturesForTest(list192, listEmpty), 0.0);
      expect(faceService.compareFeaturesForTest(list191, list192), 0.0);
    });

    test('Identical L2-normalized feature vectors should return 1.0 similarity', () {
      // Create a normalized vector of length 192
      final mag = math.sqrt(192.0);
      final list1 = List.filled(192, 1.0 / mag);
      final list2 = List.filled(192, 1.0 / mag);

      expect(faceService.compareFeaturesForTest(list1, list2), closeTo(1.0, 0.0001));
    });

    test('Orthogonal feature vectors should return 0.0 similarity', () {
      final list1 = List<double>.generate(192, (i) => i % 2 == 0 ? 1.0 : 0.0);
      final list2 = List<double>.generate(192, (i) => i % 2 == 1 ? 1.0 : 0.0);
      
      // L2 Normalize
      final norm1 = _normalize(list1);
      final norm2 = _normalize(list2);

      expect(faceService.compareFeaturesForTest(norm1, norm2), 0.0);
    });
  });
}

List<double> _normalize(List<double> vector) {
  double sum = 0.0;
  for (var val in vector) {
    sum += val * val;
  }
  double magnitude = math.sqrt(sum);
  if (magnitude == 0.0) return vector;
  return vector.map((val) => val / magnitude).toList();
}

