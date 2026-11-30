import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/student_model.dart';
import '../../models/training_placement_model.dart';
import '../../services/training_service.dart';
import '../../core/theme.dart';

class TrainingHubScreen extends StatefulWidget {
  final String? initialDepartment;

  const TrainingHubScreen({super.key, this.initialDepartment});

  @override
  State<TrainingHubScreen> createState() => _TrainingHubScreenState();
}

class _TrainingHubScreenState extends State<TrainingHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TrainingService _trainingService = TrainingService();

  String _selectedDept = 'All';
  String _searchQuery = '';
  bool _isLoading = true;

  List<TrainingPlacement> _allPlacements = [];
  List<Student> _eligibleStudents = [];
  Map<String, int> _counts = {
    'eligible': 0,
    'inProgress': 0,
    'evaluationPending': 0,
    'completed': 0,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    if (widget.initialDepartment != null && widget.initialDepartment!.isNotEmpty) {
      _selectedDept = widget.initialDepartment!;
    }
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final placementsFuture = _selectedDept == 'All'
          ? _trainingService.getAllPlacements()
          : _trainingService.getPlacementsByDepartment(_selectedDept);

      final eligibleFuture = _trainingService.getEligibleStudents(
        department: _selectedDept == 'All' ? null : _selectedDept,
      );

      final results = await Future.wait([placementsFuture, eligibleFuture]);
      final placements = results[0] as List<TrainingPlacement>;
      final eligible = results[1] as List<Student>;

      int inProgress = 0;
      int evaluationPending = 0;
      int completed = 0;
      for (final p in placements) {
        if (p.status == 'Completed') {
          completed++;
        } else if (p.status == 'Evaluation Pending') {
          evaluationPending++;
        } else {
          inProgress++;
        }
      }

      final counts = {
        'eligible': eligible.length,
        'inProgress': inProgress,
        'evaluationPending': evaluationPending,
        'completed': completed,
      };

      if (mounted) {
        setState(() {
          _allPlacements = placements;
          _eligibleStudents = eligible;
          _counts = counts;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Industrial Training Hub'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: SlateTheme.accentGold,
          indicatorWeight: 3.0,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          tabs: [
            Tab(text: 'Active Placements (${_counts['inProgress']})'),
            Tab(text: 'Eligible Students (${_counts['eligible']})'),
            Tab(text: 'Review & Diaries (${_counts['evaluationPending']})'),
            Tab(text: 'Completed (${_counts['completed']})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SlateTheme.primaryDeepIndigo,
        icon: const Icon(Icons.add_business, color: Colors.white),
        label: const Text('Register Placement', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _openRegisterPlacementDialog(),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildFilterHeader(),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildActivePlacementsTab(),
                      _buildEligibleStudentsTab(),
                      _buildReviewDiariesTab(),
                      _buildCompletedPlacementsTab(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildFilterHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: SlateTheme.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by student name or reg no...',
                prefixIcon: const Icon(Icons.search, size: 20, color: SlateTheme.textSecondary),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: SlateTheme.divider)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: SlateTheme.divider)),
                filled: true,
                fillColor: SlateTheme.background,
              ),
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: SlateTheme.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SlateTheme.divider),
            ),
            child: DropdownButton<String>(
              value: _selectedDept,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'All', child: Text('All Departments')),
                DropdownMenuItem(value: 'HND IT', child: Text('HND IT')),
                DropdownMenuItem(value: 'HND E', child: Text('HND E')),
                DropdownMenuItem(value: 'HND A', child: Text('HND A')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedDept = val);
                  _loadData();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab 1: Active Placements ──────────────────────────────────────────────

  Widget _buildActivePlacementsTab() {
    final active = _allPlacements.where((p) {
      final matchesSearch = p.studentName.toLowerCase().contains(_searchQuery) ||
          p.regNumber.toLowerCase().contains(_searchQuery) ||
          p.organisationName.toLowerCase().contains(_searchQuery);
      return matchesSearch && (p.status == 'In Progress' || p.status == 'Registered');
    }).toList();

    if (active.isEmpty) {
      return _buildEmptyState('No active training placements found.');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: active.length,
      itemBuilder: (context, i) => _buildPlacementCard(active[i]),
    );
  }

  // ── Tab 2: Eligible Students ──────────────────────────────────────────────

  Widget _buildEligibleStudentsTab() {
    final eligible = _eligibleStudents.where((s) {
      return s.name.toLowerCase().contains(_searchQuery) ||
          s.regNumber.toLowerCase().contains(_searchQuery);
    }).toList();

    if (eligible.isEmpty) {
      return _buildEmptyState('No eligible students pending placement.');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: eligible.length,
      itemBuilder: (context, i) {
        final s = eligible[i];
        return Card(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: SlateTheme.divider),
          ),
          elevation: 1.5,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: SlateTheme.primaryLighter,
                  child: Text(s.initials, style: const TextStyle(fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${s.regNumber} • ${s.displayDepartment} • ${s.displayStudyMode}',
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.green.shade400),
                        ),
                        child: const Text('Eligible for 6-Month Training',
                            style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openRegisterPlacementDialog(preselectedStudent: s),
                  icon: const Icon(Icons.add, size: 16, color: Colors.white),
                  label: const Text('Assign', style: TextStyle(color: Colors.white, fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SlateTheme.primaryDeepIndigo,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Tab 3: Review & Diaries ───────────────────────────────────────────────

  Widget _buildReviewDiariesTab() {
    final pendingReview = _allPlacements.where((p) {
      final matchesSearch = p.studentName.toLowerCase().contains(_searchQuery) ||
          p.regNumber.toLowerCase().contains(_searchQuery);
      return matchesSearch && (p.status == 'Evaluation Pending' || p.diaryEntries.any((d) => !d.isApproved));
    }).toList();

    if (pendingReview.isEmpty) {
      return _buildEmptyState('No placements currently awaiting evaluation or diary review.');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: pendingReview.length,
      itemBuilder: (context, i) => _buildPlacementCard(pendingReview[i]),
    );
  }

  // ── Tab 4: Completed Placements ───────────────────────────────────────────

  Widget _buildCompletedPlacementsTab() {
    final completed = _allPlacements.where((p) {
      final matchesSearch = p.studentName.toLowerCase().contains(_searchQuery) ||
          p.regNumber.toLowerCase().contains(_searchQuery);
      return matchesSearch && p.status == 'Completed';
    }).toList();

    if (completed.isEmpty) {
      return _buildEmptyState('No completed training records found.');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: completed.length,
      itemBuilder: (context, i) => _buildPlacementCard(completed[i]),
    );
  }

  // ── Placement Card ────────────────────────────────────────────────────────

  Widget _buildPlacementCard(TrainingPlacement p) {
    final progress = p.progressPercentage;
    final isDone = p.isCompleted;

    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SlateTheme.divider),
      ),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.studentName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                      const SizedBox(height: 2),
                      Text('${p.regNumber} • ${p.programmeCode} (${p.studyMode})',
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isDone ? Colors.green.shade100 : Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.status,
                    style: TextStyle(
                      color: isDone ? Colors.green.shade800 : Colors.blue.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                const Icon(Icons.business, size: 18, color: SlateTheme.primaryDeepIndigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    p.organisationName,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
              ],
            ),
            if (p.supervisorName.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.person_pin, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text('Supervisor: ${p.supervisorName} (${p.supervisorPhone})',
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                ],
              ),
            ],
            const SizedBox(height: 14),
            // Progress Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isDone
                      ? 'Training Completed (6 of 6 months)'
                      : 'Progress: ${(p.completedMonths).toStringAsFixed(1)} of ${p.durationMonths} months',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                Text('${(progress * 100).toInt()}%',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isDone ? Colors.green : SlateTheme.primaryDeepIndigo,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Actions Row
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _openDiaryDialog(p),
                  icon: const Icon(Icons.menu_book, size: 16),
                  label: Text('Diaries (${p.diaryEntries.length})', style: const TextStyle(fontSize: 12)),
                ),
                OutlinedButton.icon(
                  onPressed: () => _openReportDialog(p),
                  icon: const Icon(Icons.description, size: 16),
                  label: Text('Reports (${p.reports.length})', style: const TextStyle(fontSize: 12)),
                ),
                if (!isDone)
                  ElevatedButton.icon(
                    onPressed: () => _openSignOffDialog(p),
                    icon: const Icon(Icons.verified, size: 16, color: Colors.white),
                    label: const Text('Sign Off Training', style: TextStyle(color: Colors.white, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                    ),
                  ),
                if (isDone && p.evaluationMarks != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Text(
                      'Score: ${p.evaluationMarks!.toStringAsFixed(0)}% (${p.evaluationGrade ?? 'Pass'})',
                      style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_outlined, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(msg, style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
        ],
      ),
    );
  }

  // ── Dialog: Register Placement ────────────────────────────────────────────

  void _openRegisterPlacementDialog({Student? preselectedStudent}) {
    Student? chosenStudent = preselectedStudent;
    final orgController = TextEditingController();
    final addressController = TextEditingController();
    final sectorController = TextEditingController();
    final supervisorController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();
    DateTime startDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            final availableStudents = preselectedStudent != null
                ? [preselectedStudent]
                : _eligibleStudents;

            return AlertDialog(
              title: const Text('Register Training Placement'),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (preselectedStudent == null)
                        DropdownButtonFormField<Student>(
                          decoration: const InputDecoration(labelText: 'Select Eligible Student'),
                          items: availableStudents
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text('${s.name} (${s.regNumber})'),
                                  ))
                              .toList(),
                          onChanged: (val) => setDlgState(() => chosenStudent = val),
                        )
                      else
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(preselectedStudent.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${preselectedStudent.regNumber} • ${preselectedStudent.displayDepartment}'),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: orgController,
                        decoration: const InputDecoration(labelText: 'Organisation / Company Name *'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: addressController,
                        decoration: const InputDecoration(labelText: 'Organisation Address'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: sectorController,
                        decoration: const InputDecoration(labelText: 'Industry Sector (e.g. IT, Banking, Education)'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: supervisorController,
                        decoration: const InputDecoration(labelText: 'Company Supervisor Name *'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: phoneController,
                              decoration: const InputDecoration(labelText: 'Supervisor Phone'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: emailController,
                              decoration: const InputDecoration(labelText: 'Supervisor Email'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Placement Start Date'),
                        subtitle: Text(DateFormat('yyyy-MM-dd').format(startDate)),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: startDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) setDlgState(() => startDate = picked);
                        },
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
                ElevatedButton(
                  onPressed: () async {
                    if (chosenStudent == null ||
                        orgController.text.trim().isEmpty ||
                        supervisorController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please select a student and enter required fields.')),
                      );
                      return;
                    }

                    final placement = TrainingPlacement(
                      id: '',
                      studentId: chosenStudent!.id,
                      regNumber: chosenStudent!.regNumber,
                      studentName: chosenStudent!.name,
                      programmeCode: chosenStudent!.displayProgrammeCode,
                      department: chosenStudent!.displayDepartment,
                      studyMode: chosenStudent!.displayStudyMode,
                      organisationName: orgController.text.trim(),
                      organisationAddress: addressController.text.trim(),
                      industrySector: sectorController.text.trim(),
                      supervisorName: supervisorController.text.trim(),
                      supervisorPhone: phoneController.text.trim(),
                      supervisorEmail: emailController.text.trim(),
                      startDate: startDate,
                      expectedEndDate: startDate.add(const Duration(days: 180)),
                      durationMonths: 6,
                      status: 'In Progress',
                    );

                    Navigator.pop(ctx);
                    try {
                      await _trainingService.registerPlacement(placement);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Training placement registered successfully!'), backgroundColor: Colors.green),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error registering placement: $e'), backgroundColor: Colors.red),
                        );
                      }
                    }
                    _loadData();
                  },
                  child: const Text('Register Placement'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Dialog: Weekly Diaries ────────────────────────────────────────────────

  void _openDiaryDialog(TrainingPlacement placement) {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            final diaries = placement.diaryEntries;

            return AlertDialog(
              title: Text('Weekly Diaries — ${placement.studentName}'),
              content: SizedBox(
                width: 600,
                height: 450,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Submitted: ${diaries.length} / 24 weeks'),
                        ElevatedButton.icon(
                          onPressed: () => _openAddDiaryDialog(placement, () {
                            setDlgState(() {});
                            _loadData();
                          }),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Log Week Entry'),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Expanded(
                      child: diaries.isEmpty
                          ? const Center(child: Text('No weekly entries submitted yet.'))
                          : ListView.builder(
                              itemCount: diaries.length,
                              itemBuilder: (context, i) {
                                final d = diaries[i];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: d.isApproved ? Colors.green.shade100 : Colors.amber.shade100,
                                      child: Text('W${d.weekNumber}',
                                          style: TextStyle(
                                            color: d.isApproved ? Colors.green.shade800 : Colors.amber.shade800,
                                            fontWeight: FontWeight.bold,
                                          )),
                                    ),
                                    title: Text(d.tasksSummary, maxLines: 2, overflow: TextOverflow.ellipsis),
                                    subtitle: Text(
                                      'Date: ${DateFormat('yyyy-MM-dd').format(d.date)}${d.supervisorFeedback.isNotEmpty ? ' • Feedback: ${d.supervisorFeedback}' : ''}',
                                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                    ),
                                    trailing: d.isApproved
                                        ? const Icon(Icons.check_circle, color: Colors.green)
                                        : IconButton(
                                            icon: const Icon(Icons.check, color: Colors.blue),
                                            tooltip: 'Approve Entry',
                                            onPressed: () async {
                                              await _trainingService.approveDiaryEntry(
                                                placement.id,
                                                d.id,
                                                feedback: 'Approved by ATI Coordinator',
                                              );
                                              if (ctx.mounted) Navigator.pop(ctx);
                                              _loadData();
                                            },
                                          ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
              ],
            );
          },
        );
      },
    );
  }

  void _openAddDiaryDialog(TrainingPlacement placement, VoidCallback onAdded) {
    int week = placement.diaryEntries.length + 1;
    final taskController = TextEditingController();
    final skillsController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Log Week $week Diary Entry'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: taskController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Tasks Undertaken this Week *'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: skillsController,
              decoration: const InputDecoration(labelText: 'Skills & Tools Used'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (taskController.text.trim().isEmpty) return;
              final entry = TrainingDiaryEntry(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                placementId: placement.id,
                weekNumber: week,
                date: DateTime.now(),
                tasksSummary: taskController.text.trim(),
                skillsAcquired: skillsController.text.trim(),
                isApproved: true,
                createdAt: DateTime.now(),
              );
              Navigator.pop(ctx);
              await _trainingService.addDiaryEntry(placement.id, entry);
              onAdded();
            },
            child: const Text('Save Entry'),
          ),
        ],
      ),
    );
  }

  // ── Dialog: Progress & Final Reports ──────────────────────────────────────

  void _openReportDialog(TrainingPlacement placement) {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            final reports = placement.reports;

            return AlertDialog(
              title: Text('Training Reports — ${placement.studentName}'),
              content: SizedBox(
                width: 600,
                height: 400,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Submitted Reports: ${reports.length}'),
                        ElevatedButton.icon(
                          onPressed: () => _openAddReportDialog(placement, () {
                            setDlgState(() {});
                            _loadData();
                          }),
                          icon: const Icon(Icons.upload_file, size: 16),
                          label: const Text('Submit Report'),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Expanded(
                      child: reports.isEmpty
                          ? const Center(child: Text('No reports submitted yet.'))
                          : ListView.builder(
                              itemCount: reports.length,
                              itemBuilder: (context, i) {
                                final r = reports[i];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                                    title: Text(r.reportTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text('${r.reportType} • ${DateFormat('yyyy-MM-dd').format(r.submittedAt)}'),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(r.status, style: TextStyle(color: Colors.blue.shade800, fontSize: 12)),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
              ],
            );
          },
        );
      },
    );
  }

  void _openAddReportDialog(TrainingPlacement placement, VoidCallback onAdded) {
    final titleController = TextEditingController();
    String reportType = 'Monthly Progress';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: const Text('Submit Training Report'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Report Title *'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: reportType,
                decoration: const InputDecoration(labelText: 'Report Type'),
                items: const [
                  DropdownMenuItem(value: 'Monthly Progress', child: Text('Monthly Progress Report')),
                  DropdownMenuItem(value: 'Mid-Term Report', child: Text('Mid-Term Progress Report')),
                  DropdownMenuItem(value: 'Final Training Report', child: Text('Final Comprehensive Report')),
                ],
                onChanged: (val) {
                  if (val != null) setDlgState(() => reportType = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) return;
                final report = TrainingReport(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  placementId: placement.id,
                  reportTitle: titleController.text.trim(),
                  reportType: reportType,
                  submittedAt: DateTime.now(),
                  status: 'Approved',
                );
                Navigator.pop(ctx);
                await _trainingService.submitReport(placement.id, report);
                onAdded();
              },
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Dialog: Sign Off & Complete Training ──────────────────────────────────

  void _openSignOffDialog(TrainingPlacement placement) {
    final marksController = TextEditingController(text: '75');
    String grade = 'Pass';
    final remarksController = TextEditingController(text: 'Satisfactorily completed 6-month industrial training.');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text('Sign Off Training — ${placement.studentName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Signing off certifies that the student has fulfilled all industrial training requirements and unlocks Programme Completion (Graduation).',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: marksController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Evaluation Score (0 - 100) *'),
                onChanged: (val) {
                  final score = double.tryParse(val) ?? 0;
                  setDlgState(() {
                    if (score >= 75) {
                      grade = 'Distinction';
                    } else if (score >= 65) {
                      grade = 'Merit';
                    } else if (score >= 50) {
                      grade = 'Pass';
                    } else {
                      grade = 'Fail';
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: grade,
                decoration: const InputDecoration(labelText: 'Final Grade'),
                items: const [
                  DropdownMenuItem(value: 'Distinction', child: Text('Distinction (≥75)')),
                  DropdownMenuItem(value: 'Merit', child: Text('Merit (65-74)')),
                  DropdownMenuItem(value: 'Pass', child: Text('Pass (50-64)')),
                  DropdownMenuItem(value: 'Fail', child: Text('Fail (<50)')),
                ],
                onChanged: (val) {
                  if (val != null) setDlgState(() => grade = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: remarksController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'ATI Sign-Off Remarks'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
              onPressed: () async {
                final marks = double.tryParse(marksController.text.trim()) ?? 50.0;
                Navigator.pop(ctx);
                try {
                  await _trainingService.completeTraining(
                    placementId: placement.id,
                    studentId: placement.studentId,
                    finalMarks: marks,
                    grade: grade,
                    adminId: 'ADMIN_SIGN_OFF',
                    remarks: remarksController.text.trim(),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Industrial training verified and completed!'), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error signing off training: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
                _loadData();
              },
              child: const Text('Verify & Complete Training', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
