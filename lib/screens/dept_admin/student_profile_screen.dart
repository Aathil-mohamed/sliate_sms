import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/theme.dart';
import '../../models/student_model.dart';
import '../shared/student_qr_screen.dart';
import '../../services/id_card_generator.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../models/attendance_model.dart';
import '../../services/academic_progression_service.dart';
import '../../services/training_service.dart';
import '../../models/training_placement_model.dart';
import '../training/training_hub_screen.dart';
import '../student/student_academic_progress_screen.dart';

class StudentProfileScreen extends StatefulWidget {
  final Student student;

  const StudentProfileScreen({super.key, required this.student});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  Future<void> _printStudentDetails() async {
    pw.MemoryImage? logoImage;
    try {
      final logoBytes = await rootBundle.load('assets/images/sliate_logo.png');
      logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {}

    final s = widget.student;
    pw.MemoryImage? studentPhotoImage;
    final photoData = s.photoBytes;
    if (photoData != null) {
      try {
        studentPhotoImage = pw.MemoryImage(photoData);
      } catch (_) {}
    }

    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header with official emblem
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (logoImage != null) ...[
                    pw.Container(
                      width: 44,
                      height: 44,
                      decoration: const pw.BoxDecoration(shape: pw.BoxShape.circle),
                      child: pw.ClipOval(child: pw.Image(logoImage)),
                    ),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'SLIATE STUDENT PROFILE',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#1B1464'),
                          ),
                        ),
                        pw.Text(
                          'Sri Lanka Institute of Advanced Technological Education',
                          style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#F0F2F8'),
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: PdfColor.fromHex('#1B1464'), width: 0.8),
                    ),
                    child: pw.Text(
                      s.displayDepartment,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#1B1464'),
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Divider(thickness: 1.5, color: PdfColor.fromHex('#2D2680')),
              pw.SizedBox(height: 20),

              // Basic Info Row
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          s.name,
                          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Registration No: ${s.regNumber}',
                          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text('Department: ${s.displayDepartment}', style: const pw.TextStyle(fontSize: 11)),
                        pw.Text('Academic Year: ${s.displayAcademicYear}', style: const pw.TextStyle(fontSize: 11)),
                        pw.Text('Semester: ${s.displaySemester}', style: const pw.TextStyle(fontSize: 11)),
                        pw.Text('Batch: ${s.displayBatch}', style: const pw.TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                  // If face image base64 is available, render it
                  if (studentPhotoImage != null)
                    pw.Container(
                      width: 90,
                      height: 110,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey400, width: 1),
                      ),
                      child: pw.Image(
                        studentPhotoImage,
                        fit: pw.BoxFit.cover,
                      ),
                    ),
                ],
              ),
              pw.SizedBox(height: 30),

              // Section: Personal Details
              pw.Text(
                'Personal Information',
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#2D2680')),
              ),
              pw.Divider(thickness: 1, color: PdfColors.grey300),
              pw.SizedBox(height: 8),

              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildPdfDetail('NIC Number', s.nicNumber),
                        _buildPdfDetail('Gender', s.gender),
                        _buildPdfDetail('Date of Birth', s.dateOfBirth != null ? DateFormat('yyyy-MM-dd').format(s.dateOfBirth!) : null),
                        _buildPdfDetail('Age', s.age != null ? '${s.age} years' : null),
                      ],
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildPdfDetail('Email Address', s.email),
                        _buildPdfDetail('Phone Number', s.phone),
                        _buildPdfDetail('Enrollment Date', s.admissionDate != null ? DateFormat('yyyy-MM-dd').format(s.admissionDate!) : null),
                        _buildPdfDetail('Status', s.displayStatus),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),

              _buildPdfDetail('Home Address', s.address),
              pw.SizedBox(height: 30),

              // Section: Emergency Details
              pw.Text(
                'Emergency & Guardian Information',
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#2D2680')),
              ),
              pw.Divider(thickness: 1, color: PdfColors.grey300),
              pw.SizedBox(height: 8),

              pw.Row(
                children: [
                  pw.Expanded(
                    child: _buildPdfDetail('Guardian Name', s.parentName),
                  ),
                  pw.Expanded(
                    child: _buildPdfDetail('Emergency Contact', s.emergencyContact),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'SD_${s.regNumber.replaceAll('/', '_')}',
    );
  }

  static pw.Widget _buildPdfDetail(String label, String? value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(text: '$label: ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.TextSpan(text: value ?? 'Not Provided', style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'View QR Code',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => StudentQrScreen(student: s)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print Student Details',
            onPressed: _printStudentDetails,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CV Header Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Photo or Initials
                        Builder(
                          builder: (context) {
                            final bytes = s.photoBytes;
                            if (bytes != null) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  bytes,
                                  width: 90,
                                  height: 110,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => CircleAvatar(
                                    radius: 40,
                                    backgroundColor: SlateTheme.primaryLighter,
                                    child: Text(
                                      s.initials,
                                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo),
                                    ),
                                  ),
                                ),
                              );
                            }
                            return CircleAvatar(
                              radius: 40,
                              backgroundColor: SlateTheme.primaryLighter,
                              child: Text(
                                s.initials,
                                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 20),
                        // Basic Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.regNumber,
                                style: const TextStyle(color: SlateTheme.textSecondary, fontSize: 16, fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Chip(
                                    label: Text(s.displayDepartment),
                                    backgroundColor: SlateTheme.primaryDeepIndigo.withValues(alpha: 0.1),
                                    labelStyle: const TextStyle(color: SlateTheme.primaryDeepIndigo, fontWeight: FontWeight.bold),
                                  ),
                                  Chip(
                                    label: Text(s.displayAcademicYear),
                                    backgroundColor: SlateTheme.success.withValues(alpha: 0.1),
                                    labelStyle: const TextStyle(color: SlateTheme.success, fontWeight: FontWeight.bold),
                                  ),
                                  Chip(
                                    label: Text(s.displaySemester),
                                    backgroundColor: Colors.amber.withValues(alpha: 0.1),
                                    labelStyle: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _printStudentDetails,
                            icon: const Icon(Icons.print, color: Colors.white),
                            label: const Text('PRINT DETAILS', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: SlateTheme.primaryDeepIndigo,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => IdCardGenerator.printIdCard(s),
                            icon: const Icon(Icons.badge, color: Colors.white),
                            label: const Text('PRINT ID CARD', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: SlateTheme.accentDarkGold,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Attendance & 80% Rule Exam Eligibility Section
            _buildSectionHeader('Attendance & Exam Eligibility'),
            FutureBuilder<StudentAttendanceStats>(
              future: Provider.of<FirestoreService>(context, listen: false).getStudentAttendanceStats(s),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  );
                }

                final stats = snapshot.data ?? StudentAttendanceStats(regNumber: s.regNumber, totalSessions: 1, attendedSessions: 1);
                final percent = stats.percentage;
                final isEligible = stats.isExamEligible;

                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Overall Attendance', style: TextStyle(fontSize: 14, color: SlateTheme.textSecondary)),
                                const SizedBox(height: 4),
                                Text(
                                  '${percent.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: isEligible ? SlateTheme.success : SlateTheme.error,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isEligible ? SlateTheme.successLight : SlateTheme.errorLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isEligible ? SlateTheme.success : SlateTheme.error,
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isEligible ? Icons.verified : Icons.warning_amber_rounded,
                                    color: isEligible ? SlateTheme.success : SlateTheme.error,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isEligible ? 'EXAM ELIGIBLE (≥ 80%)' : 'BARRED (< 80%)',
                                    style: TextStyle(
                                      color: isEligible ? SlateTheme.success : SlateTheme.error,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (percent / 100.0).clamp(0.0, 1.0),
                            minHeight: 10,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isEligible ? SlateTheme.success : SlateTheme.error,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Classes Attended: ${stats.attendedSessions} / ${stats.totalSessions}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                            const Text(
                              'SLIATE 80% Rule',
                              style: TextStyle(fontSize: 12, color: SlateTheme.textHint, fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),

            // Academic Progression & Results Standing
            _buildSectionHeader('Academic Progression & Standing'),
            _buildAcademicProgressionCard(s),
            const SizedBox(height: 20),

            // Industrial Training Module
            _buildSectionHeader('Industrial / In-Plant Training'),
            _buildIndustrialTrainingCard(s),
            const SizedBox(height: 24),

            // Profile Sections
            _buildSectionHeader('Personal details'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildDetailRow(Icons.badge_outlined, 'NIC Number', s.nicNumber),
                    _buildDetailRow(Icons.wc, 'Gender', s.gender),
                    _buildDetailRow(Icons.cake_outlined, 'Date of Birth', s.dateOfBirth != null ? DateFormat('yyyy-MM-dd').format(s.dateOfBirth!) : null),
                    _buildDetailRow(Icons.hourglass_empty, 'Age', s.age != null ? '${s.age} years' : null),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            _buildSectionHeader('Contact information'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildDetailRow(Icons.phone_outlined, 'Phone Number', s.phone),
                    _buildDetailRow(Icons.email_outlined, 'Email Address', s.email),
                    _buildDetailRow(Icons.home_outlined, 'Home Address', s.address),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            _buildSectionHeader('Emergency & academic info'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildDetailRow(Icons.escalator_warning_outlined, 'Guardian Name', s.parentName),
                    _buildDetailRow(Icons.contact_phone_outlined, 'Emergency Contact', s.emergencyContact),
                    _buildDetailRow(Icons.calendar_today_outlined, 'Admission Date', s.admissionDate != null ? DateFormat('yyyy-MM-dd').format(s.admissionDate!) : null),
                    _buildDetailRow(Icons.groups_outlined, 'Batch', s.displayBatch),
                    _buildDetailRow(Icons.history_edu, 'Academic Year', s.displayAcademicYear),
                    _buildDetailRow(Icons.class_outlined, 'Current Semester', s.displaySemester),
                    _buildDetailRow(Icons.check_circle_outline, 'Academic Status', s.displayAcademicStatus),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: SlateTheme.primaryDeepIndigo,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: SlateTheme.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: SlateTheme.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  value ?? 'Not Provided',
                  style: const TextStyle(fontSize: 14, color: SlateTheme.textPrimary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAcademicProgressionCard(Student s) {
    Color statusColor = Colors.blue;
    if (s.displayAcademicStatus == 'Programme Completed' || s.displayAcademicStatus == 'Training Completed') {
      statusColor = Colors.green;
    } else if (s.displayAcademicStatus == 'Repeat Required') {
      statusColor = Colors.red;
    } else if (s.displayAcademicStatus == 'Training Eligible' || s.displayAcademicStatus == 'Training in Progress') {
      statusColor = Colors.orange;
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Official Academic Status', style: TextStyle(fontSize: 13, color: SlateTheme.textSecondary)),
                    const SizedBox(height: 4),
                    Text(
                      s.displayAcademicStatus,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    '${s.displayProgrammeCode} • ${s.displayStudyMode}',
                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
            if (s.failedSubjectCodes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Requires Repeat: ${s.failedSubjectCodes.join(", ")}',
                        style: TextStyle(color: Colors.red.shade900, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SlateTheme.primaryDeepIndigo,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.school, size: 18, color: Colors.white),
                label: const Text('View Full Academic Progress & Transcript', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => StudentAcademicProgressScreen(student: s)),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.rule_folder_outlined, size: 18),
                label: const Text('Evaluate Progression & Results'),
                onPressed: () => _evaluateProgression(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _evaluateProgression(Student s) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final progService = AcademicProgressionService();
      final eval = await progService.evaluateProgression(s);
      await progService.applyEvaluationToStudent(eval);

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Academic Standing: ${eval.recommendedStatus}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eval.evaluationSummary, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 12),
              Text('Programme: ${eval.programmeConfig.title}', style: const TextStyle(fontSize: 13, color: Colors.grey)),
              Text('Total Semesters: ${eval.programmeConfig.totalSemesters} (${eval.programmeConfig.totalAcademicYears} Years)', style: const TextStyle(fontSize: 13, color: Colors.grey)),
              if (eval.hasFailedSubjects) ...[
                const SizedBox(height: 10),
                const Text('Unresolved Failed Subjects:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ...eval.failedSubjects.map((f) => Text('• $f', style: const TextStyle(color: Colors.red, fontSize: 12))),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            if (eval.isEligibleForProgression)
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await progService.promoteToNextSemester(s);
                  if (mounted) {
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Successfully promoted to the next semester!')),
                    );
                  }
                },
                child: const Text('Promote to Next Semester'),
              ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Evaluation error: $e')));
    }
  }

  Widget _buildIndustrialTrainingCard(Student s) {
    return FutureBuilder<TrainingPlacement?>(
      future: TrainingService().getPlacementForStudent(s.id),
      builder: (context, snapshot) {
        final placement = snapshot.data;
        final bool hasPlacement = placement != null;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Industrial Training Status', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: (s.isTrainingCompleted || placement?.status == 'Completed')
                            ? Colors.green.shade100
                            : (hasPlacement ? Colors.blue.shade100 : (s.isTrainingEligible ? Colors.amber.shade100 : Colors.grey.shade200)),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        (s.isTrainingCompleted || placement?.status == 'Completed')
                            ? 'Completed'
                            : (hasPlacement ? placement.status : (s.isTrainingEligible ? 'Eligible' : 'Prerequisites Pending')),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: (s.isTrainingCompleted || placement?.status == 'Completed')
                              ? Colors.green.shade900
                              : (hasPlacement ? Colors.blue.shade900 : (s.isTrainingEligible ? Colors.amber.shade900 : Colors.grey.shade700)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (hasPlacement) ...[
                  Row(
                    children: [
                      const Icon(Icons.business, size: 18, color: SlateTheme.primaryDeepIndigo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          placement.organisationName,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  if (placement.supervisorName.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Supervisor: ${placement.supervisorName} (${placement.supervisorPhone})',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  ],
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: placement.progressPercentage,
                      minHeight: 8,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        placement.isCompleted ? Colors.green : SlateTheme.primaryDeepIndigo,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    placement.isCompleted
                        ? '6 of 6 months completed'
                        : '${placement.completedMonths.toStringAsFixed(1)} of ${placement.durationMonths} months',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                  ),
                ] else ...[
                  Text(
                    s.isTrainingEligible
                        ? 'Student has completed academic semesters and is eligible for a 6-month placement.'
                        : 'Requires completion of academic coursework before undertaking industrial training.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SlateTheme.primaryDeepIndigo,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.open_in_new, size: 16, color: Colors.white),
                    label: const Text('Open Industrial Training Hub', style: TextStyle(color: Colors.white, fontSize: 12)),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TrainingHubScreen(initialDepartment: s.displayDepartment),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
