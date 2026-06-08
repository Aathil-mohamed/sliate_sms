import 'dart:io';
import 'dart:math' as math;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceRecognitionService {
  final FaceDetector _faceDetector;
  Map<String, List<double>> _registeredFaces = {};

  FaceRecognitionService()
      : _faceDetector = FaceDetector(
          options: FaceDetectorOptions(
            enableClassification: false,
            enableLandmarks: false,
            enableContours: true,
            performanceMode: FaceDetectorMode.fast,
          ),
        );

  /// Extracts comprehensive face features for recognition
  Future<List<double>?> extractFaceFeatures(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        throw Exception('No face detected');
      }

      if (faces.length > 1) {
        throw Exception('Multiple faces detected');
      }

      final face = faces.first;
      List<double> features = [];

      // 1. Bounding box features (normalized)
      features.add(face.boundingBox.left);
      features.add(face.boundingBox.top);
      features.add(face.boundingBox.width);
      features.add(face.boundingBox.height);

      // 2. Head pose angles
      features.add(face.headEulerAngleX ?? 0); // Pitch
      features.add(face.headEulerAngleY ?? 0); // Yaw
      features.add(face.headEulerAngleZ ?? 0); // Roll

      // 3. Eye features
      features.add(face.leftEyeOpenProbability ?? 0.5);
      features.add(face.rightEyeOpenProbability ?? 0.5);

      // 4. Smile detection
      features.add(face.smilingProbability ?? 0);

      // 5. Key facial landmarks - skip due to null safety issues with ML Kit
      // The contours below provide sufficient facial shape data

      // 6. Face contours for shape recognition
      // Get face contour points
      final faceContour = face.contours[FaceContourType.face];
      if (faceContour != null) {
        for (var point in faceContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      // Get left eye contour
      final leftEyeContour = face.contours[FaceContourType.leftEye];
      if (leftEyeContour != null) {
        for (var point in leftEyeContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      // Get right eye contour
      final rightEyeContour = face.contours[FaceContourType.rightEye];
      if (rightEyeContour != null) {
        for (var point in rightEyeContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      // Get upper lip contour
      final upperLipContour = face.contours[FaceContourType.upperLipTop];
      if (upperLipContour != null) {
        for (var point in upperLipContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      // Get lower lip contour
      final lowerLipContour = face.contours[FaceContourType.lowerLipBottom];
      if (lowerLipContour != null) {
        for (var point in lowerLipContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      // Get nose contour
      final noseContour = face.contours[FaceContourType.noseBottom];
      if (noseContour != null) {
        for (var point in noseContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      // Get left eyebrow contour
      final leftEyebrowContour = face.contours[FaceContourType.leftEyebrowTop];
      if (leftEyebrowContour != null) {
        for (var point in leftEyebrowContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      // Get right eyebrow contour
      final rightEyebrowContour =
          face.contours[FaceContourType.rightEyebrowTop];
      if (rightEyebrowContour != null) {
        for (var point in rightEyebrowContour.points) {
          features.add(point.x.toDouble() / face.boundingBox.width);
          features.add(point.y.toDouble() / face.boundingBox.height);
        }
      }

      return features;
    } catch (e) {
      return null;
    }
  }

  Future<List<double>?> registerFace(String regNumber, File imageFile) async {
    try {
      final features = await extractFaceFeatures(imageFile);
      if (features == null) return null;

      _registeredFaces[regNumber] = features;
      return features;
    } catch (e) {
      return null;
    }
  }

  void loadRegisteredFaces(Map<String, List<double>> faces) {
    _registeredFaces = Map<String, List<double>>.from(faces);
    print('Loaded ${_registeredFaces.length} registered faces');
  }

  Future<Map<String, dynamic>?> matchFace(File imageFile,
      {double threshold = 0.35}) async {
    try {
      final features = await extractFaceFeatures(imageFile);
      if (features == null) return null;

      String? bestMatch;
      double bestScore = 0;

      for (var entry in _registeredFaces.entries) {
        double similarity = _compareFeatures(features, entry.value);

        if (similarity > bestScore) {
          bestScore = similarity;
          bestMatch = entry.key;
        }
      }

      print('Best match: $bestMatch with score: $bestScore');

      if (bestScore >= threshold && bestMatch != null) {
        return {
          'regNumber': bestMatch,
          'confidence': bestScore,
        };
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Compares two feature vectors using multiple similarity metrics
  double _compareFeatures(List<double> features1, List<double> features2) {
    if (features1.isEmpty || features2.isEmpty) return 0.0;

    // Ensure we compare the same number of features
    int minLength = features1.length < features2.length
        ? features1.length
        : features2.length;

    // 1. Cosine similarity
    double dotProduct = 0.0;
    double norm1 = 0.0;
    double norm2 = 0.0;

    for (int i = 0; i < minLength; i++) {
      dotProduct += features1[i] * features2[i];
      norm1 += features1[i] * features1[i];
      norm2 += features2[i] * features2[i];
    }

    double cosineSimilarity = norm1 > 0 && norm2 > 0
        ? dotProduct / (math.sqrt(norm1) * math.sqrt(norm2))
        : 0.0;

    // 2. Euclidean distance (normalized)
    double sumSquaredDiff = 0.0;
    for (int i = 0; i < minLength; i++) {
      double diff = features1[i] - features2[i];
      sumSquaredDiff += diff * diff;
    }
    double euclideanDistance = math.sqrt(sumSquaredDiff);
    double euclideanSimilarity = 1.0 / (1.0 + euclideanDistance);

    // 3. Manhattan distance
    double manhattanDistance = 0.0;
    for (int i = 0; i < minLength; i++) {
      manhattanDistance += (features1[i] - features2[i]).abs();
    }
    double manhattanSimilarity = 1.0 / (1.0 + manhattanDistance);

    // Combine similarities with weights
    // Cosine is most important for direction, Euclidean for magnitude, Manhattan for robustness
    double combinedSimilarity = (cosineSimilarity * 0.5) +
        (euclideanSimilarity * 0.3) +
        (manhattanSimilarity * 0.2);

    // Normalize to 0-1 range
    return (combinedSimilarity + 1) / 2;
  }

  void dispose() {
    _faceDetector.close();
  }
}
