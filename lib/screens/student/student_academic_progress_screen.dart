import 'package:flutter/material.dart';
import '../../models/student_model.dart';
import '../../models/curriculum_subject_model.dart';
import '../../models/student_subject_record_model.dart';
import '../../services/academic_progression_service.dart';
import '../../core/theme.dart';

class StudentAcademicProgressScreen extends StatefulWidget {
  final Student student;

  const StudentAcademicProgressScreen({super.key, required this.student});

  @override
  State<StudentAcademicProgressScreen> createState() =>
      _StudentAcademicProgressScreenState();
}

class _StudentAcademicProgressScreenState
    extends State<StudentAcademicProgressScreen> {
  final AcademicProgressionService _progressionService = AcademicProgressionService();
  CourseCompletionReport? _report;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    setState(() => _isLoading = true);
    try {
      final rep = await _progressionService.evaluateAndSyncStudentProgress(widget.student);
      if (mounted) {
        setState(() {
          _report = rep;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;

    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Academic Progress & Completion'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Re-evaluate standing',
            onPressed: _loadProgress,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _report == null
              ? const Center(child: Text('Unable to load progress data.'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStudentBanner(s),
                      const SizedBox(height: 16),
                      _buildCompletionHeroCard(_report!),
                      const SizedBox(height: 16),
                      _buildSummaryStatsGrid(_report!),
                      const SizedBox(height: 20),
                      _buildOutstandingRequirementsCard(_report!),
                      const SizedBox(height: 24),
                      const Text(
                        'SEMESTER-WISE CURRICULUM AUDIT',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: SlateTheme.primaryDeepIndigo,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildSemesterAuditAccordion(_report!),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }

  // ── 1. Student Header Banner ──────────────────────────────────────────────

  Widget _buildStudentBanner(Student s) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: SlateTheme.primaryLighter,
              child: Text(
                s.initials,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: SlateTheme.primaryDeepIndigo,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.name,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${s.regNumber} • ${s.displayDepartment} (${s.displayStudyMode})',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _buildSmallChip('Batch ${s.displayBatch}', Colors.blue.shade800, Colors.blue.shade50),
                      _buildSmallChip(s.displayAcademicYear, Colors.teal.shade800, Colors.teal.shade50),
                      _buildSmallChip(s.displaySemester, Colors.amber.shade900, Colors.amber.shade50),
                      if (s.specialisation != null)
                        _buildSmallChip('Specialisation: ${s.specialisation}', Colors.purple.shade800, Colors.purple.shade50),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallChip(String label, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  // ── 2. Completion Hero Card ───────────────────────────────────────────────

  Widget _buildCompletionHeroCard(CourseCompletionReport r) {
    final isDone = r.isCourseCompleted;
    final percent = (r.completionPercentage * 100).toInt();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      color: isDone ? Colors.green.shade900 : const Color(0xFF1E1B4B),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 68,
                      height: 68,
                      child: CircularProgressIndicator(
                        value: r.completionPercentage,
                        strokeWidth: 7,
                        backgroundColor: Colors.white24,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isDone ? Colors.greenAccent : SlateTheme.accentGold,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDone ? 'PROGRAMME COMPLETED' : 'COMPLETION PENDING',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDone ? Colors.greenAccent : SlateTheme.accentGold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isDone
                            ? 'All academic coursework subjects and 6-month industrial training requirements have been fulfilled.'
                            : '${r.outstandingRequirements.length} requirement(s) pending for official graduation.',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── 3. Summary Stats Grid ─────────────────────────────────────────────────

  Widget _buildSummaryStatsGrid(CourseCompletionReport r) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 360;
        final spacing = isNarrow ? 4.0 : 8.0;
        final paddingH = isNarrow ? 4.0 : 8.0;

        return Row(
          children: [
            Expanded(child: _buildStatTile('Required', '${r.totalRequiredSubjects}', Colors.blue, paddingH)),
            SizedBox(width: spacing),
            Expanded(child: _buildStatTile('Passed', '${r.passedSubjectsCount}', Colors.green, paddingH)),
            SizedBox(width: spacing),
            Expanded(child: _buildStatTile('Repeats', '${r.repeatSubjectsCount}', Colors.red, paddingH)),
            SizedBox(width: spacing),
            Expanded(child: _buildStatTile('Remaining', '${r.remainingSubjectsCount}', Colors.orange, paddingH)),
          ],
        );
      },
    );
  }

  Widget _buildStatTile(String label, String value, Color color, [double horizontalPadding = 8.0]) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 10, horizontal: horizontalPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: const TextStyle(fontSize: 11, color: SlateTheme.textSecondary)),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ),
        ],
      ),
    );
  }

  // ── 4. Outstanding Requirements Checklist ─────────────────────────────────

  Widget _buildOutstandingRequirementsCard(CourseCompletionReport r) {
    if (r.outstandingRequirements.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.shade300),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified, color: Colors.green, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Ready for Graduation — Zero outstanding requirements.',
                style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.pending_actions, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Outstanding Coursework & Training (${r.outstandingRequirements.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            const Divider(height: 18),
            ...r.outstandingRequirements.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.cancel_outlined, color: Colors.red, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontSize: 12,
                          color: item.contains('Repeat') ? Colors.red.shade900 : Colors.black87,
                          fontWeight: item.contains('Repeat') ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 5. Semester-Wise Audit Accordion ──────────────────────────────────────

  Widget _buildSemesterAuditAccordion(CourseCompletionReport r) {
    final semesters = r.semesterWiseSubjects.keys.toList()..sort();

    return Column(
      children: semesters.map((semNum) {
        final subjects = r.semesterWiseSubjects[semNum] ?? [];
        if (subjects.isEmpty) return const SizedBox.shrink();

        final int passedInSem = subjects.where((s) {
          final rec = r.subjectRecordsMap[s.code.toUpperCase()];
          return rec != null && rec.isPassed;
        }).length;

        final bool isSemAllPassed = passedInSem == subjects.length;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2,
          child: ExpansionTile(
            initiallyExpanded: semNum == (widget.student.currentSemesterNumber ?? 1),
            leading: CircleAvatar(
              backgroundColor: isSemAllPassed ? Colors.green.shade100 : Colors.blue.shade100,
              child: Text(
                'S$semNum',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isSemAllPassed ? Colors.green.shade800 : Colors.blue.shade800,
                ),
              ),
            ),
            title: Text(
              'Semester $semNum (${_getSemesterYearName(semNum)})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            subtitle: Text(
              '$passedInSem of ${subjects.length} subjects passed',
              style: TextStyle(
                color: isSemAllPassed ? Colors.green.shade700 : Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
            children: [
              const Divider(height: 1),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: subjects.length,
                separatorBuilder: (_, __) => const Divider(height: 10),
                itemBuilder: (context, i) {
                  final sub = subjects[i];
                  final rec = r.subjectRecordsMap[sub.code.toUpperCase()];

                  return _buildSubjectRow(sub, rec);
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSubjectRow(CurriculumSubject sub, StudentSubjectRecord? rec) {
    Color statusBg = Colors.grey.shade100;
    Color statusText = Colors.grey.shade700;
    String statusLabel = 'Not Registered';

    if (rec != null) {
      if (rec.isPassed) {
        statusBg = Colors.green.shade50;
        statusText = Colors.green.shade800;
        statusLabel = 'Passed (${rec.finalGrade ?? 'P'})';
      } else if (rec.isFailedOrRepeat) {
        statusBg = Colors.red.shade50;
        statusText = Colors.red.shade800;
        statusLabel = 'Repeat Required (${rec.finalGrade ?? 'F'})';
      } else {
        statusBg = Colors.blue.shade50;
        statusText = Colors.blue.shade800;
        statusLabel = rec.status;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      sub.code,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    if (sub.isElective)
                      _buildMiniBadge('Elective', Colors.orange)
                    else if (sub.specialisation != null)
                      _buildMiniBadge(sub.specialisation!, Colors.purple)
                    else
                      _buildMiniBadge('Compulsory', Colors.blue),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  sub.name,
                  style: TextStyle(color: Colors.grey.shade800, fontSize: 12),
                ),
                if (rec != null && rec.attemptCount > 1) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Attempts: ${rec.attemptCount} sitting(s)',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: statusText.withValues(alpha: 0.3)),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(color: statusText, fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  String _getSemesterYearName(int sem) {
    if (sem <= 2) return 'Year 1';
    if (sem <= 4) return 'Year 2';
    if (sem <= 6) return 'Year 3';
    return 'Year 4';
  }
}
