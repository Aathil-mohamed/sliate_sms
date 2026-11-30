import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/student_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import 'dept_admin/student_profile_screen.dart';

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  List<Student> _students = [];
  List<Student> _filteredStudents = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredStudents = _students.where((s) {
        return s.name.toLowerCase().contains(query) ||
            s.regNumber.toLowerCase().contains(query) ||
            s.displayDepartment.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      
      final dept = auth.currentDepartment;
      final students = dept != null 
          ? await firestoreService.getStudentsByDepartment(dept)
          : await firestoreService.getAllStudents();

      students.sort((a, b) => a.name.compareTo(b.name));
      setState(() {
        _students = students;
        _filteredStudents = students;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load students: $e'),
            backgroundColor: SlateTheme.error,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _openEditDialog(Student student) {
    final auth = Provider.of<AuthService>(context, listen: false);
    showDialog(
      context: context,
      builder: (_) => _EditStudentDialog(
        student: student,
        isSuperAdmin: auth.isSuperAdmin,
        onSaved: _loadStudents,
      ),
    );
  }

  Widget _buildAvatar(Student student) {
    if (student.faceImageBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(student.faceImageBase64);
        return CircleAvatar(
          radius: 28,
          backgroundImage: MemoryImage(bytes),
        );
      } catch (_) {}
    }
    return CircleAvatar(
      radius: 28,
      backgroundColor: SlateTheme.primaryLighter,
      child: Text(
        student.name.isNotEmpty ? student.name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: SlateTheme.primaryDeepIndigo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final String title = auth.currentDepartment != null 
        ? '${auth.currentDepartment} Students' 
        : 'Registered Students';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadStudents,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or reg number...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: SlateTheme.surfaceVariant,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              ),
            ),
          ),

          // Count badge
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: SlateTheme.primaryLighter,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_filteredStudents.length} student${_filteredStudents.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: SlateTheme.primaryDeepIndigo,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Student list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredStudents.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.people_outline, size: 64, color: Colors.grey),
                            const SizedBox(height: 12),
                            Text(
                              _searchController.text.isNotEmpty
                                  ? 'No students found'
                                  : 'No students registered yet',
                              style: const TextStyle(color: Colors.grey, fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadStudents,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: _filteredStudents.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final student = _filteredStudents[index];
                            return Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: SlateTheme.divider),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: _buildAvatar(student),
                                title: Text(
                                  student.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(Icons.badge_outlined, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text(
                                          student.regNumber,
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        const Icon(Icons.school_outlined, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${student.displayDepartment} • ${student.displayAcademicYear}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (student.displayAcademicStatus == 'Repeat Required'
                                                ? Colors.red
                                                : (student.displayAcademicStatus == 'Programme Completed'
                                                    ? Colors.green
                                                    : (student.displayAcademicStatus.contains('Training')
                                                        ? Colors.deepOrange
                                                        : SlateTheme.primaryDeepIndigo)))
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        student.displayAcademicStatus,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: student.displayAcademicStatus == 'Repeat Required'
                                              ? Colors.red
                                              : (student.displayAcademicStatus == 'Programme Completed'
                                                  ? Colors.green
                                                  : (student.displayAcademicStatus.contains('Training')
                                                      ? Colors.deepOrange
                                                      : SlateTheme.primaryDeepIndigo)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => StudentProfileScreen(student: student)),
                                  );
                                },
                                trailing: IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: SlateTheme.primaryDeepIndigo),
                                  tooltip: 'Edit Student',
                                  onPressed: () => _openEditDialog(student),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _EditStudentDialog extends StatefulWidget {
  final Student student;
  final VoidCallback onSaved;
  final bool isSuperAdmin;

  const _EditStudentDialog({
    required this.student,
    required this.onSaved,
    required this.isSuperAdmin,
  });

  @override
  State<_EditStudentDialog> createState() => _EditStudentDialogState();
}

class _EditStudentDialogState extends State<_EditStudentDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _regNumberController;
  String? _selectedDept;
  bool _isLoading = false;

  bool get _isSuperAdmin => widget.isSuperAdmin;
  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.student.name);
    _regNumberController = TextEditingController(text: widget.student.regNumber);
    _selectedDept = widget.student.displayDepartment;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _regNumberController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);

      await firestoreService.updateStudentInfo(
        studentId: widget.student.id,
        name: _nameController.text.trim(),
        regNumber: _regNumberController.text.trim().toUpperCase(),
        course: _selectedDept ?? 'HNDIT',
        department: _selectedDept,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Student updated successfully!'), backgroundColor: SlateTheme.success),
        );
        widget.onSaved();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e'), backgroundColor: SlateTheme.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.edit, color: SlateTheme.primaryDeepIndigo),
          SizedBox(width: 8),
          Text('Edit Student'),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => v == null || v.isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _regNumberController,
                decoration: const InputDecoration(labelText: 'Registration Number', prefixIcon: Icon(Icons.badge_outlined)),
                validator: (v) => v == null || v.isEmpty ? 'Reg number is required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedDept,
                decoration: const InputDecoration(labelText: 'Department'),
                // Security: dept admin cannot change student's department
                items: AppDepartment.allNames.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: _isSuperAdmin ? (val) => setState(() => _selectedDept = val) : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _save,
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}
