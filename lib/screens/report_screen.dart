import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../models/attendance_model.dart';
import '../models/student_model.dart';

class ReportScreen extends StatefulWidget {
  @override
  _ReportScreenState createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  bool _isLoading = false;
  DateTime _selectedDate = DateTime.now();
  List<AttendanceRecord> _attendanceRecords = [];
  List<Student> _absentStudents = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      _attendanceRecords = await firestoreService.getAttendanceByDate(_selectedDate);
      _absentStudents = await firestoreService.getAbsentStudentsByDate(_selectedDate);
    } catch (e) {
      // Handle error silently
      _attendanceRecords = [];
      _absentStudents = [];
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _setSelectedDate(DateTime date) async {
    setState(() => _selectedDate = date);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Attendance Reports')),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}', style: TextStyle(fontSize: 16)),
                IconButton(
                  icon: Icon(Icons.calendar_today),
                  onPressed: () async {
                    DateTime? newDate = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime.now(),
                    );
                    if (newDate != null) {
                      _setSelectedDate(newDate);
                    }
                  },
                ),
              ],
            ),
          ),
          if (!_isLoading)
            Container(
              padding: EdgeInsets.all(12),
              margin: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text('Present', style: TextStyle(color: Colors.grey)),
                      Text('${_attendanceRecords.length}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green)),
                    ],
                  ),
                  Container(height: 40, width: 1, color: Colors.grey),
                  Column(
                    children: [
                      Text('Absent', style: TextStyle(color: Colors.grey)),
                      Text('${_absentStudents.length}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.red)),
                    ],
                  ),
                  Container(height: 40, width: 1, color: Colors.grey),
                  Column(
                    children: [
                      Text('Selected Date', style: TextStyle(color: Colors.grey)),
                      Text(DateFormat('dd MMM').format(_selectedDate), style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : (_attendanceRecords.isEmpty && _absentStudents.isEmpty)
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, size: 80, color: Colors.grey),
                            SizedBox(height: 16),
                            Text('No student records found', style: TextStyle(color: Colors.grey)),
                            Text('for ${DateFormat('yyyy-MM-dd').format(_selectedDate)}', style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView(
                        children: [
                          if (_attendanceRecords.isNotEmpty) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Text('Present Students', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                            ..._attendanceRecords.map((record) => Card(
                                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.blue,
                                      child: Text(record.studentName[0], style: TextStyle(color: Colors.white)),
                                    ),
                                    title: Text(record.studentName, style: TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text('${record.regNumber} • ${DateFormat('HH:mm').format(record.timestamp)}'),
                                    trailing: Chip(
                                      label: Text(record.status.toUpperCase()),
                                      backgroundColor: Colors.green.shade100,
                                    ),
                                  ),
                                )),
                          ],
                          if (_absentStudents.isNotEmpty) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Text('Absent Students', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                            ),
                            ..._absentStudents.map((student) => Card(
                                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.red,
                                      child: Text(student.name.isNotEmpty ? student.name[0] : 'A', style: TextStyle(color: Colors.white)),
                                    ),
                                    title: Text(student.name, style: TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text(student.regNumber),
                                    trailing: Chip(
                                      label: Text('ABSENT'),
                                      backgroundColor: Colors.red.shade100,
                                    ),
                                  ),
                                )),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}