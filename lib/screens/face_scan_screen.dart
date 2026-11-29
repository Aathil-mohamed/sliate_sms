import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/face_recognition_service.dart';
import '../models/student_model.dart';
import '../core/theme.dart';
import 'camera_capture_screen.dart';
import 'dept_admin/student_profile_screen.dart';
import 'shared/student_results_viewer.dart';

class FaceScanScreen extends StatefulWidget {
  const FaceScanScreen({super.key});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  XFile? _capturedImage;
  bool _isLoading = false;
  String _statusMessage = 'Take a photo to process matching';
  Color _statusColor = Colors.grey;

  List<Student> _registeredStudents = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRegisteredFaces();
    });
  }

  Future<void> _loadRegisteredFaces() async {
    try {
      if (!mounted) return;
      final auth = Provider.of<AuthService>(context, listen: false);
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      final faceService = Provider.of<FaceRecognitionService>(context, listen: false);

      final dept = auth.currentDepartment;
      final students = dept != null 
          ? await firestoreService.getStudentsByDepartment(dept)
          : await firestoreService.getAllStudents();

      setState(() {
        _registeredStudents = students;
      });

      final faceMap = <String, List<double>>{};
      for (var student in students) {
        if (student.faceFeatures.isNotEmpty) {
          faceMap[student.regNumber.toUpperCase()] = student.faceFeatures;
        }
      }

      faceService.loadRegisteredFaces(faceMap);
    } catch (e) {
      debugPrint('Error loading faces: $e');
    }
  }

  Future<void> _takePhoto() async {
    final XFile? pickedFile = await Navigator.push<XFile?>(
      context,
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
    );

    if (pickedFile != null) {
      setState(() {
        _capturedImage = pickedFile;
        _statusMessage = 'Processing...';
        _statusColor = SlateTheme.primaryDeepIndigo;
      });

      if (kIsWeb) {
        await _webStudentSelector();
      } else {
        await _processFaceMatch();
      }
    }
  }

  Future<void> _webStudentSelector() async {
    if (_registeredStudents.isEmpty) {
      setState(() {
        _statusMessage = 'No registered students found.';
        _statusColor = SlateTheme.error;
        _capturedImage = null;
      });
      return;
    }

    final selected = await showDialog<Student>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Student (Web Mock Mode)'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _registeredStudents.length,
            itemBuilder: (_, i) {
              final s = _registeredStudents[i];
              return ListTile(
                leading: const Icon(Icons.person),
                title: Text(s.name),
                subtitle: Text(s.regNumber),
                onTap: () => Navigator.pop(ctx, s),
              );
            },
          ),
        ),
      ),
    );

    if (selected != null) {
      _redirectToProfile(selected, '100.0 (Web Mock)');
    } else {
      setState(() {
        _statusMessage = 'Cancelled.';
        _statusColor = Colors.grey;
        _capturedImage = null;
      });
    }
  }

  Future<void> _processFaceMatch() async {
    if (_capturedImage == null) return;
    setState(() => _isLoading = true);

    try {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      final faceService = Provider.of<FaceRecognitionService>(context, listen: false);

      final match = await faceService.matchFace(_capturedImage!, threshold: 0.65);
      if (match == null) {
        setState(() {
          _statusMessage = 'Face not recognized! Please try again.';
          _statusColor = SlateTheme.error;
          _capturedImage = null;
          _isLoading = false;
        });
        return;
      }

      final String regNumber = match['regNumber'];
      final double confidence = match['confidence'] ?? 0.0;
      final String confidencePercent = (confidence * 100).toStringAsFixed(1);
      final Student? student = await firestoreService.getStudentByRegNumber(regNumber);

      if (student == null) {
        setState(() {
          _statusMessage = 'Student record mismatch.';
          _statusColor = SlateTheme.error;
          _isLoading = false;
        });
        return;
      }

      if (!mounted) return;
      final auth = Provider.of<AuthService>(context, listen: false);
      if (auth.currentDepartment != null &&
          student.displayDepartment != auth.currentDepartment) {
        setState(() {
          _statusMessage = 'Access Denied: This student belongs to ${student.displayDepartment}.';
          _statusColor = SlateTheme.error;
          _isLoading = false;
        });
        return;
      }

      _redirectToProfile(student, confidencePercent);
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: ${e.toString()}';
        _statusColor = SlateTheme.error;
        _isLoading = false;
      });
    }
  }

  void _redirectToProfile(Student student, String confidencePercent) async {
    final fs = Provider.of<FirestoreService>(context, listen: false);
    bool isNewMark = false;
    try {
      final session = await fs.createOrGetActiveSession(
        department: student.displayDepartment,
        batch: student.displayBatch,
        academicYear: student.displayAcademicYear,
        semester: student.displaySemester,
        subjectCode: 'GEN',
        subjectName: 'General Lecture Session',
      );
      isNewMark = await fs.markAttendance(
        sessionId: session.id,
        student: student,
        method: 'Face',
        confidence: double.tryParse(confidencePercent) ?? 95.0,
      );
    } catch (_) {}

    setState(() {
      _statusMessage = isNewMark
          ? 'Attendance Marked Present! (Confidence: $confidencePercent%)'
          : 'Already Marked Present Today! ($confidencePercent%)';
      _statusColor = SlateTheme.success;
      _isLoading = false;
    });

    await Future.delayed(const Duration(milliseconds: 1200));

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: SlateTheme.success, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: SlateTheme.successLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isNewMark ? '✓ Attendance Recorded: Present' : '✓ Already Checked-In for Today',
                style: const TextStyle(color: SlateTheme.success, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            Text('Reg No: ${student.regNumber}', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('Department: ${student.displayDepartment}'),
            Text('Confidence Match: $confidencePercent%'),
            const SizedBox(height: 16),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.person_outline, color: Colors.indigo),
              title: const Text('View Full Student Profile'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => StudentProfileScreen(student: student)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.analytics_outlined, color: Colors.amber),
              title: const Text('View Exam Results'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => StudentResultsViewer(student: student)),
                );
              },
            ),
          ],
        ),
        actions: [
          ElevatedButton.icon(
            icon: const Icon(Icons.camera_alt),
            label: const Text('Scan Next Student'),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _capturedImage = null;
                _statusMessage = 'Ready to scan next student';
                _statusColor = Colors.grey;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCapturedImagePreview() {
    if (_capturedImage == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.face, size: 80, color: Colors.grey),
            SizedBox(height: 8),
            Text('No profile photo scanned'),
          ],
        ),
      );
    }

    if (kIsWeb) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.network(_capturedImage!.path, fit: BoxFit.cover),
      );
    }

    return FutureBuilder<Uint8List>(
      future: _capturedImage!.readAsBytes(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(snapshot.data!, fit: BoxFit.cover),
          );
        }
        return const Center(child: CircularProgressIndicator());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Biometric Profile Lookup'),
        backgroundColor: SlateTheme.primaryDeepIndigo,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _statusColor == Colors.grey ? SlateTheme.primaryDeepIndigo.withValues(alpha: 0.3) : _statusColor, 
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _statusColor.withValues(alpha: 0.1),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: Stack(
                  children: [
                    Positioned.fill(child: _buildCapturedImagePreview()),
                    // Tech corners
                    if (_capturedImage == null)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: ScannerFramePainter(color: SlateTheme.primaryDeepIndigo.withValues(alpha: 0.7)),
                        ),
                      ),
                    if (_isLoading)
                      const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: SlateTheme.accentGold, strokeWidth: 3),
                            SizedBox(height: 16),
                            Text(
                              'ANALYZING FACE...',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                letterSpacing: 2,
                                shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                              ),
                            )
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _statusColor == Colors.grey 
                  ? SlateTheme.primaryDeepIndigo.withValues(alpha: 0.06) 
                  : _statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _statusColor == Colors.grey 
                    ? SlateTheme.primaryDeepIndigo.withValues(alpha: 0.15) 
                    : _statusColor.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _statusColor == SlateTheme.success 
                      ? Icons.verified 
                      : _statusColor == SlateTheme.error 
                          ? Icons.error 
                          : Icons.info_outline,
                  color: _statusColor == Colors.grey ? SlateTheme.primaryDeepIndigo : _statusColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _statusColor == Colors.grey ? SlateTheme.textPrimary : _statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _takePhoto,
              icon: const Icon(Icons.camera_alt, color: Colors.white),
              label: Text(
                _isLoading ? 'PROCESSING EMBEDDINGS...' : 'START BIOMETRIC SCAN',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                backgroundColor: SlateTheme.primaryDeepIndigo,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Scanner corners custom painter ───────────────────────────────────────────
class ScannerFramePainter extends CustomPainter {
  final Color color;
  ScannerFramePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    const length = 24.0;

    // Top Left
    canvas.drawLine(const Offset(16, 16), const Offset(16 + length, 16), paint);
    canvas.drawLine(const Offset(16, 16), const Offset(16, 16 + length), paint);

    // Top Right
    canvas.drawLine(Offset(size.width - 16, 16), Offset(size.width - 16 - length, 16), paint);
    canvas.drawLine(Offset(size.width - 16, 16), Offset(size.width - 16, 16 + length), paint);

    // Bottom Left
    canvas.drawLine(Offset(16, size.height - 16), Offset(16 + length, size.height - 16), paint);
    canvas.drawLine(Offset(16, size.height - 16), Offset(16, size.height - 16 - length), paint);

    // Bottom Right
    canvas.drawLine(Offset(size.width - 16, size.height - 16), Offset(size.width - 16 - length, size.height - 16), paint);
    canvas.drawLine(Offset(size.width - 16, size.height - 16), Offset(size.width - 16, size.height - 16 - length), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
