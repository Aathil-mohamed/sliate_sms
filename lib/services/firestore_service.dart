import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/attendance_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AttendanceRecord createAttendanceRecord(Student student, double confidence) {
    return AttendanceRecord(
      id: '',
      studentId: student.id,
      studentName: student.name,
      regNumber: student.regNumber,
      date: DateTime.now(),
      timestamp: DateTime.now(),
      status: 'present',
      confidence: confidence,
    );
  }

  Future<String> addStudent(Student student) async {
    try {
      DocumentReference docRef = await _firestore.collection('students').add(student.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add student: $e');
    }
  }

  Future<List<Student>> getAllStudents() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('students')
          .where('isActive', isEqualTo: true)
          .get();
      
      return snapshot.docs
          .map((doc) => Student.fromMap(doc.id, doc.data() as Map<String, dynamic>))
          .where((student) => student.regNumber.isNotEmpty)
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<Student?> getStudentByRegNumber(String regNumber) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('students')
          .where('regNumber', isEqualTo: regNumber.toUpperCase())
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        return Student.fromMap(snapshot.docs.first.id, snapshot.docs.first.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> markAttendance(AttendanceRecord record) async {
    try {
      bool alreadyMarked = await isAttendanceMarkedToday(record.studentId);
      
      if (alreadyMarked) {
        throw Exception('Attendance already marked for today');
      }
      
      await _firestore.collection('attendance').add(record.toMap());
    } catch (e) {
      throw Exception('Failed to mark attendance: $e');
    }
  }

  Future<bool> isAttendanceMarkedToday(String studentId) async {
    DateTime today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    DateTime tomorrow = today.add(const Duration(days: 1));
    
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('attendance')
          .where('studentId', isEqualTo: studentId)
          .where('date', isGreaterThanOrEqualTo: today)
          .where('date', isLessThan: tomorrow)
          .get();
      
      return snapshot.docs.isNotEmpty;
    } catch (e) {
      // Fallback to client-side filtering
      print('Server-side query failed, falling back to client-side filtering: $e');
      QuerySnapshot snapshot = await _firestore
          .collection('attendance')
          .where('studentId', isEqualTo: studentId)
          .get();
      
      for (var doc in snapshot.docs) {
        DateTime date = (doc.data() as Map<String, dynamic>)['date']?.toDate() ?? DateTime.now();
        if (date.year == today.year && date.month == today.month && date.day == today.day) {
          return true;
        }
      }
      return false;
    }
  }

  Future<List<AttendanceRecord>> getTodayAttendance() async {
    DateTime today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    DateTime tomorrow = today.add(const Duration(days: 1));
    
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('attendance')
          .where('date', isGreaterThanOrEqualTo: today)
          .where('date', isLessThan: tomorrow)
          .get();
      
      return snapshot.docs
          .map((doc) => AttendanceRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // Fallback to client-side filtering if server-side query fails
      print('Server-side query failed, falling back to client-side filtering: $e');
      QuerySnapshot snapshot = await _firestore.collection('attendance').get();
      
      List<AttendanceRecord> records = [];
      for (var doc in snapshot.docs) {
        AttendanceRecord record = AttendanceRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>);
        if (record.date.year == today.year && record.date.month == today.month && record.date.day == today.day) {
          records.add(record);
        }
      }
      return records;
    }
  }

  Future<Map<String, dynamic>> getTodayAttendanceSummary() async {
    List<AttendanceRecord> todayRecords = await getTodayAttendance();
    List<Student> allStudents = await getAllStudents();
    
    int present = todayRecords.length;
    int total = allStudents.length;
    int absent = total > present ? total - present : 0;
    double percentage = total > 0 ? (present / total) * 100 : 0;
    
    return {
      'present': present,
      'absent': absent,
      'total': total,
      'percentage': percentage,
    };
  }

  Future<List<AttendanceRecord>> getAttendanceByDate(DateTime date) async {
    DateTime startOfDay = DateTime(date.year, date.month, date.day);
    DateTime endOfDay = startOfDay.add(const Duration(days: 1));
    
    QuerySnapshot snapshot = await _firestore
        .collection('attendance')
        .where('date', isGreaterThanOrEqualTo: startOfDay)
        .where('date', isLessThan: endOfDay)
        .get();
    
    return snapshot.docs
        .map((doc) => AttendanceRecord.fromMap(doc.id, doc.data() as Map<String, dynamic>))
        .toList();
  }

  Future<List<Student>> getAbsentStudentsByDate(DateTime date) async {
    final allStudents = await getAllStudents();
    final attendanceRecords = await getAttendanceByDate(date);
    final presentIds = attendanceRecords.map((record) => record.studentId).toSet();

    return allStudents.where((student) => !presentIds.contains(student.id)).toList();
  }
}