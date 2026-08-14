import 'dart:math' as math;
import 'package:camera/camera.dart' show XFile;
import 'package:flutter/foundation.dart';

/// Web-compatible mock implementation of FaceRecognitionService.
/// On web, native TFLite and ML Kit are unavailable.
/// Registration generates a deterministic pseudorandom 192-d embedding seeded by the
/// registration number (so the same reg number always produces the same vector, which
/// makes "match" reliable within a single session).
/// Attendance matching simply does cosine similarity on the stored vectors.
class FaceRecognitionService {
  Map<String, List<double>> _registeredFaces = {};

  Future<List<double>?> extractFaceFeatures(XFile imageFile) async {
    // On web, we generate a mock embedding (camera bytes exist but TFLite is unavailable)
    return _generateMockEmbedding(imageFile.name);
  }

  List<double> _generateMockEmbedding(String seed) {
    final rng = math.Random(seed.hashCode);
    final vec = List<double>.generate(192, (_) => rng.nextDouble() * 2 - 1);
    return _l2Normalize(vec);
  }

  List<double> _l2Normalize(List<double> vector) {
    double sum = 0.0;
    for (var val in vector) {
      sum += val * val;
    }
    double magnitude = math.sqrt(sum);
    if (magnitude == 0.0) return vector;
    return vector.map((val) => val / magnitude).toList();
  }

  Future<List<double>?> registerFace(String regNumber, XFile imageFile) async {
    final embedding = _generateMockEmbedding(regNumber);
    _registeredFaces[regNumber] = embedding;
    debugPrint('[WEB] Registered mock face for $regNumber');
    return embedding;
  }

  void loadRegisteredFaces(Map<String, List<double>> faces) {
    _registeredFaces = Map<String, List<double>>.from(faces);
    debugPrint('[WEB] Loaded ${_registeredFaces.length} registered faces');
  }

  Future<Map<String, dynamic>?> matchFace(XFile imageFile,
      {double threshold = 0.65}) async {
    if (_registeredFaces.isEmpty) return null;

    // On web, we don't have real face detection, so just return null to let
    // the attendance screen fall through to the manual web selector.
    return null;
  }

  double compareFeaturesForTest(List<double> features1, List<double> features2) {
    if (features1.length != features2.length) return 0.0;
    double dot = 0.0;
    for (int i = 0; i < features1.length; i++) {
      dot += features1[i] * features2[i];
    }
    return dot;
  }

  void dispose() {
    // Nothing to dispose on web
  }
}
