import 'dart:io';
import 'dart:math' as math;
import 'package:camera/camera.dart' show XFile;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class FaceRecognitionService {
  final FaceDetector _faceDetector;
  Interpreter? _interpreter;
  Map<String, List<double>> _registeredFaces = {};

  FaceRecognitionService()
      : _faceDetector = FaceDetector(
          options: FaceDetectorOptions(
            enableClassification: false,
            enableLandmarks: false,
            enableContours: false,
            performanceMode: FaceDetectorMode.fast,
          ),
        );

  Future<void> _initializeInterpreter() async {
    if (_interpreter != null) return;
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/models/mobilefacenet.tflite',
        options: InterpreterOptions()..threads = 4,
      );
      debugPrint('MobileFaceNet interpreter loaded successfully.');
    } catch (e) {
      debugPrint('Failed to load interpreter: $e');
      rethrow;
    }
  }

  /// Extracts 192-dimensional MobileFaceNet face embedding from an image
  Future<List<double>?> extractFaceFeatures(XFile imageFile) async {
    try {
      final file = File(imageFile.path);
      final inputImage = InputImage.fromFile(file);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        throw Exception('No face detected');
      }

      if (faces.length > 1) {
        throw Exception('Multiple faces detected');
      }

      // Ensure model is initialized
      await _initializeInterpreter();

      // Read image and crop the face bounding box
      final bytes = await file.readAsBytes();
      final originalImage = img.decodeImage(bytes);
      if (originalImage == null) {
        throw Exception('Failed to decode image');
      }

      // Bake orientation into pixels
      final orientedImage = img.bakeOrientation(originalImage);

      final face = faces.first;
      final boundingBox = face.boundingBox;

      final x = boundingBox.left.toInt();
      final y = boundingBox.top.toInt();
      final w = boundingBox.width.toInt();
      final h = boundingBox.height.toInt();

      final cropX = x.clamp(0, orientedImage.width);
      final cropY = y.clamp(0, orientedImage.height);
      final cropW = w.clamp(0, orientedImage.width - cropX);
      final cropH = h.clamp(0, orientedImage.height - cropY);

      if (cropW <= 0 || cropH <= 0) {
        throw Exception('Invalid face bounding box');
      }

      // Crop face
      final img.Image croppedFace = img.copyCrop(
        orientedImage,
        x: cropX,
        y: cropY,
        width: cropW,
        height: cropH,
      );

      // Resize face to 112x112
      final img.Image resized = img.copyResize(croppedFace, width: 112, height: 112);

      // Format input tensor shape [1, 112, 112, 3] and normalize values to [-1.0, 1.0]
      var input = List.generate(
        1,
        (imageIndex) => List.generate(
          112,
          (y) => List.generate(
            112,
            (x) {
              final pixel = resized.getPixel(x, y);
              final r = (pixel.r - 127.5) / 128.0;
              final g = (pixel.g - 127.5) / 128.0;
              final b = (pixel.b - 127.5) / 128.0;
              return [r, g, b];
            },
          ),
        ),
      );

      // Run inference
      var output = List.generate(1, (_) => List<double>.filled(192, 0.0));
      _interpreter!.run(input, output);

      final List<double> rawEmbedding = List<double>.from(output[0]);
      final List<double> normalizedEmbedding = _l2Normalize(rawEmbedding);
      return normalizedEmbedding;
    } catch (e) {
      debugPrint('Error extracting features: $e');
      return null;
    }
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
    debugPrint('Loaded ${_registeredFaces.length} registered faces');
  }

  Future<Map<String, dynamic>?> matchFace(XFile imageFile,
      {double threshold = 0.65}) async {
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

      debugPrint('Best match: $bestMatch with score: $bestScore');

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

  /// Compares two feature vectors using cosine similarity of normalized shape vectors
  double _compareFeatures(List<double> features1, List<double> features2) {
    if (features1.isEmpty || features2.isEmpty) return 0.0;

    // Enforce matching dimensions (192 features for MobileFaceNet)
    if (features1.length != 192 || features2.length != 192) {
      debugPrint('Feature vector length mismatch: ${features1.length} vs ${features2.length}');
      return 0.0;
    }

    double dotProduct = 0.0;
    for (int i = 0; i < 192; i++) {
      dotProduct += features1[i] * features2[i];
    }

    return dotProduct;
  }

  /// Exposed for testing similarity calculation
  double compareFeaturesForTest(List<double> features1, List<double> features2) {
    return _compareFeatures(features1, features2);
  }

  void dispose() {
    try {
      _faceDetector.close();
      _interpreter?.close();
    } catch (e) {
      debugPrint('Error closing face detector: $e');
    }
  }
}
