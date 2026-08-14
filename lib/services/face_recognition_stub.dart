import 'package:camera/camera.dart' show XFile;

class FaceRecognitionService {
  Future<List<double>?> extractFaceFeatures(XFile imageFile) async => null;
  Future<List<double>?> registerFace(String regNumber, XFile imageFile) async => null;
  void loadRegisteredFaces(Map<String, List<double>> faces) {}
  Future<Map<String, dynamic>?> matchFace(XFile imageFile, {double threshold = 0.65}) async => null;
  double compareFeaturesForTest(List<double> features1, List<double> features2) => 0.0;
  void dispose() {}
}
