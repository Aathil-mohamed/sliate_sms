import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/student_model.dart';
import '../dept_admin/student_profile_screen.dart';

class StudentManagementScreen extends StatefulWidget {
  const StudentManagementScreen({super.key});

  @override
  State<StudentManagementScreen> createState() => _StudentManagementScreenState();
}

class _StudentManagementScreenState extends State<StudentManagementScreen> {
  String _searchQuery = '';
  String? _selectedDept;
  String? _selectedYear;
  String _sortBy = 'name'; // 'name', 'regNumber'

  void _showEditStudentDialog(Student student) {
    final nameController = TextEditingController(text: student.name);
    final regController = TextEditingController(text: student.regNumber);
    final phoneController = TextEditingController(text: student.phone ?? '');
    final emailController = TextEditingController(text: student.email ?? '');
    final addressController = TextEditingController(text: student.address ?? '');
    final parentController = TextEditingController(text: student.parentName ?? '');
    final emergencyController = TextEditingController(text: student.emergencyContact ?? '');
    final nicController = TextEditingController(text: student.nicNumber ?? '');
    
    String? selectedDept = student.displayDepartment;
    String? selectedStatus = student.displayStatus;
    String? selectedGender = student.gender ?? 'Male';
    DateTime? selectedDob = student.dateOfBirth;
    DateTime selectedJoinDate = student.admissionDate ?? student.registeredAt;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.edit_note, color: SlateTheme.primaryDeepIndigo),
                  SizedBox(width: 8),
                  Text('Edit Student Info'),
                ],
              ),
              content: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.9,
                ),
                child: SizedBox(
                  width: 480,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 10, bottom: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: 'Student Full Name'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: regController,
                        decoration: const InputDecoration(labelText: 'Registration Number'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedDept,
                        decoration: const InputDecoration(labelText: 'Department'),
                        items: AppDepartment.allNames.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (v) => setDialogState(() => selectedDept = v),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedJoinDate,
                            firstDate: DateTime(2010),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedJoinDate = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Course Join Date'),
                          child: Text(DateFormat('yyyy-MM-dd').format(selectedJoinDate)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: StudentStatus.allNames.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (v) => setDialogState(() => selectedStatus = v),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nicController,
                        decoration: const InputDecoration(labelText: 'NIC Number'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedGender,
                        decoration: const InputDecoration(labelText: 'Gender'),
                        items: GenderOptions.all.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (v) => setDialogState(() => selectedGender = v),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDob ?? DateTime(2000),
                            firstDate: DateTime(1980),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedDob = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Date of Birth'),
                          child: Text(selectedDob != null ? DateFormat('yyyy-MM-dd').format(selectedDob!) : 'Select Date'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: phoneController,
                        decoration: const InputDecoration(labelText: 'Phone Number'),
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailController,
                        decoration: const InputDecoration(labelText: 'Email Address'),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: addressController,
                        decoration: const InputDecoration(labelText: 'Address'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: parentController,
                        decoration: const InputDecoration(labelText: 'Guardian Name'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emergencyController,
                        decoration: const InputDecoration(labelText: 'Emergency Contact'),
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),
                ),
              ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (nameController.text.trim().isEmpty || regController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Name and Registration Number cannot be empty.')),
                            );
                            return;
                          }

                          final computedBatch = selectedJoinDate.year.toString();
                          final effectiveDate = selectedJoinDate;
                          final progCode = (selectedDept ?? student.displayProgrammeCode).replaceAll(' ', '').toUpperCase();
                          final isHnda = progCode.contains('A') || progCode.contains('ACCOUNT');
                          final maxAcademicSemesters = isHnda ? 8 : 4;
                          final maxMonths = maxAcademicSemesters * 6;

                          final now = DateTime.now();
                          int elapsedMonths = (now.year - effectiveDate.year) * 12 + (now.month - effectiveDate.month);
                          if (now.day < effectiveDate.day) elapsedMonths--;
                          if (elapsedMonths < 0) elapsedMonths = 0;

                          String computedAcademicYear;
                          if (student.isProgrammeCompleted) {
                            computedAcademicYear = 'Graduated';
                          } else if (student.isTrainingCompleted || student.isTrainingEligible || elapsedMonths >= maxMonths) {
                            computedAcademicYear = isHnda ? 'Fourth Year' : 'Second Year';
                          } else if (student.currentYearNumber != null) {
                            switch (student.currentYearNumber) {
                              case 1:
                                computedAcademicYear = 'First Year';
                                break;
                              case 2:
                                computedAcademicYear = 'Second Year';
                                break;
                              case 3:
                                computedAcademicYear = 'Third Year';
                                break;
                              case 4:
                                computedAcademicYear = 'Fourth Year';
                                break;
                              default:
                                computedAcademicYear = 'Year ${student.currentYearNumber}';
                            }
                          } else {
                            if (elapsedMonths < 12) {
                              computedAcademicYear = 'First Year';
                            } else if (elapsedMonths < 24) {
                              computedAcademicYear = 'Second Year';
                            } else if (isHnda && elapsedMonths < 36) {
                              computedAcademicYear = 'Third Year';
                            } else if (isHnda && elapsedMonths < 48) {
                              computedAcademicYear = 'Fourth Year';
                            } else {
                              computedAcademicYear = isHnda ? 'Fourth Year' : 'Second Year';
                            }
                          }

                          final updated = Student(
                            id: student.id,
                            name: nameController.text.trim(),
                            regNumber: regController.text.trim().toUpperCase(),
                            course: selectedDept ?? student.course,
                            faceImageBase64: student.faceImageBase64,
                            faceFeatures: student.faceFeatures,
                            registeredAt: student.registeredAt,
                            isActive: student.isActive,
                            nicNumber: nicController.text.trim().isEmpty ? null : nicController.text.trim(),
                            dateOfBirth: selectedDob,
                            gender: selectedGender,
                            phone: phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
                            email: emailController.text.trim().isEmpty ? null : emailController.text.trim(),
                            address: addressController.text.trim().isEmpty ? null : addressController.text.trim(),
                            parentName: parentController.text.trim().isEmpty ? null : parentController.text.trim(),
                            emergencyContact: emergencyController.text.trim().isEmpty ? null : emergencyController.text.trim(),
                            department: selectedDept,
                            academicYear: computedAcademicYear,
                            batch: computedBatch,
                            admissionDate: selectedJoinDate,
                            status: selectedStatus,
                            programmeCode: student.programmeCode ?? (selectedDept ?? student.course).replaceAll(' ', ''),
                            studyMode: student.studyMode,
                            currentSemesterNumber: student.currentSemesterNumber,
                            currentYearNumber: student.currentYearNumber,
                            academicStatus: student.academicStatus,
                            trainingPlacementId: student.trainingPlacementId,
                            isTrainingEligible: student.isTrainingEligible,
                            isTrainingCompleted: student.isTrainingCompleted,
                            isProgrammeCompleted: student.isProgrammeCompleted,
                            failedSubjectCodes: student.failedSubjectCodes,
                            specialisation: student.specialisation,
                            selectedElectiveCodes: student.selectedElectiveCodes,
                            programmeCompletionStatus: student.programmeCompletionStatus,
                            outstandingRequirements: student.outstandingRequirements,
                          );

                          setDialogState(() => isSaving = true);
                          try {
                            final fs = Provider.of<FirestoreService>(context, listen: false);
                            await fs.updateStudentDetails(updated);
                            if (context.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Student information updated successfully.')),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: SlateTheme.primaryDeepIndigo),
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Save Details', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final fs = Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Student Directory'),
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

          // Sort & Filter logic
          var filtered = allStudents.where((s) {
            final deptMatch = _selectedDept == null || s.displayDepartment == _selectedDept;
            final yearMatch = _selectedYear == null || s.displayAcademicYear == _selectedYear;
            final searchMatch = _searchQuery.isEmpty ||
                s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                s.regNumber.toLowerCase().contains(_searchQuery.toLowerCase());
            return deptMatch && yearMatch && searchMatch;
          }).toList();

          filtered.sort((a, b) {
            if (_sortBy == 'regNumber') {
              return a.regNumber.compareTo(b.regNumber);
            }
            return a.name.toLowerCase().compareTo(b.name.toLowerCase());
          });

          return Column(
            children: [
              // Search & Filter Panel
              Container(
                color: SlateTheme.primaryDeepIndigo,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    TextField(
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search by name or ID...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(Icons.search, color: Colors.white70),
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
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          // Dept Filter
                          DropdownButton<String>(
                            dropdownColor: SlateTheme.primaryDeepIndigo,
                            value: _selectedDept,
                            hint: const Text('All Departments', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.white70),
                            items: [
                              const DropdownMenuItem(value: null, child: Text('All Departments', style: TextStyle(color: Colors.white))),
                              ...AppDepartment.allNames.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(color: Colors.white)))),
                            ],
                            onChanged: (v) => setState(() {
                              _selectedDept = v;
                              final clean = (v ?? '').toUpperCase().replaceAll(' ', '');
                              final isHnda = clean.contains('HNDA') || clean.contains('A');
                              if (!isHnda && v != null && (_selectedYear == 'Third Year' || _selectedYear == 'Fourth Year')) {
                                _selectedYear = null;
                              }
                            }),
                          ),
                          const SizedBox(width: 16),
                          // Year Filter
                          DropdownButton<String?>(
                            dropdownColor: SlateTheme.primaryDeepIndigo,
                            value: _selectedYear,
                            hint: const Text('All Years', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.white70),
                            items: () {
                              final clean = (_selectedDept ?? '').toUpperCase().replaceAll(' ', '');
                              final isHnda = clean.contains('HNDA') || clean.contains('A');
                              final years = (_selectedDept == null || isHnda)
                                  ? AcademicYear.allNames
                                  : ['First Year', 'Second Year'];
                              return <DropdownMenuItem<String?>>[
                                const DropdownMenuItem<String?>(value: null, child: Text('All Years', style: TextStyle(color: Colors.white))),
                                ...years.map((e) => DropdownMenuItem<String?>(value: e, child: Text(e, style: const TextStyle(color: Colors.white)))),
                              ];
                            }(),
                            onChanged: (v) => setState(() => _selectedYear = v),
                          ),
                          const SizedBox(width: 16),
                          // Sort Option
                          DropdownButton<String>(
                            dropdownColor: SlateTheme.primaryDeepIndigo,
                            value: _sortBy,
                            icon: const Icon(Icons.sort, color: Colors.white70),
                            items: const [
                              DropdownMenuItem(value: 'name', child: Text('Sort by Name', style: TextStyle(color: Colors.white))),
                              DropdownMenuItem(value: 'regNumber', child: Text('Sort by Reg No', style: TextStyle(color: Colors.white))),
                            ],
                            onChanged: (v) => setState(() => _sortBy = v ?? 'name'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Student List
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('No students found matching filters.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final s = filtered[idx];
                          return Card(
                            color: Colors.white,
                            surfaceTintColor: Colors.transparent,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: SlateTheme.divider),
                            ),
                            elevation: 1.5,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => StudentProfileScreen(student: s)),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    // Student Photo
                                    Builder(
                                      builder: (context) {
                                        final bytes = s.photoBytes;
                                        if (bytes != null) {
                                          return ClipRRect(
                                            borderRadius: BorderRadius.circular(12),
                                            child: Image.memory(
                                              bytes,
                                              width: 60,
                                              height: 70,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => CircleAvatar(
                                                radius: 30,
                                                backgroundColor: SlateTheme.primaryLighter,
                                                child: Text(
                                                  s.initials,
                                                  style: const TextStyle(fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo),
                                                ),
                                              ),
                                            ),
                                          );
                                        }
                                        return CircleAvatar(
                                          radius: 30,
                                          backgroundColor: SlateTheme.primaryLighter,
                                          child: Text(
                                            s.initials,
                                            style: const TextStyle(fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.name,
                                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            s.regNumber,
                                            style: const TextStyle(fontSize: 13, color: SlateTheme.textSecondary),
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              Chip(
                                                padding: EdgeInsets.zero,
                                                label: Text(s.displayDepartment, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: SlateTheme.primaryDeepIndigo)),
                                                backgroundColor: SlateTheme.primaryDeepIndigo.withValues(alpha: 0.08),
                                                side: BorderSide(color: SlateTheme.primaryDeepIndigo.withValues(alpha: 0.2)),
                                              ),
                                              Chip(
                                                padding: EdgeInsets.zero,
                                                label: Text(s.displayAcademicYear, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: SlateTheme.success)),
                                                backgroundColor: SlateTheme.success.withValues(alpha: 0.08),
                                                side: BorderSide(color: SlateTheme.success.withValues(alpha: 0.2)),
                                              ),
                                              if (s.isTrainingEligible || s.displayAcademicStatus.toLowerCase().contains('training'))
                                                Chip(
                                                  padding: EdgeInsets.zero,
                                                  label: Text(s.displayAcademicStatus, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: SlateTheme.accentDarkGold)),
                                                  backgroundColor: SlateTheme.accentLightGold,
                                                  side: BorderSide(color: SlateTheme.accentDarkGold.withValues(alpha: 0.3)),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: SlateTheme.primaryDeepIndigo),
                                      onPressed: () => _showEditStudentDialog(s),
                                    ),
                                  ],
                                ),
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
