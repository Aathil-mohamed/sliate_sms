import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/programme_config_model.dart';

/// Service responsible for managing SLIATE ATI Academic Programme configurations.
/// Completely decoupled and dynamic: administrators can configure semesters,
/// schedules, and training durations without code modifications.
class ProgrammeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  CollectionReference get _configsCol => _firestore.collection('programme_configs');

  /// Seeds default SLIATE programme configurations into Firestore if not already present.
  Future<void> initializeDefaultProgrammes() async {
    try {
      final snap = await _configsCol.limit(1).get();
      if (snap.docs.isEmpty) {
        final defaults = ProgrammeConfig.initialDefaults();
        final batch = _firestore.batch();
        for (final prog in defaults) {
          batch.set(_configsCol.doc(prog.id), prog.toMap());
        }
        await batch.commit();
      }
    } catch (e) {
      // In offline/limited mode, defaults will still be supplied via code fallbacks
    }
  }

  /// Fetches all configured programmes from Firestore. Falls back to institutional defaults.
  Future<List<ProgrammeConfig>> getAllProgrammes() async {
    try {
      final snap = await _configsCol.get();
      if (snap.docs.isNotEmpty) {
        return snap.docs
            .map((doc) =>
                ProgrammeConfig.fromMap(doc.id, doc.data() as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return ProgrammeConfig.initialDefaults();
  }

  /// Fetches the configuration for a specific programme and study mode.
  Future<ProgrammeConfig> getProgrammeConfig(String code, {String studyMode = 'Full-Time'}) async {
    final cleanCode = code.toUpperCase().replaceAll(' ', '');
    final docId = '$cleanCode-${studyMode == 'Part-Time' ? 'PT' : 'FT'}';

    try {
      final doc = await _configsCol.doc(docId).get();
      if (doc.exists && doc.data() != null) {
        return ProgrammeConfig.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }
    } catch (_) {}

    // Fallback to default configs
    final defaults = ProgrammeConfig.initialDefaults();
    final match = defaults.firstWhere(
      (p) =>
          p.code.toUpperCase() == cleanCode &&
          p.studyMode.toLowerCase() == studyMode.toLowerCase(),
      orElse: () => defaults.firstWhere(
        (p) => p.code.toUpperCase() == cleanCode,
        orElse: () => ProgrammeConfig.defaultHnditFullTime(),
      ),
    );
    return match;
  }

  /// Saves or updates a programme configuration in Firestore.
  Future<void> saveProgrammeConfig(ProgrammeConfig config) async {
    await _configsCol.doc(config.id).set(config.toMap(), SetOptions(merge: true));
  }
}
