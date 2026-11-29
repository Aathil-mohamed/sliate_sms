import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../services/id_card_generator.dart';
import '../../core/theme.dart';
import '../../models/student_model.dart';

class IdCardScreen extends StatefulWidget {
  const IdCardScreen({super.key});

  @override
  State<IdCardScreen> createState() => _IdCardScreenState();
}

class _IdCardScreenState extends State<IdCardScreen> {
  List<Student> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    final fs = Provider.of<FirestoreService>(context, listen: false);
    
    if (auth.currentDepartment != null) {
      _students = await fs.getStudentsByDepartment(auth.currentDepartment!);
    } else {
      _students = await fs.getAllStudents();
    }
    setState(() => _isLoading = false);
  }

  Future<void> _generateAndPrintIdCard(Student student) async {
    await IdCardGenerator.printIdCard(student);
  }

  String _selectedFilter = 'All';

  List<Student> get _filteredStudents {
    if (_selectedFilter == 'All') return _students;
    return _students.where((s) => s.displayDepartment == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final isSuper = auth.currentDepartment == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Generate ID Cards')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (isSuper)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedFilter,
                      decoration: const InputDecoration(
                        labelText: 'Filter by Department',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: ['All', 'HND IT', 'HND E', 'HND A']
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedFilter = val);
                        }
                      },
                    ),
                  ),
                Expanded(
                  child: _filteredStudents.isEmpty
                      ? const Center(child: Text('No students found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredStudents.length,
                          itemBuilder: (_, i) {
                            final s = _filteredStudents[i];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: SlateTheme.primaryLighter,
                                  child: Text(s.initials),
                                ),
                                title: Text(s.name),
                                subtitle: Text('${s.regNumber} • ${s.displayDepartment}'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.print, color: SlateTheme.primaryDeepIndigo),
                                  onPressed: () => _generateAndPrintIdCard(s),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
