import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/student_model.dart';
import '../dept_admin/student_profile_screen.dart';

class AllStudentsScreen extends StatefulWidget {
  const AllStudentsScreen({super.key});

  @override
  State<AllStudentsScreen> createState() => _AllStudentsScreenState();
}

class _AllStudentsScreenState extends State<AllStudentsScreen> {
  String? _selectedDept;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final fs = Provider.of<FirestoreService>(context, listen: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Students'),
      ),
      body: StreamBuilder<List<Student>>(
        stream: fs.getAllStudentsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final allStudents = snapshot.data ?? [];
          final filteredStudents = allStudents.where((s) {
            final deptMatch =
                _selectedDept == null || s.displayDepartment == _selectedDept;
            final searchMatch = _searchQuery.isEmpty ||
                s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                s.regNumber.toLowerCase().contains(_searchQuery.toLowerCase());
            return deptMatch && searchMatch;
          }).toList();

          return Column(
            children: [
              // Search + filter bar
              Container(
                color: SlateTheme.primaryDeepIndigo,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    TextField(
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search by name or reg number...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon:
                            const Icon(Icons.search, color: Colors.white70),
                        fillColor: Colors.white.withValues(alpha: 0.15),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (v) {
                        setState(() {
                          _searchQuery = v;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All',
                            selected: _selectedDept == null,
                            onTap: () {
                              setState(() {
                                _selectedDept = null;
                              });
                            },
                          ),
                          const SizedBox(width: 8),
                          ...AppDepartment.values.map(
                            (d) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _FilterChip(
                                label: d.displayName,
                                selected: _selectedDept == d.displayName,
                                onTap: () {
                                  setState(() {
                                    _selectedDept = d.displayName;
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Stats bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: SlateTheme.primaryLighter,
                child: Row(
                  children: [
                    const Icon(Icons.people,
                        size: 16, color: SlateTheme.primaryDeepIndigo),
                    const SizedBox(width: 6),
                    Text(
                      '${filteredStudents.length} students${_selectedDept != null ? ' in $_selectedDept' : ''}',
                      style: const TextStyle(
                        color: SlateTheme.primaryDeepIndigo,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              // Student list
              Expanded(
                child: filteredStudents.isEmpty
                    ? const Center(
                        child: Text('No students found',
                            style: TextStyle(
                                color: SlateTheme.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredStudents.length,
                        itemBuilder: (_, i) {
                          final s = filteredStudents[i];
                          return _StudentCard(
                            student: s,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    StudentProfileScreen(student: s),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? SlateTheme.accentGold : Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? SlateTheme.primaryDeepIndigo
                : Colors.white,
            fontWeight:
                selected ? FontWeight.w700 : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  final Student student;
  final VoidCallback onTap;

  const _StudentCard({required this.student, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SlateTheme.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
                color: SlateTheme.cardShadow,
                blurRadius: 6,
                offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: SlateTheme.primaryLighter,
              child: Text(
                student.initials,
                style: const TextStyle(
                  color: SlateTheme.primaryDeepIndigo,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: SlateTheme.textPrimary,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    student.regNumber,
                    style: const TextStyle(
                      color: SlateTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _Badge(student.displayDepartment,
                          SlateTheme.primaryDeepIndigo),
                      _Badge(
                          student.displayAcademicYear, SlateTheme.success),
                      _Badge(
                        student.displayAcademicStatus,
                        student.displayAcademicStatus == 'Repeat Required'
                            ? Colors.red
                            : (student.displayAcademicStatus == 'Programme Completed'
                                ? Colors.green
                                : (student.displayAcademicStatus.contains('Training')
                                    ? Colors.deepOrange
                                    : Colors.blue)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: SlateTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
            fontSize: 10, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
