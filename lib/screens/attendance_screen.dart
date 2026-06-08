import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../services/face_recognition_service.dart';
import '../models/student_model.dart';
import 'camera_capture_screen.dart';

class AttendanceScreen extends StatefulWidget {
  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  File? _capturedImage;
  bool _isLoading = false;
  String _statusMessage = 'Take a photo to mark attendance';
  Color _statusColor = Colors.grey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRegisteredFaces();
    });
  }

  Future<void> _loadRegisteredFaces() async {
    try {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      final faceService = Provider.of<FaceRecognitionService>(context, listen: false);
      
      final students = await firestoreService.getAllStudents();
      final faceMap = <String, List<double>>{};

      for (var student in students) {
        if (student.faceFeatures.isNotEmpty) {
          faceMap[student.regNumber.toUpperCase()] = student.faceFeatures;
          print('Loaded face for: ${student.regNumber} with ${student.faceFeatures.length} features');
        }
      }

      faceService.loadRegisteredFaces(faceMap);
      print('Total registered faces: ${faceMap.length}');
    } catch (e) {
      print('Error loading faces: $e');
    }
  }

  Future<void> _takePhoto() async {
    final XFile? pickedFile = await Navigator.push<XFile?>(
      context,
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
    );

    if (pickedFile != null) {
      setState(() {
        _capturedImage = File(pickedFile.path);
        _statusMessage = 'Processing...';
        _statusColor = Colors.blue;
      });
      await _processAttendance();
    }
  }

  Future<void> _processAttendance() async {
    if (_capturedImage == null) return;

    setState(() => _isLoading = true);

    try {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      final faceService = Provider.of<FaceRecognitionService>(context, listen: false);

      _statusMessage = 'Recognizing face...';
      _statusColor = Colors.blue;
      setState(() {});

      // Try matching with multiple thresholds for better results
      final match = await faceService.matchFace(_capturedImage!, threshold: 0.35);

      if (match == null) {
        // Try with lower threshold as fallback
        final fallbackMatch = await faceService.matchFace(_capturedImage!, threshold: 0.25);
        
        if (fallbackMatch != null) {
          String regNumber = fallbackMatch['regNumber'];
          double confidence = fallbackMatch['confidence'];
          
          Student? student = await firestoreService.getStudentByRegNumber(regNumber);
          
          if (student != null) {
            bool alreadyMarked = await firestoreService.isAttendanceMarkedToday(student.id);
            
            if (alreadyMarked) {
              setState(() {
                _statusMessage = 'Attendance already marked for today!';
                _statusColor = Colors.orange;
                _isLoading = false;
              });
              return;
            }
            
            await firestoreService.markAttendance(
              firestoreService.createAttendanceRecord(student, confidence),
            );
            
            setState(() {
              _statusMessage = 'Attendance marked for ${student.name}! (Low confidence: ${(confidence * 100).toStringAsFixed(1)}%)';
              _statusColor = Colors.orange;
              _capturedImage = null;
              _isLoading = false;
            });

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Attendance marked for ${student.name}'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
            return;
          }
        }
        
        setState(() {
          _statusMessage = 'Face not recognized! Please register first or ensure good lighting.';
          _statusColor = Colors.red;
          _isLoading = false;
        });
        return;
      }

      String regNumber = match['regNumber'];
      double confidence = match['confidence'];

      Student? student = await firestoreService.getStudentByRegNumber(regNumber);

      if (student == null) {
        setState(() {
          _statusMessage = 'Student not found in database!';
          _statusColor = Colors.red;
          _isLoading = false;
        });
        return;
      }

      bool alreadyMarked = await firestoreService.isAttendanceMarkedToday(student.id);

      if (alreadyMarked) {
        setState(() {
          _statusMessage = 'Attendance already marked for today!';
          _statusColor = Colors.orange;
          _isLoading = false;
        });
        return;
      }

      await firestoreService.markAttendance(
        firestoreService.createAttendanceRecord(student, confidence),
      );

      setState(() {
        _statusMessage = 'Attendance marked successfully for ${student.name}! (Confidence: ${(confidence * 100).toStringAsFixed(1)}%)';
        _statusColor = Colors.green;
        _capturedImage = null;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Attendance marked for ${student.name}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: ${e.toString()}';
        _statusColor = Colors.red;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Attendance failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mark Attendance'), backgroundColor: Colors.green),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _statusColor, width: 2),
              ),
              child: _capturedImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(_capturedImage!, fit: BoxFit.cover),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt, size: 80, color: Colors.grey),
                          Text('No photo taken yet'),
                        ],
                      ),
                    ),
            ),
          ),
          Container(
            margin: EdgeInsets.all(16),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _statusColor),
            ),
            child: Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(24),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _takePhoto,
              icon: Icon(Icons.camera_alt, size: 32),
              label: Text(_isLoading ? 'PROCESSING...' : 'TAKE PHOTO'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                minimumSize: Size(double.infinity, 60),
                backgroundColor: Colors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }
}