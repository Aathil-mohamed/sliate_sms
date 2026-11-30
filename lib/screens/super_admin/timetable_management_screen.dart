import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/timetable_model.dart';
import '../../models/subject_model.dart';

class TimetableManagementScreen extends StatefulWidget {
  final bool isReadOnly;
  const TimetableManagementScreen({super.key, this.isReadOnly = false});

  @override
  State<TimetableManagementScreen> createState() => _TimetableManagementScreenState();
}

class _TimetableManagementScreenState extends State<TimetableManagementScreen> {
  String _selectedDept = AppDepartment.hndIT.displayName;
  String _selectedYear = AcademicYear.firstYear.displayName;
  String _selectedSem = 'Semester 1';

  List<TimetableFile> _uploadedFiles = [];
  TimetableData? _timetableData;
  List<SubjectModel> _subjects = [];
  bool _isLoading = false;

  final List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final List<String> _times = [
    '08.30 - 09.30',
    '09.30 - 10.30',
    '10.30 - 11.30',
    '11.30 - 12.30',
    '12.30 - 01.00', // Interval
    '01.00 - 02.00',
    '02.00 - 03.00',
    '03.00 - 04.00',
    '04.00 - 05.00',
  ];

  List<String> get _availableYears {
    if (_selectedDept == 'HND A') {
      return AcademicYear.allNames;
    }
    return ['First Year', 'Second Year'];
  }

  List<String> get _availableSemesters {
    switch (_selectedYear) {
      case 'First Year':
        return ['Semester 1', 'Semester 2'];
      case 'Second Year':
        return ['Semester 3', 'Semester 4'];
      case 'Third Year':
        return ['Semester 5', 'Semester 6'];
      case 'Fourth Year':
        return ['Semester 7', 'Semester 8'];
      default:
        return ['Semester 1', 'Semester 2'];
    }
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    try {
      final fs = Provider.of<FirestoreService>(context, listen: false);
      final files = await fs.getTimetableFiles(_selectedDept, _selectedYear, _selectedSem);
      final data = await fs.getTimetableData(_selectedDept, _selectedYear, _selectedSem);
      final subjs = await fs.getSubjects(_selectedDept, _selectedYear, _selectedSem);

      setState(() {
        _uploadedFiles = files;
        _timetableData = data;
        _subjects = subjs;
      });
    } catch (_) {} finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Upload Template / File ────────────────────────────────────────────────
  Future<void> _pickAndUploadFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls', 'pdf', 'png', 'jpg', 'jpeg'],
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

      final timetableFile = TimetableFile(
        id: '',
        fileName: file.name,
        fileData: base64Data,
        fileType: ext,
        department: _selectedDept,
        academicYear: _selectedYear,
        semester: _selectedSem,
        uploadedAt: DateTime.now(),
      );

      await fs.saveTimetableFile(timetableFile);
      await _loadAll();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Timetable template "${file.name}" uploaded successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save file: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Add/Edit Timetable Grid Slot Dialog ────────────────────────────────────
  void _showSlotDialog(String day, String time, [TimetableSlot? existing]) {
    String? selectedSubjCode = existing?.subjectCode;
    final lecturerController = TextEditingController(text: existing?.lecturer ?? '');
    final classroomController = TextEditingController(text: existing?.classroom ?? '');

    // Autoselect first subject if none selected
    if (selectedSubjCode == null && _subjects.isNotEmpty) {
      selectedSubjCode = _subjects.first.code;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'Add Schedule Slot' : 'Edit Schedule Slot'),
              content: SizedBox(
                width: MediaQuery.of(context).size.width.clamp(280.0, 400.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      title: Text('$day | $time', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 12),
                    if (_subjects.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'Configure subjects for this semester first under the Exam Results or Subjects section.',
                          style: TextStyle(color: SlateTheme.error),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: selectedSubjCode,
                        decoration: const InputDecoration(labelText: 'Subject'),
                        items: _subjects
                            .map((e) => DropdownMenuItem(value: e.code, child: Text('${e.name} (${e.code})')))
                            .toList(),
                        onChanged: (v) => setDialogState(() => selectedSubjCode = v),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: lecturerController,
                      decoration: const InputDecoration(labelText: 'Lecturer Name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: classroomController,
                      decoration: const InputDecoration(labelText: 'Classroom / Lab'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                if (existing != null)
                  TextButton(
                    onPressed: () async {
                      // Remove slot
                      final slots = List<TimetableSlot>.from(_timetableData?.slots ?? []);
                      slots.removeWhere((s) => s.day == day && s.time == time);

                      // Capture fs before await
                      final fs = Provider.of<FirestoreService>(context, listen: false);
                      await fs.saveTimetableData(TimetableData(
                        id: _timetableData?.id ?? '',
                        department: _selectedDept,
                        academicYear: _selectedYear,
                        semester: _selectedSem,
                        slots: slots,
                        uploadedAt: DateTime.now(),
                      ));
                      if (ctx.mounted) Navigator.pop(ctx);
                      _loadAll();
                    },
                    child: const Text('Remove Slot', style: TextStyle(color: SlateTheme.error)),
                  ),
                if (_subjects.isNotEmpty)
                  ElevatedButton(
                    onPressed: () async {
                      final subj = _subjects.firstWhere(
                        (s) => s.code == selectedSubjCode,
                        orElse: () => _subjects.first,
                      );
                      final slot = TimetableSlot(
                        day: day,
                        time: time,
                        subjectCode: subj.code,
                        subjectName: subj.name,
                        lecturer: lecturerController.text.trim(),
                        classroom: classroomController.text.trim(),
                      );

                      final slots = List<TimetableSlot>.from(_timetableData?.slots ?? []);
                      // Replace existing slot if it exists
                      slots.removeWhere((s) => s.day == day && s.time == time);
                      slots.add(slot);

                      // Capture fs before await
                      final fs = Provider.of<FirestoreService>(context, listen: false);
                      await fs.saveTimetableData(TimetableData(
                        id: _timetableData?.id ?? '',
                        department: _selectedDept,
                        academicYear: _selectedYear,
                        semester: _selectedSem,
                        slots: slots,
                        uploadedAt: DateTime.now(),
                      ));
                      if (ctx.mounted) Navigator.pop(ctx);
                      _loadAll();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: SlateTheme.primaryDeepIndigo),
                    child: const Text('Save Slot', style: TextStyle(color: Colors.white)),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Share Base64 Template Document File ───────────────────────────────────
  void _downloadFile(TimetableFile file) {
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
        title: const Text('Timetable Management'),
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
                          if (!_availableYears.contains(_selectedYear)) {
                            _selectedYear = _availableYears.first;
                          }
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
                    value: _selectedYear,
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    items: _availableYears.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _selectedYear = v;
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // File Upload
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Templates / Subject Lists', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary)),
                        if (!widget.isReadOnly)
                          ElevatedButton.icon(
                            onPressed: _pickAndUploadFile,
                            icon: const Icon(Icons.upload_file, size: 18),
                            label: const Text('Upload File'),
                            style: ElevatedButton.styleFrom(backgroundColor: SlateTheme.accentDarkGold, foregroundColor: Colors.white),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_uploadedFiles.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: Text('No files uploaded yet for this semester.', style: TextStyle(color: SlateTheme.textSecondary))),
                        ),
                      )
                    else
                      ..._uploadedFiles.map((file) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(
                              file.fileType == 'pdf'
                                  ? Icons.picture_as_pdf
                                  : (file.fileType == 'xlsx' || file.fileType == 'xls' ? Icons.table_chart : Icons.image),
                              color: file.fileType == 'pdf' ? Colors.red : (file.fileType == 'xlsx' || file.fileType == 'xls' ? Colors.green : Colors.blue),
                            ),
                            title: Text(file.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('Format: ${file.fileType.toUpperCase()}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.download, color: SlateTheme.primaryDeepIndigo), onPressed: () => _downloadFile(file)),
                                if (!widget.isReadOnly)
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: SlateTheme.error),
                                    onPressed: () async {
                                      final fs = Provider.of<FirestoreService>(context, listen: false);
                                      await fs.deleteTimetableFile(file.id);
                                      _loadAll();
                                    },
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),

                    const SizedBox(height: 24),

                    // Timetable Grid Layout
                    const Text('Weekly Schedule Grid', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary)),
                    const SizedBox(height: 12),
                    if (_subjects.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Please configure subjects under Exam Results (Manage Subjects) to schedule them here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: SlateTheme.textSecondary),
                          ),
                        ),
                      )
                    else
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columnSpacing: 24,
                            headingRowColor: WidgetStateProperty.all(SlateTheme.primaryDeepIndigo),
                            columns: [
                              const DataColumn(label: Text('Time / Day', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                              ..._days.map((day) => DataColumn(label: Text(day, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
                            ],
                            rows: _times.map((time) {
                              final isInterval = time.contains('Interval') || time == '12.30 - 01.00';
                              return DataRow(
                                color: isInterval ? WidgetStateProperty.all(Colors.black.withValues(alpha: 0.05)) : null,
                                cells: [
                                  DataCell(Text(time, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                                  ..._days.map((day) {
                                    if (isInterval) {
                                      return const DataCell(Center(child: Text('INTERVAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black45))));
                                    }

                                    // Find matching scheduled slot
                                    final slot = _timetableData?.slots.firstWhere(
                                      (s) => s.day == day && s.time == time,
                                      orElse: () => TimetableSlot(day: '', time: '', subjectCode: '', subjectName: '', lecturer: '', classroom: ''),
                                    );

                                    final hasClass = slot != null && slot.subjectCode.isNotEmpty;

                                    return DataCell(
                                      InkWell(
                                        onTap: widget.isReadOnly ? null : () => _showSlotDialog(day, time, hasClass ? slot : null),
                                        child: Container(
                                          alignment: Alignment.center,
                                          width: 130,
                                          padding: const EdgeInsets.symmetric(vertical: 4),
                                          child: hasClass
                                              ? Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      slot.subjectName,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: SlateTheme.primaryDeepIndigo),
                                                    ),
                                                    if (slot.lecturer.isNotEmpty)
                                                      Text(
                                                        slot.lecturer,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(fontSize: 9, color: SlateTheme.textSecondary),
                                                      ),
                                                    if (slot.classroom.isNotEmpty)
                                                      Text(
                                                        slot.classroom,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(fontSize: 9, color: SlateTheme.success, fontWeight: FontWeight.bold),
                                                      ),
                                                  ],
                                                )
                                              : const Center(
                                                  child: Icon(Icons.add, size: 16, color: Colors.black26),
                                                ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              );
                            }).toList(),
                          ),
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
}
