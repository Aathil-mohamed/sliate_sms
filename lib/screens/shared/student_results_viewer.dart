import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../models/student_model.dart';
import '../../models/exam_result_model.dart';

class StudentResultsViewer extends StatefulWidget {
  final Student student;

  const StudentResultsViewer({super.key, required this.student});

  @override
  State<StudentResultsViewer> createState() => _StudentResultsViewerState();
}

class _StudentResultsViewerState extends State<StudentResultsViewer> {
  int _selectedSemesterIndex = 0; // 0: Sem 1, 1: Sem 2, 2: Sem 3, 3: Sem 4

  List<StudentSemesterResult> _allResults = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    setState(() => _isLoading = true);
    try {
      final fs = Provider.of<FirestoreService>(context, listen: false);
      final results = await fs.getStudentSemesterResults(widget.student.regNumber);
      setState(() {
        _allResults = results;
      });
    } catch (_) {} finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentSem = widget.student.displaySemester;
    final match = RegExp(r'Semester (\d+)').firstMatch(studentSem);
    final int currentSemNum = match != null
        ? int.parse(match.group(1)!)
        : (widget.student.currentSemesterNumber ?? 4);

    final int maxSem = widget.student.displayProgrammeCode == 'HNDA' ? 8 : 4;
    final int effectiveSem = (widget.student.isProgrammeCompleted ||
            widget.student.isTrainingCompleted ||
            widget.student.isTrainingEligible ||
            (widget.student.trainingPlacementId != null &&
                widget.student.trainingPlacementId!.isNotEmpty))
        ? maxSem
        : currentSemNum.clamp(1, maxSem);

    final List<String> visibleSemesters = List.generate(
      effectiveSem,
      (i) => 'Semester ${i + 1}',
    );

    if (_selectedSemesterIndex >= visibleSemesters.length) {
      _selectedSemesterIndex = visibleSemesters.length - 1;
    }
    if (_selectedSemesterIndex < 0) {
      _selectedSemesterIndex = 0;
    }

    // Filter results matching the currently selected semester
    final currentSemName = visibleSemesters[_selectedSemesterIndex];
    final matchingResults = _allResults.where((r) => r.semester == currentSemName).toList();

    // Merge grades from all matching results (e.g. if uploaded across multiple files/subjects)
    final Map<String, SubjectGrade> uniqueGrades = {};
    String studentName = widget.student.name;
    String department = widget.student.displayDepartment;
    String academicYear = '';
    double? gpa;

    for (final res in matchingResults) {
      if (res.studentName.isNotEmpty && res.studentName != res.regNumber) {
        studentName = res.studentName;
      }
      if (res.department.isNotEmpty) {
        department = res.department;
      }
      if (res.academicYear.isNotEmpty) {
        academicYear = res.academicYear;
      }
      if (res.gpa != null) {
        gpa = res.gpa;
      }
      for (final grade in res.subjectGrades) {
        uniqueGrades[grade.subjectCode] = grade;
      }
    }

    final currentResult = StudentSemesterResult(
      id: '',
      regNumber: widget.student.regNumber,
      studentName: studentName,
      department: department,
      academicYear: academicYear,
      semester: currentSemName,
      batch: widget.student.displayBatch,
      subjectGrades: uniqueGrades.values.toList(),
      gpa: gpa,
      uploadedAt: DateTime.now(),
    );
    final hasMarks = currentResult.subjectGrades.any((g) => g.marks > 0.0);

    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Examination Results'),
        actions: [
          if (!_isLoading && currentResult.subjectGrades.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.print),
              tooltip: 'Print Result Sheet',
              onPressed: () => _printResults(currentResult),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Semester selector bar
                Container(
                  color: SlateTheme.primaryDeepIndigo,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(visibleSemesters.length, (idx) {
                        final isSelected = _selectedSemesterIndex == idx;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: ChoiceChip(
                            label: Text(
                              visibleSemesters[idx],
                              style: TextStyle(
                                color: isSelected ? SlateTheme.primaryDeepIndigo : Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: SlateTheme.accentGold,
                            backgroundColor: Colors.white.withValues(alpha: 0.15),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedSemesterIndex = idx;
                                });
                              }
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: currentResult.subjectGrades.isEmpty
                        ? Container(
                            height: 300,
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.description_outlined, size: 64, color: SlateTheme.textSecondary),
                                const SizedBox(height: 16),
                                Text(
                                  "No examination results have been uploaded\nfor this semester.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: SlateTheme.textSecondary.withValues(alpha: 0.8), fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Result sheet card header
                              Card(
                                elevation: 4,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      const Text(
                                        'ADVANCED TECHNOLOGICAL INSTITUTE',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'SAMANTHURAI',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary),
                                      ),
                                      const SizedBox(height: 12),
                                      const Divider(height: 1, thickness: 1.2),
                                      const SizedBox(height: 12),
                                      _buildInfoRow('Student Name', currentResult.studentName),
                                      _buildInfoRow('Registration No', currentResult.regNumber),
                                      _buildInfoRow('Department', currentResult.department),
                                      _buildInfoRow('Academic Year', currentResult.academicYear),
                                      _buildInfoRow('Semester', currentResult.semester),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Grades Table
                              Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      decoration: const BoxDecoration(
                                        color: SlateTheme.primaryDeepIndigo,
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(16),
                                          topRight: Radius.circular(16),
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                      child: Row(
                                        children: [
                                          const Expanded(flex: 2, child: Text('Subject', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
                                          if (hasMarks)
                                            const Expanded(child: Text('Marks', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center)),
                                          const Expanded(child: Text('Grade', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center)),
                                          const Expanded(child: Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center)),
                                        ],
                                      ),
                                    ),
                                    ...currentResult.subjectGrades.map((g) {
                                      final isPass = g.status.toLowerCase() == 'pass';
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        decoration: const BoxDecoration(
                                          border: Border(bottom: BorderSide(color: Colors.black12, width: 0.5)),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 2,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(g.subjectCode, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: SlateTheme.textPrimary)),
                                                  Text(g.subjectName, style: const TextStyle(fontSize: 12, color: SlateTheme.textSecondary)),
                                                ],
                                              ),
                                            ),
                                            if (hasMarks)
                                              Expanded(child: Text('${g.marks}', style: const TextStyle(fontSize: 13), textAlign: TextAlign.center)),
                                            Expanded(child: Text(g.grade, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center)),
                                            Expanded(
                                              child: Center(
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: isPass ? Colors.green.withValues(alpha: 0.12) : Colors.red.withValues(alpha: 0.12),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    g.status,
                                                    style: TextStyle(
                                                      color: isPass ? Colors.green : Colors.red,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                    if (currentResult.gpa != null)
                                      Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            const Text('GPA: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                            Text(
                                              currentResult.gpa!.toStringAsFixed(2),
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: SlateTheme.primaryDeepIndigo),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: SlateTheme.textSecondary, fontSize: 12)),
          ),
          const Text(': ', style: TextStyle(fontWeight: FontWeight.bold, color: SlateTheme.textSecondary, fontSize: 12)),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, color: SlateTheme.textPrimary, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Future<void> _printResults(StudentSemesterResult result) async {
    final doc = pw.Document();
    final hasMarks = result.subjectGrades.any((g) => g.marks > 0.0);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 36),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Top Accent Line
              pw.Container(height: 4, color: PdfColor.fromHex('#2D2680')),
              pw.SizedBox(height: 16),

              // Header Section
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'SRI LANKA INSTITUTE OF ADVANCED TECHNOLOGICAL EDUCATION',
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#2D2680')),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'ADVANCED TECHNOLOGICAL INSTITUTE - SAMANTHURAI',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'OFFICIAL SEMESTER RESULTS SHEET',
                      style: pw.TextStyle(fontSize: 11, decoration: pw.TextDecoration.underline, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Two-Column Student details section
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left Column
                  pw.Expanded(
                    flex: 11,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildPdfInfoRow('Student Name', result.studentName),
                        pw.SizedBox(height: 5),
                        _buildPdfInfoRow('Registration No', result.regNumber),
                        pw.SizedBox(height: 5),
                        _buildPdfInfoRow('Department', result.department),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 20),
                  // Right Column
                  pw.Expanded(
                    flex: 9,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildPdfInfoRow('Academic Year', result.academicYear),
                        pw.SizedBox(height: 5),
                        _buildPdfInfoRow('Semester', result.semester),
                        pw.SizedBox(height: 5),
                        _buildPdfInfoRow('Batch', result.batch),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),

              // Results Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.8),
                columnWidths: hasMarks
                    ? {
                        0: const pw.FlexColumnWidth(2),    // Subject Code
                        1: const pw.FlexColumnWidth(4.3),  // Subject Name
                        2: const pw.FlexColumnWidth(1.2),  // Marks
                        3: const pw.FlexColumnWidth(1.2),  // Grade
                        4: const pw.FlexColumnWidth(1.3),  // Status
                      }
                    : {
                        0: const pw.FlexColumnWidth(2),    // Subject Code
                        1: const pw.FlexColumnWidth(5.5),  // Subject Name
                        2: const pw.FlexColumnWidth(1.2),  // Grade
                        3: const pw.FlexColumnWidth(1.3),  // Status
                      },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF2D2680)),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: pw.Text('Subject Code', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 9.5)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: pw.Text('Subject Title', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 9.5)),
                      ),
                      if (hasMarks)
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: pw.Text('Marks', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 9.5), textAlign: pw.TextAlign.center),
                        ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: pw.Text('Grade', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 9.5), textAlign: pw.TextAlign.center),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: pw.Text('Status', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 9.5), textAlign: pw.TextAlign.center),
                      ),
                    ],
                  ),
                  ...result.subjectGrades.map((g) {
                    final isPass = g.status.toLowerCase() == 'pass';
                    return pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: pw.Text(g.subjectCode, style: const pw.TextStyle(fontSize: 8.5)),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: pw.Text(g.subjectName, style: const pw.TextStyle(fontSize: 8.5)),
                        ),
                        if (hasMarks)
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: pw.Text('${g.marks}', style: const pw.TextStyle(fontSize: 8.5), textAlign: pw.TextAlign.center),
                          ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: pw.Text(g.grade, style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: pw.Text(
                            g.status,
                            style: pw.TextStyle(
                              fontSize: 8.5,
                              fontWeight: pw.FontWeight.bold,
                              color: isPass ? PdfColors.green800 : PdfColors.red800,
                            ),
                            textAlign: pw.TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),

              // GPA Section (Aligned Right)
              if (result.gpa != null) ...[
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Text('SEMESTER GPA: ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.grey800)),
                    pw.Text(
                      result.gpa!.toStringAsFixed(2),
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: PdfColor.fromHex('#2D2680')),
                    ),
                    pw.SizedBox(width: 8),
                  ],
                ),
              ],
              pw.SizedBox(height: 25),

              // Grading Legend Key Box
              pw.Container(
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  color: PdfColors.grey50,
                ),
                padding: const pw.EdgeInsets.all(8),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Grading Keys & Incomplete Legends:', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      children: [
                        pw.Expanded(child: pw.Text('• I(SE): Incomplete Semester Exam (Fail)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))),
                        pw.Expanded(child: pw.Text('• I(CA): Incomplete Assignment (Fail)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))),
                        pw.Expanded(child: pw.Text('• DFR: Deferred Exam (Fail)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))),
                      ],
                    ),
                    pw.SizedBox(height: 2),
                    pw.Row(
                      children: [
                        pw.Expanded(child: pw.Text('• INC: Incomplete Grade (Fail)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))),
                        pw.Expanded(child: pw.Text('• AB: Absent for Examination (Fail)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))),
                        pw.Expanded(child: pw.Text('• A/B/C/D: Passing Letter Grades', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))),
                      ],
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // Signatures Section
              pw.SizedBox(height: 30),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('...................................................', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
                      pw.SizedBox(height: 3),
                      pw.Text('Prepared By', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('...................................................', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
                      pw.SizedBox(height: 3),
                      pw.Text('Checked By', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('...................................................', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
                      pw.SizedBox(height: 3),
                      pw.Text('Director / Registrar', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 15),

              // Divider & Print Metadata
              pw.Divider(color: PdfColors.grey300, thickness: 0.5),
              pw.SizedBox(height: 5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Date Printed: ${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year}',
                    style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500),
                  ),
                  pw.Text(
                    'SLIATE Attendance & Student Management System',
                    style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: '${result.regNumber.replaceAll('/', '_')}_results',
      onLayout: (format) async => doc.save(),
    );
  }

  pw.Widget _buildPdfInfoRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 85,
          child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.grey700)),
        ),
        pw.Text(': ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
        pw.Expanded(
          child: pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
        ),
      ],
    );
  }
}
