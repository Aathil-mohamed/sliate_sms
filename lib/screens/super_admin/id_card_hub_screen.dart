import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../services/id_card_generator.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/student_model.dart';

/// Super Admin screen to generate batch ID cards per department & academic year.
class IdCardHubScreen extends StatefulWidget {
  const IdCardHubScreen({super.key});

  @override
  State<IdCardHubScreen> createState() => _IdCardHubScreenState();
}

class _IdCardHubScreenState extends State<IdCardHubScreen> {
  String _selectedDept = AppDepartment.hndIT.displayName;
  String _selectedYear = 'All Years';
  List<Student> _students = [];
  bool _isLoading = false;
  bool _hasFetched = false;
  bool _isDeptLocked = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentDepartment != null) {
      _selectedDept = auth.currentDepartment!;
      _isDeptLocked = true;
    }
  }

  bool get _isHnda {
    final clean = _selectedDept.toUpperCase().replaceAll(' ', '');
    return clean.contains('HNDA') || clean.contains('ACCOUNT') || clean == 'HNDA';
  }

  List<String> get _yearOptions {
    if (_isHnda) {
      return const [
        'All Years',
        'First Year',
        'Second Year',
        'Third Year',
        'Fourth Year',
      ];
    }
    // HND IT and HND E are 2-year programmes
    return const [
      'All Years',
      'First Year',
      'Second Year',
    ];
  }

  List<Student> get _filteredStudents {
    if (_selectedYear == 'All Years') return _students;
    return _students.where((s) => s.displayAcademicYear == _selectedYear).toList();
  }

  Future<void> _fetchStudents() async {
    setState(() { _isLoading = true; _hasFetched = false; });
    try {
      final fs = Provider.of<FirestoreService>(context, listen: false);
      final results = await fs.getStudentsByDepartment(_selectedDept);
      setState(() {
        _students = results;
        _hasFetched = true;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _generateBatch({bool downloadPdf = false}) async {
    final toGenerate = _filteredStudents;
    if (toGenerate.isEmpty) return;

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: SizedBox(
          height: 80,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Generating ID Cards...'),
            ],
          ),
        ),
      ),
    );

    try {
      if (downloadPdf) {
        await IdCardGenerator.shareOrDownloadBatchIdCards(toGenerate);
      } else {
        await IdCardGenerator.printBatchIdCards(toGenerate);
      }
    } finally {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _generateSingle(Student student) async {
    await IdCardGenerator.printIdCard(student);
  }

  Future<void> _downloadSingle(Student student) async {
    await IdCardGenerator.shareOrDownloadIdCard(student);
  }

  Color _deptColor(String dept) {
    switch (dept) {
      case 'HND IT': return SlateTheme.primaryDeepIndigo;
      case 'HND E':  return const Color(0xFF00897B); // teal
      case 'HND A':  return const Color(0xFFE65100); // deep orange
      default:       return SlateTheme.primaryDeepIndigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    final deptColor = _deptColor(_selectedDept);

    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Generate ID Cards'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: SlateTheme.primaryDeepIndigo,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ── Selection Panel ──────────────────────────────────────────────
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [SlateTheme.primaryDeepIndigo, deptColor.withValues(alpha: 0.8)],
              ),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4))],
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select Department & Year',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SelectCard(
                        label: 'Department',
                        value: _selectedDept,
                        items: _isDeptLocked ? [_selectedDept] : AppDepartment.allNames,
                        icon: Icons.school,
                        onChanged: _isDeptLocked ? null : (val) => setState(() {
                          _selectedDept = val!;
                          _hasFetched = false;
                          _students = [];
                          if (!_yearOptions.contains(_selectedYear)) {
                            _selectedYear = 'All Years';
                          }
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SelectCard(
                        label: 'Academic Year',
                        value: _yearOptions.contains(_selectedYear) ? _selectedYear : 'All Years',
                        items: _yearOptions,
                        icon: Icons.calendar_today,
                        onChanged: (val) => setState(() => _selectedYear = val!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _fetchStudents,
                    icon: _isLoading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.search, color: Colors.white),
                    label: Text(_isLoading ? 'Loading...' : 'Load Students',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SlateTheme.accentDarkGold,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Results ─────────────────────────────────────────────────────
          Expanded(
            child: !_hasFetched
                ? _buildEmptyState()
                : _filteredStudents.isEmpty
                    ? _buildNoStudentsState()
                    : _buildStudentList(deptColor),
          ),
        ],
      ),

      // ── Batch Export & Print FABs ──────────────────────────────────────
      floatingActionButton: _hasFetched && _filteredStudents.isNotEmpty
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.extended(
                  heroTag: 'download_all_cards',
                  onPressed: () => _generateBatch(downloadPdf: true),
                  backgroundColor: SlateTheme.primaryDeepIndigo,
                  icon: const Icon(Icons.download_rounded, color: Colors.white),
                  label: Text(
                    'Save PDF (${_filteredStudents.length})',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                FloatingActionButton.extended(
                  heroTag: 'print_all_cards',
                  onPressed: () => _generateBatch(downloadPdf: false),
                  backgroundColor: SlateTheme.accentDarkGold,
                  icon: const Icon(Icons.print, color: Colors.white),
                  label: Text(
                    'Print (${_filteredStudents.length})',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildStudentList(Color deptColor) {
    // Group students by year
    final groups = <String, List<Student>>{};
    if (_selectedYear == 'All Years') {
      for (final s in _filteredStudents) {
        final year = s.displayAcademicYear;
        groups.putIfAbsent(year, () => []).add(s);
      }
    } else {
      groups[_selectedYear] = _filteredStudents;
    }

    return Column(
      children: [
        // Summary bar
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: deptColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: deptColor.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(Icons.badge, color: deptColor, size: 20),
              const SizedBox(width: 10),
              Text('$_selectedDept — $_selectedYear',
                style: TextStyle(fontWeight: FontWeight.w600, color: deptColor)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: deptColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${_filteredStudents.length} students',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),

        // Student list grouped by year
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: groups.entries.expand((entry) {
              return [
                // Year header
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: deptColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: deptColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.class_, size: 14, color: deptColor),
                            const SizedBox(width: 6),
                            Text(entry.key,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: deptColor)),
                            const SizedBox(width: 6),
                            Text('(${entry.value.length})',
                              style: TextStyle(fontSize: 11, color: deptColor.withValues(alpha: 0.7))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Students in this year group
                ...entry.value.asMap().entries.map((e) {
                  final idx = e.key;
                  final s = e.value;
                  return _StudentCard(
                    student: s,
                    index: idx + 1,
                    deptColor: deptColor,
                    onDownload: () => _downloadSingle(s),
                    onPrint: () => _generateSingle(s),
                  );
                }),
              ];
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.badge_outlined, size: 80, color: SlateTheme.textSecondary.withValues(alpha: 0.4)),
          const SizedBox(height: 20),
          const Text('Select a department & year,\nthen tap "Load Students"',
            textAlign: TextAlign.center,
            style: TextStyle(color: SlateTheme.textSecondary, fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildNoStudentsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_off_outlined, size: 80, color: SlateTheme.textSecondary.withValues(alpha: 0.4)),
          const SizedBox(height: 20),
          Text('No students found\nin $_selectedDept — $_selectedYear',
            textAlign: TextAlign.center,
            style: const TextStyle(color: SlateTheme.textSecondary, fontSize: 15)),
        ],
      ),
    );
  }
}

// ── Supporting Widgets ───────────────────────────────────────────────────────

class _SelectCard extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final IconData icon;
  final ValueChanged<String?>? onChanged;

  const _SelectCard({
    required this.label,
    required this.value,
    required this.items,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        icon: const Icon(Icons.expand_more, color: Colors.white70, size: 18),
        dropdownColor: SlateTheme.primaryDeepIndigo,
        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
        items: items.map((item) => DropdownMenuItem(
          value: item,
          child: Text(item, style: const TextStyle(color: Colors.white)),
        )).toList(),
        onChanged: onChanged,
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  final Student student;
  final int index;
  final Color deptColor;
  final VoidCallback onDownload;
  final VoidCallback onPrint;

  const _StudentCard({
    required this.student,
    required this.index,
    required this.deptColor,
    required this.onDownload,
    required this.onPrint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SlateTheme.divider),
        boxShadow: const [BoxShadow(color: SlateTheme.cardShadow, blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Stack(
          alignment: Alignment.bottomRight,
          children: [
            Builder(
              builder: (_) {
                final bytes = student.photoBytes;
                if (bytes != null) {
                  return ClipOval(
                    child: Image.memory(
                      bytes,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => CircleAvatar(
                        radius: 22,
                        backgroundColor: deptColor.withValues(alpha: 0.12),
                        child: Text(student.initials, style: TextStyle(fontWeight: FontWeight.bold, color: deptColor)),
                      ),
                    ),
                  );
                }
                return CircleAvatar(
                  radius: 22,
                  backgroundColor: deptColor.withValues(alpha: 0.12),
                  child: Text(student.initials, style: TextStyle(fontWeight: FontWeight.bold, color: deptColor)),
                );
              },
            ),
            CircleAvatar(
              radius: 9,
              backgroundColor: deptColor,
              child: Text(
                '$index',
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
        title: Text(student.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: SlateTheme.textPrimary)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Flexible(
                child: Text(student.regNumber,
                  style: const TextStyle(fontSize: 12, color: SlateTheme.textSecondary),
                  overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: deptColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  student.displayAcademicYear,
                  style: TextStyle(fontSize: 10, color: deptColor, fontWeight: FontWeight.w600),
                ),
              ),
              if (student.isTrainingEligible || student.displayAcademicStatus.toLowerCase().contains('training')) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: SlateTheme.accentLightGold,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Training',
                    style: TextStyle(fontSize: 10, color: SlateTheme.accentDarkGold, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.download_rounded, color: deptColor),
              tooltip: 'Save CR80 ID Card PDF (Exact Card Size)',
              onPressed: onDownload,
            ),
            IconButton(
              icon: Icon(Icons.print, color: deptColor),
              tooltip: 'Print this student\'s ID Card',
              onPressed: onPrint,
            ),
          ],
        ),
      ),
    );
  }
}
