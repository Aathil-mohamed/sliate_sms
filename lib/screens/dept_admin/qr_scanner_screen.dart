import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../services/qr_service.dart';
import 'student_profile_screen.dart';
import '../shared/student_results_viewer.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _processed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_processed) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final String code = barcode.rawValue!;
    final String? studentId = QrService.extractStudentId(code);

    if (studentId != null) {
      setState(() {
        _processed = true;
      });
      _controller.stop();

      final auth = Provider.of<AuthService>(context, listen: false);
      final fs = Provider.of<FirestoreService>(context, listen: false);
      final student = await fs.getStudentById(studentId);

      if (!mounted) return;

      if (student != null) {
        if (auth.currentDepartment != null &&
            student.displayDepartment != auth.currentDepartment) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Access Denied: This student belongs to ${student.displayDepartment}, not ${auth.currentDepartment}.',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 2),
            ),
          );
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            setState(() => _processed = false);
            _controller.start();
          }
          return;
        }

        bool isNewMark = false;
        try {
          final session = await fs.createOrGetActiveSession(
            department: student.displayDepartment,
            batch: student.displayBatch,
            academicYear: student.displayAcademicYear,
            semester: student.displaySemester,
            subjectCode: 'GEN',
            subjectName: 'QR Gate Check-In',
          );
          isNewMark = await fs.markAttendance(
            sessionId: session.id,
            student: student,
            method: 'QR',
            confidence: 100.0,
          );
        } catch (_) {}

        if (!mounted) return;

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.qr_code_scanner, color: Colors.indigo, size: 28),
                const SizedBox(width: 8),
                Expanded(child: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Text(
                    isNewMark ? '✓ Attendance Recorded: Present (QR Verified)' : '✓ Already Checked-In for Today',
                    style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Reg No: ${student.regNumber}', style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('Department: ${student.displayDepartment}'),
                const SizedBox(height: 14),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.person_outline, color: Colors.indigo),
                  title: const Text('View Student Profile'),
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
                icon: const Icon(Icons.refresh),
                label: const Text('Scan Next Code'),
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => _processed = false);
                  _controller.start();
                },
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Student not found in database!'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          setState(() => _processed = false);
          _controller.start();
        }
      }
    } else {
      setState(() {
        _processed = true;
      });
      _controller.stop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Access Denied: Only system-generated SLIATE QR codes are accepted.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() => _processed = false);
        _controller.start();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Student QR')),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Align QR code inside the frame',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
