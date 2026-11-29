/// Conditional export — selects the correct FaceRecognitionService implementation
/// based on the target platform:
///   - Web       → face_recognition_service_web.dart   (mock, no native deps)
///   - Mobile/Desktop → face_recognition_service_mobile.dart (ML Kit + TFLite)
///
/// The stub file is the fallback when neither dart.library.io nor dart.library.js_util
/// is present (shouldn't happen in practice, but satisfies the Dart compiler).
library;

export 'face_recognition_stub.dart'
    if (dart.library.io) 'face_recognition_service_mobile.dart'
    if (dart.library.js_util) 'face_recognition_service_web.dart';
