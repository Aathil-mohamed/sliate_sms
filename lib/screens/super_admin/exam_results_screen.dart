import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as ex;
import 'package:share_plus/share_plus.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/student_model.dart';
import '../../models/subject_model.dart';
import '../../models/exam_result_model.dart';
import '../../services/academic_progression_service.dart';

class ExamResultsScreen extends StatefulWidget {
  const ExamResultsScreen({super.key});

  @override
  State<ExamResultsScreen> createState() => _ExamResultsScreenState();
}

class _ExamResultsScreenState extends State<ExamResultsScreen> {
  String _selectedDept = AppDepartment.hndIT.displayName;
  String _selectedBatch = DateTime.now().year.toString();
  String _selectedSem = 'Semester 1';

  final List<String> _batches = List.generate(7, (index) => (DateTime.now().year - 4 + index).toString());

  List<ExamResultFile> _uploadedFiles = [];
  List<StudentSemesterResult> _results = [];
  List<SubjectModel> _subjects = [];
  List<Student> _students = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Default to the current year or fallback
    if (!_batches.contains(_selectedBatch)) {
      _selectedBatch = '2024';
    }
    _loadAll();
  }

  String _computeYear(String semester) {
    if (semester == 'Semester 1' || semester == 'Semester 2') return 'First Year';
    if (semester == 'Semester 3' || semester == 'Semester 4') return 'Second Year';
    if (semester == 'Semester 5' || semester == 'Semester 6') return 'Third Year';
    return 'Fourth Year';
  }

  List<String> get _availableSemesters {
    if (_selectedDept == 'HND A') {
      return List.generate(8, (i) => 'Semester ${i + 1}');
    }
    return ['Semester 1', 'Semester 2', 'Semester 3', 'Semester 4'];
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    // Capture fs before await to avoid using BuildContext across async gaps
    final fs = Provider.of<FirestoreService>(context, listen: false);
    try {
      final computedYear = _computeYear(_selectedSem);
      
      // Load files, results, and subjects for the current selection
      final files = await fs.getExamResultFiles(_selectedDept, _selectedBatch, _selectedSem);
      final semesterResults = await fs.getSemesterResults(_selectedDept, _selectedBatch, _selectedSem);
      final subjs = await fs.getSubjects(_selectedDept, computedYear, _selectedSem);
      final studs = await fs.getAllStudents();

      setState(() {
        _uploadedFiles = files;
        _results = semesterResults;
        _subjects = subjs;
        _students = studs.where((s) => s.displayDepartment == _selectedDept).toList();
      });
    } catch (_) {} finally {
      setState(() => _isLoading = false);
    }
  }

  // ── File Picker & Upload ──────────────────────────────────────────────────
  Future<void> _pickAndUploadFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls', 'csv', 'pdf'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;

    final base64Data = base64Encode(bytes);
    final ext = file.extension?.toLowerCase() ?? '';

    if (!mounted) return;
    setState(() => _isLoading = true);
    final fs = Provider.of<FirestoreService>(context, listen: false);

    try {

      final computedYear = (_selectedSem == 'Semester 1' || _selectedSem == 'Semester 2')
          ? 'First Year'
          : 'Second Year';

      final examFile = ExamResultFile(
        id: '',
        fileName: file.name,
        fileData: base64Data,
        fileType: ext,
        department: _selectedDept,
        academicYear: computedYear,
        semester: _selectedSem,
        batch: _selectedBatch,
        uploadedAt: DateTime.now(),
      );

      await fs.saveExamResultFile(examFile);

      // If it's a CSV or Excel, we can attempt to parse it and generate grades
      if (ext == 'csv') {
        final csvString = utf8.decode(bytes);
        await _parseCsvAndSave(csvString);
      } else if (ext == 'xlsx' || ext == 'xls') {
        await _parseExcelAndSave(bytes);
      }

      await _loadAll();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File "${file.name}" uploaded successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to process file: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── CSV Parser ────────────────────────────────────────────────────────────
  Future<void> _parseCsvAndSave(String csvString) async {
    final fs = Provider.of<FirestoreService>(context, listen: false);
    final lines = csvString.split('\n');

    final Map<String, List<SubjectGrade>> studentGrades = {};
    final Map<String, double?> studentGPAs = {};
    final Map<String, String> studentNames = {};

    final List<List<String>> rows = [];
    for (var line in lines) {
      if (line.trim().isEmpty) continue;
      final parts = line.split(',').map((e) => e.trim()).toList();
      rows.add(parts);
    }

    // 1. Detect Matrix Format in CSV
    int headerRowIndex = -1;
    int indexNumCol = -1;
    int nameCol = -1;
    int gpaCol = -1;
    final Map<int, Map<String, String>> subjectCols = {};

    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      for (int j = 0; j < row.length; j++) {
        final val = row[j].toUpperCase();
        if (val.contains('INDEX NUMBER') || val.contains('INDEX NO') || val.contains('REGISTRATION NUMBER') || val == 'REG. NO' || val == 'REG.NO') {
          headerRowIndex = i;
          indexNumCol = j;
          break;
        }
      }
      if (headerRowIndex != -1) break;
    }

    if (headerRowIndex != -1 && indexNumCol != -1) {
      final headerRow = rows[headerRowIndex];
      for (int j = 0; j < headerRow.length; j++) {
        if (j == indexNumCol) continue;
        final val = headerRow[j];
        final upperVal = val.toUpperCase();
        if (upperVal.contains('NAME')) {
          nameCol = j;
        } else if (upperVal == 'GPA') {
          gpaCol = j;
        } else if (val.isNotEmpty && j > indexNumCol && (gpaCol == -1 || j < gpaCol)) {
          String code = '';
          String name = val;
          if (val.contains('-')) {
            final parts = val.split('-');
            code = parts[0].trim();
            name = parts.sublist(1).join('-').trim();
          } else if (val.contains(' ')) {
            final firstSpace = val.indexOf(' ');
            code = val.substring(0, firstSpace).trim();
            name = val.substring(firstSpace + 1).trim();
          } else {
            code = val;
          }
          subjectCols[j] = {
            'code': code,
            'name': name,
          };
        }
      }

      for (int i = headerRowIndex + 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.length <= indexNumCol) continue;

        final reg = row[indexNumCol].toUpperCase();
        if (reg.isEmpty || reg.contains('INDEX') || reg.contains('REG') || reg.contains('STUDENT') || reg == 'NO.') continue;

        if (nameCol != -1 && nameCol < row.length && row[nameCol].isNotEmpty) {
          studentNames[reg] = row[nameCol];
        }

        double? gpa;
        if (gpaCol != -1 && gpaCol < row.length) {
          gpa = double.tryParse(row[gpaCol]);
        }

        final List<SubjectGrade> gradesList = [];
        for (final colIdx in subjectCols.keys) {
          if (colIdx >= row.length) continue;
          final cellVal = row[colIdx];
          if (cellVal.isEmpty) continue;

          final subjectInfo = subjectCols[colIdx]!;
          final code = subjectInfo['code']!;
          final name = subjectInfo['name']!;

          final upperCell = cellVal.toUpperCase();
          final isFail = upperCell == 'F' || 
                         upperCell == 'E' || 
                         upperCell == 'AB' || 
                         upperCell == 'DFR' ||
                         upperCell == 'INC' ||
                         upperCell.contains('I(') || 
                         upperCell == 'I';
          final status = isFail ? 'Fail' : 'Pass';

          gradesList.add(SubjectGrade(
            subjectCode: code,
            subjectName: name,
            marks: 0.0,
            grade: cellVal,
            status: status,
          ));
        }

        if (gradesList.isNotEmpty) {
          studentGrades[reg] = gradesList;
          if (gpa != null) {
            studentGPAs[reg] = gpa;
          }
        }
      }
    } else {
      // Fallback: Row-by-row CSV
      for (var row in rows) {
        if (row.length < 5) continue;

        final reg = row[0].toUpperCase();
        final code = row[1];
        final name = row[2];
        final marks = double.tryParse(row[3]) ?? 0.0;
        final grade = row[4];
        final status = row.length > 5 ? row[5] : (marks >= 40 ? 'Pass' : 'Fail');

        if (reg.contains('REG') || reg.contains('STUDENT')) continue;

        final gradeObj = SubjectGrade(
          subjectCode: code,
          subjectName: name,
          marks: marks,
          grade: grade,
          status: status,
        );

        studentGrades.putIfAbsent(reg, () => []).add(gradeObj);
      }
    }

    final computedYear = _computeYear(_selectedSem);

    for (final reg in studentGrades.keys) {
      final student = _students.firstWhere(
        (s) => s.regNumber.toUpperCase() == reg,
        orElse: () => Student(
          id: '',
          name: studentNames[reg] ?? reg,
          regNumber: reg,
          course: _selectedDept,
          faceImageBase64: '',
          faceFeatures: [],
          registeredAt: DateTime.now(),
        ),
      );

      final semesterResult = StudentSemesterResult(
        id: '',
        regNumber: reg,
        studentName: student.name,
        department: _selectedDept,
        academicYear: computedYear,
        semester: _selectedSem,
        batch: _selectedBatch,
        subjectGrades: studentGrades[reg]!,
        gpa: studentGPAs[reg],
        uploadedAt: DateTime.now(),
      );

      await fs.saveStudentSemesterResult(semesterResult);

      final progService = AcademicProgressionService();
      for (final g in studentGrades[reg]!) {
        await progService.recordSubjectResult(
          studentId: student.id,
          regNumber: reg,
          subjectCode: g.subjectCode,
          subjectName: g.subjectName,
          semesterNumber: _parseSemesterNumber(_selectedSem),
          marks: g.marks,
          grade: g.grade,
          resultStatus: g.status,
          batch: _selectedBatch,
        );
      }
      if (student.id.isNotEmpty) {
        await progService.evaluateAndSyncStudentProgress(student);
      }
    }
  }

  // ── Excel Parser ──────────────────────────────────────────────────────────
  Future<void> _parseExcelAndSave(List<int> bytes) async {
    final fs = Provider.of<FirestoreService>(context, listen: false);
    final excel = ex.Excel.decodeBytes(bytes);

    final Map<String, List<SubjectGrade>> studentGrades = {};
    final Map<String, double?> studentGPAs = {};
    final Map<String, String> studentNames = {};

    for (final table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet == null) continue;

      // 1. Detect if this sheet is in Matrix Format
      int headerRowIndex = -1;
      int indexNumCol = -1;
      int nameCol = -1;
      int gpaCol = -1;
      final Map<int, Map<String, String>> subjectCols = {};

      for (int i = 0; i < sheet.rows.length; i++) {
        final row = sheet.rows[i];
        for (int j = 0; j < row.length; j++) {
          final val = row[j]?.value?.toString().trim().toUpperCase() ?? '';
          if (val.contains('INDEX NUMBER') || val.contains('INDEX NO') || val.contains('REGISTRATION NUMBER') || val == 'REG. NO' || val == 'REG.NO') {
            headerRowIndex = i;
            indexNumCol = j;
            break;
          }
        }
        if (headerRowIndex != -1) break;
      }

      if (headerRowIndex != -1 && indexNumCol != -1) {
        final headerRow = sheet.rows[headerRowIndex];
        
        for (int j = 0; j < headerRow.length; j++) {
          if (j == indexNumCol) continue;
          final val = headerRow[j]?.value?.toString().trim() ?? '';
          final upperVal = val.toUpperCase();
          if (upperVal.contains('NAME')) {
            nameCol = j;
          } else if (upperVal == 'GPA') {
            gpaCol = j;
          } else if (val.isNotEmpty && j > indexNumCol && (gpaCol == -1 || j < gpaCol)) {
            String code = '';
            String name = val;
            if (val.contains('-')) {
              final parts = val.split('-');
              code = parts[0].trim();
              name = parts.sublist(1).join('-').trim();
            } else if (val.contains(' ')) {
              final firstSpace = val.indexOf(' ');
              code = val.substring(0, firstSpace).trim();
              name = val.substring(firstSpace + 1).trim();
            } else {
              code = val;
            }
            subjectCols[j] = {
              'code': code,
              'name': name,
            };
          }
        }

        for (int i = headerRowIndex + 1; i < sheet.rows.length; i++) {
          final row = sheet.rows[i];
          if (row.length <= indexNumCol) continue;

          final reg = row[indexNumCol]?.value?.toString().trim().toUpperCase() ?? '';
          if (reg.isEmpty || reg.contains('INDEX') || reg.contains('REG') || reg.contains('STUDENT') || reg == 'NO.') continue;

          if (nameCol != -1 && nameCol < row.length) {
            final val = row[nameCol]?.value?.toString().trim() ?? '';
            if (val.isNotEmpty) {
              studentNames[reg] = val;
            }
          }

          double? gpa;
          if (gpaCol != -1 && gpaCol < row.length) {
            gpa = double.tryParse(row[gpaCol]?.value?.toString().trim() ?? '');
          }

          final List<SubjectGrade> gradesList = [];
          for (final colIdx in subjectCols.keys) {
            if (colIdx >= row.length) continue;
            final cellVal = row[colIdx]?.value?.toString().trim() ?? '';
            if (cellVal.isEmpty) continue;

            final subjectInfo = subjectCols[colIdx]!;
            final code = subjectInfo['code']!;
            final name = subjectInfo['name']!;
            
            final upperCell = cellVal.toUpperCase();
            final isFail = upperCell == 'F' || 
                           upperCell == 'E' || 
                           upperCell == 'AB' || 
                           upperCell == 'DFR' ||
                           upperCell == 'INC' ||
                           upperCell.contains('I(') || 
                           upperCell == 'I';
            final status = isFail ? 'Fail' : 'Pass';

            gradesList.add(SubjectGrade(
              subjectCode: code,
              subjectName: name,
              marks: 0.0,
              grade: cellVal,
              status: status,
            ));
          }

          if (gradesList.isNotEmpty) {
            studentGrades[reg] = gradesList;
            if (gpa != null) {
              studentGPAs[reg] = gpa;
            }
          }
        }
      } else {
        // Fallback: Row-by-row
        for (var row in sheet.rows) {
          if (row.length < 5) continue;

          final reg = row[0]?.value?.toString().trim().toUpperCase() ?? '';
          final code = row[1]?.value?.toString().trim() ?? '';
          final name = row[2]?.value?.toString().trim() ?? '';
          final marks = double.tryParse(row[3]?.value?.toString().trim() ?? '0') ?? 0.0;
          final grade = row[4]?.value?.toString().trim() ?? '';
          final status = row.length > 5 ? row[5]?.value?.toString().trim() ?? '' : (marks >= 40 ? 'Pass' : 'Fail');

          if (reg.isEmpty || reg.contains('REG') || reg.contains('STUDENT')) continue;

          final gradeObj = SubjectGrade(
            subjectCode: code,
            subjectName: name,
            marks: marks,
            grade: grade,
            status: status,
          );

          studentGrades.putIfAbsent(reg, () => []).add(gradeObj);
        }
      }
    }

    final computedYear = _computeYear(_selectedSem);

    for (final reg in studentGrades.keys) {
      final student = _students.firstWhere(
        (s) => s.regNumber.toUpperCase() == reg,
        orElse: () => Student(
          id: '',
          name: studentNames[reg] ?? reg,
          regNumber: reg,
          course: _selectedDept,
          faceImageBase64: '',
          faceFeatures: [],
          registeredAt: DateTime.now(),
        ),
      );

      final semesterResult = StudentSemesterResult(
        id: '',
        regNumber: reg,
        studentName: student.name,
        department: _selectedDept,
        academicYear: computedYear,
        semester: _selectedSem,
        batch: _selectedBatch,
        subjectGrades: studentGrades[reg]!,
        gpa: studentGPAs[reg],
        uploadedAt: DateTime.now(),
      );

      await fs.saveStudentSemesterResult(semesterResult);

      final progService = AcademicProgressionService();
      for (final g in studentGrades[reg]!) {
        await progService.recordSubjectResult(
          studentId: student.id,
          regNumber: reg,
          subjectCode: g.subjectCode,
          subjectName: g.subjectName,
          semesterNumber: _parseSemesterNumber(_selectedSem),
          marks: g.marks,
          grade: g.grade,
          resultStatus: g.status,
          batch: _selectedBatch,
        );
      }
      if (student.id.isNotEmpty) {
        await progService.evaluateAndSyncStudentProgress(student);
      }
    }
  }

  int _parseSemesterNumber(String sem) {
    final match = RegExp(r'(\d+)').firstMatch(sem);
    return match != null ? int.parse(match.group(1)!) : 1;
  }

  // ── Manage Subjects Dialog ────────────────────────────────────────────────
  void _showSubjectsDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final codeController = TextEditingController();
        final nameController = TextEditingController();

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Manage Semester Subjects'),
              content: SizedBox(
                width: MediaQuery.of(context).size.width.clamp(280.0, 400.0),
                height: 350,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: codeController,
                            decoration: const InputDecoration(labelText: 'Code'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: nameController,
                            decoration: const InputDecoration(labelText: 'Name'),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, color: SlateTheme.success),
                          onPressed: () async {
                            final code = codeController.text.trim();
                            final name = nameController.text.trim();
                            if (code.isEmpty || name.isEmpty) return;

                            final computedYear = (_selectedSem == 'Semester 1' || _selectedSem == 'Semester 2')
                                ? 'First Year'
                                : 'Second Year';

                            final subject = SubjectModel(
                              id: '',
                              code: code,
                              name: name,
                              department: _selectedDept,
                              academicYear: computedYear,
                              semester: _selectedSem,
                            );

                            final fs = Provider.of<FirestoreService>(context, listen: false);
                            await fs.saveSubject(subject);
                            codeController.clear();
                            nameController.clear();
                            final updated = await fs.getSubjects(_selectedDept, computedYear, _selectedSem);
                            setDialogState(() {
                              _subjects = updated;
                            });
                            _loadAll();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _subjects.isEmpty
                          ? const Center(child: Text('No subjects added for this semester yet.'))
                          : ListView.builder(
                              itemCount: _subjects.length,
                              itemBuilder: (context, idx) {
                                final sub = _subjects[idx];
                                return ListTile(
                                  title: Text(sub.name),
                                  subtitle: Text(sub.code),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete, color: SlateTheme.error),
                                    onPressed: () async {
                                      final fs = Provider.of<FirestoreService>(context, listen: false);
                                      await fs.deleteSubject(sub.id);
                                      final computedYear = (_selectedSem == 'Semester 1' || _selectedSem == 'Semester 2')
                                          ? 'First Year'
                                          : 'Second Year';
                                      final updated = await fs.getSubjects(_selectedDept, computedYear, _selectedSem);
                                      setDialogState(() {
                                        _subjects = updated;
                                      });
                                      _loadAll();
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Add/Edit Manual Student Result Dialog ──────────────────────────────────
  void _showManualResultDialog([StudentSemesterResult? existing]) {
    Student? selectedStudent = existing != null
        ? _students.firstWhere((s) => s.regNumber == existing.regNumber, orElse: () => _students.first)
        : (_students.isNotEmpty ? _students.first : null);

    // Prepare controllers for each subject
    final Map<String, TextEditingController> markControllers = {};
    final Map<String, TextEditingController> gradeControllers = {};

    for (var sub in _subjects) {
      double existingMark = 0.0;
      String existingGrade = '';

      if (existing != null) {
        final match = existing.subjectGrades.firstWhere(
          (g) => g.subjectCode == sub.code,
          orElse: () => SubjectGrade(subjectCode: '', subjectName: '', marks: 0.0, grade: '', status: 'Fail'),
        );
        existingMark = match.marks;
        existingGrade = match.grade;
      }

      markControllers[sub.code] = TextEditingController(text: existingMark > 0 ? existingMark.toString() : '');
      gradeControllers[sub.code] = TextEditingController(text: existingGrade);
    }

    final gpaController = TextEditingController(text: existing?.gpa?.toString() ?? '');

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'Add Student Result' : 'Edit Student Result'),
              content: SizedBox(
                width: MediaQuery.of(context).size.width.clamp(280.0, 450.0),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      if (existing == null)
                        DropdownButtonFormField<Student>(
                          initialValue: selectedStudent,
                          decoration: const InputDecoration(labelText: 'Select Student'),
                          items: _students
                              .map((s) => DropdownMenuItem(value: s, child: Text('${s.name} (${s.regNumber})')))
                              .toList(),
                          onChanged: (v) => setDialogState(() => selectedStudent = v),
                        )
                      else
                        ListTile(
                          title: Text(existing.studentName),
                          subtitle: Text(existing.regNumber),
                        ),
                      const SizedBox(height: 16),
                      if (_subjects.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Text(
                            'Please configure subjects for this semester first using "Manage Semester Subjects" button.',
                            style: TextStyle(color: SlateTheme.error),
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ..._subjects.map((sub) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(flex: 2, child: Text(sub.name, style: const TextStyle(fontSize: 12))),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: markControllers[sub.code],
                                    decoration: const InputDecoration(labelText: 'Marks'),
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: gradeControllers[sub.code],
                                    decoration: const InputDecoration(labelText: 'Grade'),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      const SizedBox(height: 12),
                      TextField(
                        controller: gpaController,
                        decoration: const InputDecoration(labelText: 'GPA (optional)'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                if (_subjects.isNotEmpty)
                  ElevatedButton(
                    onPressed: () async {
                      if (selectedStudent == null) return;

                      List<SubjectGrade> grades = [];
                      for (var sub in _subjects) {
                        final markVal = double.tryParse(markControllers[sub.code]?.text ?? '0') ?? 0.0;
                        final gradeVal = gradeControllers[sub.code]?.text.trim().toUpperCase() ?? '';
                        grades.add(SubjectGrade(
                          subjectCode: sub.code,
                          subjectName: sub.name,
                          marks: markVal,
                          grade: gradeVal,
                          status: markVal >= 40 ? 'Pass' : 'Fail',
                        ));
                      }

                      final computedYear = _computeYear(_selectedSem);

                      final result = StudentSemesterResult(
                        id: existing?.id ?? '',
                        regNumber: selectedStudent!.regNumber,
                        studentName: selectedStudent!.name,
                        department: _selectedDept,
                        academicYear: computedYear,
                        semester: _selectedSem,
                        batch: _selectedBatch,
                        subjectGrades: grades,
                        gpa: double.tryParse(gpaController.text),
                        uploadedAt: DateTime.now(),
                      );

                      // Capture fs before await to avoid context-across-async-gap
                      final fs = Provider.of<FirestoreService>(context, listen: false);
                      await fs.saveStudentSemesterResult(result);

                      final progService = AcademicProgressionService();
                      for (final g in grades) {
                        await progService.recordSubjectResult(
                          studentId: selectedStudent!.id,
                          regNumber: selectedStudent!.regNumber,
                          subjectCode: g.subjectCode,
                          subjectName: g.subjectName,
                          semesterNumber: _parseSemesterNumber(_selectedSem),
                          marks: g.marks,
                          grade: g.grade,
                          resultStatus: g.status,
                          batch: _selectedBatch,
                        );
                      }
                      await progService.evaluateAndSyncStudentProgress(selectedStudent!);

                      if (ctx.mounted) Navigator.pop(ctx);
                      _loadAll();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: SlateTheme.primaryDeepIndigo),
                    child: const Text('Save Result', style: TextStyle(color: Colors.white)),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Share Base64 Document File ────────────────────────────────────────────
  void _downloadFile(ExamResultFile file) {
    try {
      final bytes = base64Decode(file.fileData);
      Share.shareXFiles(
        [XFile.fromData(bytes, name: file.fileName, mimeType: 'application/octet-stream')],
        subject: file.fileName,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error downloading file: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Manage Exam Results'),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book),
            tooltip: 'Subjects',
            onPressed: _showSubjectsDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Panel
          Container(
            color: SlateTheme.primaryDeepIndigo,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    dropdownColor: SlateTheme.primaryDeepIndigo,
                    value: _selectedDept,
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    items: AppDepartment.allNames.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _selectedDept = v;
                          if (!_availableSemesters.contains(_selectedSem)) {
                            _selectedSem = _availableSemesters.first;
                          }
                        });
                        _loadAll();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<String>(
                    dropdownColor: SlateTheme.primaryDeepIndigo,
                    value: _selectedBatch,
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    items: _batches.map((e) => DropdownMenuItem(value: e, child: Text('Batch $e'))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _selectedBatch = v);
                        _loadAll();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<String>(
                    dropdownColor: SlateTheme.primaryDeepIndigo,
                    value: _selectedSem,
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    items: _availableSemesters
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _selectedSem = v);
                        _loadAll();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Document Upload Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Upload Results Document', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary)),
                      ElevatedButton.icon(
                        onPressed: _pickAndUploadFile,
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: const Text('Pick File'),
                        style: ElevatedButton.styleFrom(backgroundColor: SlateTheme.accentDarkGold, foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_uploadedFiles.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: Text('No result sheets uploaded for this semester yet.', style: TextStyle(color: SlateTheme.textSecondary))),
                      ),
                    )
                  else
                    ..._uploadedFiles.map((file) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            file.fileType == 'pdf' ? Icons.picture_as_pdf : Icons.table_chart,
                            color: file.fileType == 'pdf' ? Colors.red : Colors.green,
                          ),
                          title: Text(file.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('Type: ${file.fileType.toUpperCase()}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(Icons.download, color: SlateTheme.primaryDeepIndigo), onPressed: () => _downloadFile(file)),
                              IconButton(
                                icon: const Icon(Icons.delete, color: SlateTheme.error),
                                onPressed: () async {
                                  final fs = Provider.of<FirestoreService>(context, listen: false);
                                  await fs.deleteExamResultFile(file.id);
                                  _loadAll();
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 24),

                  // Student Grades Table Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Student Semester Grades', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary)),
                      TextButton.icon(
                        onPressed: () => _showManualResultDialog(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Manually'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_results.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('No student records found.', style: TextStyle(color: SlateTheme.textSecondary))),
                      ),
                    )
                  else
                    ..._results.map((res) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ExpansionTile(
                          title: Text(res.studentName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(res.regNumber),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: SlateTheme.primaryDeepIndigo),
                                onPressed: () => _showManualResultDialog(res),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: SlateTheme.error),
                                onPressed: () async {
                                  final fs = Provider.of<FirestoreService>(context, listen: false);
                                  await fs.deleteStudentSemesterResult(res.id);
                                  _loadAll();
                                },
                              ),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Column(
                                children: res.subjectGrades.map((g) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('${g.subjectCode} - ${g.subjectName}'),
                                        Text('${g.marks} (${g.grade})', style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
