import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../services/face_recognition_service.dart';
import '../models/student_model.dart';
import 'camera_capture_screen.dart';

class RegisterStudentScreen extends StatefulWidget {
  @override
  _RegisterStudentScreenState createState() => _RegisterStudentScreenState();
}

class _RegisterStudentScreenState extends State<RegisterStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _regNumberController = TextEditingController();

  File? _selectedImage;
  bool _isLoading = false;
  bool _faceRegistered = false;
  String? _errorMessage;
  List<double>? _registeredFaceFeatures;

  // Multiple face samples for better recognition
  final List<File> _capturedImages = [];
  final List<List<double>> _allFaceFeatures = [];
  static const int _requiredSamples = 3;

  @override
  void dispose() {
    _nameController.dispose();
    _regNumberController.dispose();
    super.dispose();
  }

  void _setSelectedImage({File? image}) {
    setState(() {
      _selectedImage = image;
      _faceRegistered = false;
      _registeredFaceFeatures = null;
      _capturedImages.clear();
      _allFaceFeatures.clear();
    });
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await Navigator.push<XFile?>(
      context,
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
    );
    if (pickedFile != null) {
      _setSelectedImage(image: File(pickedFile.path));
    }
  }

  /// Capture multiple face samples from different angles
  Future<void> _captureMultipleSamples() async {
    if (_selectedImage == null) {
      setState(() => _errorMessage = 'Please take a photo first');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final faceService =
          Provider.of<FaceRecognitionService>(context, listen: false);
      final regNumber = _regNumberController.text.trim().toUpperCase();

      // Clear previous samples
      _capturedImages.clear();
      _allFaceFeatures.clear();

      // Add first image
      _capturedImages.add(_selectedImage!);

      // Extract features from first image
      final firstFeatures =
          await faceService.extractFaceFeatures(_selectedImage!);
      if (firstFeatures != null) {
        _allFaceFeatures.add(firstFeatures);
      }

      // Show dialog to capture more samples
      await _showCaptureDialog(faceService, regNumber);

      if (_allFaceFeatures.length >= _requiredSamples) {
        // Average all features for a robust template
        _registeredFaceFeatures = _averageFeatures(_allFaceFeatures);
        _faceRegistered = true;

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Face registered with ${_allFaceFeatures.length} samples!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Use whatever we have if at least one sample was captured
        if (_allFaceFeatures.isNotEmpty) {
          _registeredFaceFeatures = _allFaceFeatures.first;
          _faceRegistered = true;

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    'Face registered with ${_allFaceFeatures.length} sample(s)'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        } else {
          throw Exception('Face not detected. Please take a clear photo.');
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _faceRegistered = false;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Average multiple face feature vectors for robust recognition
  List<double> _averageFeatures(List<List<double>> allFeatures) {
    if (allFeatures.isEmpty) return [];
    if (allFeatures.length == 1) return allFeatures.first;

    int featureLength = allFeatures.first.length;
    List<double> averaged = List.filled(featureLength, 0.0);

    for (var features in allFeatures) {
      for (int i = 0; i < featureLength && i < features.length; i++) {
        averaged[i] += features[i];
      }
    }

    for (int i = 0; i < featureLength; i++) {
      averaged[i] /= allFeatures.length;
    }

    return averaged;
  }

  Future<void> _showCaptureDialog(
      FaceRecognitionService faceService, String regNumber) async {
    int samplesNeeded = _requiredSamples - _capturedImages.length;

    if (samplesNeeded <= 0) return;

    // Show instructions dialog
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Capture More Samples'),
        content: Text(
          'For better recognition, please capture $samplesNeeded more photo(s) from slightly different angles (left, right, center).\n\n'
          'This helps the system recognize your face even with small changes in position or lighting.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Use Current'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Capture More'),
          ),
        ],
      ),
    );

    if (proceed == true) {
      for (int i = 0; i < samplesNeeded; i++) {
        final XFile? pickedFile = await Navigator.push<XFile?>(
          context,
          MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
        );

        if (pickedFile != null) {
          final file = File(pickedFile.path);
          final features = await faceService.extractFaceFeatures(file);

          if (features != null) {
            _capturedImages.add(file);
            _allFaceFeatures.add(features);

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      'Sample ${_capturedImages.length}/$_requiredSamples captured'),
                  backgroundColor: Colors.blue,
                  duration: Duration(seconds: 1),
                ),
              );
            }
          }
        }
      }
    }
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_faceRegistered) {
      setState(() => _errorMessage = 'Please register face first');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);

      Student student = Student(
        id: '',
        name: _nameController.text.trim(),
        regNumber: _regNumberController.text.trim().toUpperCase(),
        course: 'HNDIT',
        faceImageBase64: _selectedImage != null
            ? base64Encode(await _selectedImage!.readAsBytes())
            : '',
        faceFeatures: _registeredFaceFeatures ?? [],
        registeredAt: DateTime.now(),
        isActive: true,
      );

      await firestoreService.addStudent(student);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Student registered successfully!'),
              backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Register Student')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.blue, width: 2),
                      ),
                      child: _selectedImage != null
                          ? ClipOval(
                              child: Image.file(_selectedImage!,
                                  fit: BoxFit.cover))
                          : Icon(Icons.camera_alt,
                              size: 50, color: Colors.grey),
                    ),
                    SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: Icon(Icons.camera),
                      label: Text('Take Photo'),
                    ),
                    if (_selectedImage != null && !_faceRegistered)
                      Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: ElevatedButton.icon(
                          onPressed:
                              _isLoading ? null : _captureMultipleSamples,
                          icon: Icon(Icons.face),
                          label: Text('Register Face (Multi-Sample)'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green),
                        ),
                      ),
                    if (_faceRegistered)
                      Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Chip(
                          label: Text(
                              'Face Registered ✓ (${_allFaceFeatures.length} samples)'),
                          backgroundColor: Colors.green.shade100,
                        ),
                      ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: Colors.red.shade700),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter name' : null,
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _regNumberController,
                decoration: InputDecoration(
                  labelText: 'Registration Number (e.g., SAM001)',
                  border: OutlineInputBorder(),
                  helperText: 'Format: XXX000',
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter registration number'
                    : null,
              ),
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveStudent,
                  child: _isLoading
                      ? CircularProgressIndicator()
                      : Text('Save Student'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
