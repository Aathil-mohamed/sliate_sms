import 'dart:convert';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/face_recognition_service.dart';
import '../models/student_model.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import 'camera_capture_screen.dart';

class RegisterStudentScreen extends StatefulWidget {
  const RegisterStudentScreen({super.key});

  @override
  State<RegisterStudentScreen> createState() => _RegisterStudentScreenState();
}

class _RegisterStudentScreenState extends State<RegisterStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _nameController = TextEditingController();
  final _regNumberController = TextEditingController();
  final _nicController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _parentController = TextEditingController();
  final _emergencyController = TextEditingController();
  final _batchController = TextEditingController();

  DateTime? _selectedDob;
  DateTime? _selectedJoinDate;
  String _selectedGender = 'Male';
  String? _selectedDept;
  String _selectedStatus = 'Active';
  String _selectedStudyMode = 'Full-Time';

  XFile? _selectedImage;
  Uint8List? _imageBytes; // Cached bytes — avoids re-read on every rebuild
  bool _isLoading = false;
  bool _faceRegistered = false;
  String? _errorMessage;
  List<double>? _registeredFaceFeatures;

  // Multiple face samples
  final List<XFile> _capturedImages = [];
  final List<List<double>> _allFaceFeatures = [];
  static const int _requiredSamples = 3;

  @override
  void initState() {
    super.initState();
    // Pre-populate dept if current user is department admin
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthService>(context, listen: false);
      if (auth.currentDepartment != null) {
        setState(() {
          _selectedDept = auth.currentDepartment;
        });
      } else {
        setState(() {
          _selectedDept = AppDepartment.hndIT.displayName;
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _regNumberController.dispose();
    _nicController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _parentController.dispose();
    _emergencyController.dispose();
    _batchController.dispose();
    super.dispose();
  }

  void _setSelectedImage({XFile? image}) {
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
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageBytes = bytes;
      });
      _setSelectedImage(image: pickedFile);
    }
  }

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
      final faceService = Provider.of<FaceRecognitionService>(context, listen: false);
      final regNumber = _regNumberController.text.trim().toUpperCase();

      _capturedImages.clear();
      _allFaceFeatures.clear();
      _capturedImages.add(_selectedImage!);

      final firstFeatures = await faceService.extractFaceFeatures(_selectedImage!);
      if (firstFeatures != null) {
        _allFaceFeatures.add(firstFeatures);
      }

      if (!kIsWeb) {
        await _showCaptureDialog(faceService, regNumber);
      }

      if (_allFaceFeatures.length >= _requiredSamples) {
        _registeredFaceFeatures = _averageFeatures(_allFaceFeatures);
        _faceRegistered = true;

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Face registered with ${_allFaceFeatures.length} samples!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (_allFaceFeatures.isNotEmpty) {
          _registeredFaceFeatures = _allFaceFeatures.first;
          _faceRegistered = true;

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Face registered with ${_allFaceFeatures.length} sample(s)'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        } else {
          if (kIsWeb) {
            final webFeatures = await faceService.registerFace(
                _regNumberController.text.trim().toUpperCase(), _selectedImage!);
            if (webFeatures != null) {
              _registeredFaceFeatures = webFeatures;
              _faceRegistered = true;
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Face registered (web simulation mode)'),
                    backgroundColor: Colors.blue,
                  ),
                );
              }
            } else {
              throw Exception('Failed to register face on web');
            }
          } else {
            throw Exception('Face not detected. Please take a clear photo.');
          }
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

  Future<void> _showCaptureDialog(FaceRecognitionService faceService, String regNumber) async {
    int samplesNeeded = _requiredSamples - _capturedImages.length;
    if (samplesNeeded <= 0) return;

    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Capture More Samples'),
        content: Text(
          'Please capture $samplesNeeded more photo(s) from different angles (left, right, center) for better accuracy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Use Current Only'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Capture More'),
          ),
        ],
      ),
    );

    if (proceed == true) {
      for (int i = 0; i < samplesNeeded; i++) {
        if (!mounted) return;
        final XFile? pickedFile = await Navigator.push<XFile?>(
          context,
          MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
        );

        if (pickedFile != null) {
          final features = await faceService.extractFaceFeatures(pickedFile);
          if (features != null) {
            _capturedImages.add(pickedFile);
            _allFaceFeatures.add(features);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Sample ${_capturedImages.length}/$_requiredSamples captured'),
                  backgroundColor: Colors.blue,
                  duration: const Duration(seconds: 1),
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
    if (_selectedJoinDate == null) {
      setState(() => _errorMessage = 'Please select Course Join Date');
      return;
    }
    if (!_faceRegistered) {
      setState(() => _errorMessage = 'Please register face first');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);

      // QA Verification: Guard against duplicate registration numbers
      final regNumber = _regNumberController.text.trim().toUpperCase();
      final existingStudent = await firestoreService.getStudentByRegNumber(regNumber);
      if (existingStudent != null) {
        setState(() {
          _errorMessage = 'Student with Registration No. "$regNumber" is already registered!';
          _isLoading = false;
        });
        return;
      }

      String faceImageBase64 = '';
      if (_selectedImage != null) {
        final bytes = await _selectedImage!.readAsBytes();
        try {
          // Zero-cost on-device compression: shrinks 3MB photos to ~15KB to protect Firestore Free Tier
          final original = img.decodeImage(bytes);
          if (original != null) {
            final oriented = img.bakeOrientation(original);
            final resized = img.copyResize(oriented, width: 220, height: 220);
            final compressedBytes = img.encodeJpg(resized, quality: 65);
            faceImageBase64 = base64Encode(compressedBytes);
          } else {
            faceImageBase64 = base64Encode(bytes);
          }
        } catch (_) {
          faceImageBase64 = base64Encode(bytes);
        }
      }

      final computedBatch = _selectedJoinDate!.year.toString();
      final progCode = (_selectedDept ?? 'HND IT').replaceAll(' ', '').toUpperCase();
      final isHnda = progCode.contains('A') || progCode.contains('ACCOUNT');
      
      final now = DateTime.now();
      int elapsedMonths = (now.year - _selectedJoinDate!.year) * 12 + (now.month - _selectedJoinDate!.month);
      if (now.day < _selectedJoinDate!.day) elapsedMonths--;
      if (elapsedMonths < 0) elapsedMonths = 0;

      final int maxSemesters = isHnda ? 8 : 4;
      final int maxAcademicMonths = maxSemesters * 6;

      int initialSem;
      int initialYear;
      String initialAcadStatus = 'Semester in Progress';
      bool isTrainEligible = false;

      if (elapsedMonths >= maxAcademicMonths) {
        initialSem = maxSemesters;
        initialYear = isHnda ? 4 : 2;
        initialAcadStatus = 'Training Eligible';
        isTrainEligible = true;
      } else {
        initialSem = (elapsedMonths ~/ 6) + 1;
        if (initialSem > maxSemesters) initialSem = maxSemesters;
        initialYear = ((initialSem - 1) ~/ 2) + 1;
      }

      String computedAcademicYear;
      switch (initialYear) {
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
          computedAcademicYear = 'First Year';
      }
      if (isTrainEligible) {
        computedAcademicYear = isHnda ? 'Fourth Year' : 'Second Year';
      }

      Student student = Student(
        id: '',
        name: _nameController.text.trim(),
        regNumber: _regNumberController.text.trim().toUpperCase(),
        course: _selectedDept ?? 'HND IT',
        faceImageBase64: faceImageBase64,
        faceFeatures: _registeredFaceFeatures ?? [],
        registeredAt: DateTime.now(),
        isActive: _selectedStatus == 'Active',
        nicNumber: _nicController.text.trim().isEmpty ? null : _nicController.text.trim(),
        dateOfBirth: _selectedDob,
        gender: _selectedGender,
        phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
        parentName: _parentController.text.trim().isEmpty ? null : _parentController.text.trim(),
        emergencyContact: _emergencyController.text.trim().isEmpty ? null : _emergencyController.text.trim(),
        department: _selectedDept,
        academicYear: computedAcademicYear,
        batch: computedBatch,
        admissionDate: _selectedJoinDate,
        status: _selectedStatus,
        programmeCode: (_selectedDept ?? 'HND IT').replaceAll(' ', ''),
        studyMode: _selectedStudyMode,
        currentSemesterNumber: initialSem,
        currentYearNumber: initialYear,
        academicStatus: initialAcadStatus,
        isTrainingEligible: isTrainEligible,
        isTrainingCompleted: false,
        isProgrammeCompleted: false,
      );

      await firestoreService.addStudent(student);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Student registered successfully!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildPhotoPreview() {
    if (_selectedImage == null) {
      return const Icon(Icons.camera_alt, size: 50, color: Colors.grey);
    }
    if (_imageBytes != null) {
      return ClipOval(child: Image.memory(_imageBytes!, fit: BoxFit.cover));
    }
    if (kIsWeb) {
      return ClipOval(
        child: Image.network(_selectedImage!.path, fit: BoxFit.cover),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final isSuper = auth.isSuperAdmin;

    return Scaffold(
      appBar: AppBar(title: const Text('Register Student')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo and Face Registration Section
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        shape: BoxShape.circle,
                        border: Border.all(color: SlateTheme.primaryDeepIndigo, width: 2.5),
                      ),
                      child: _buildPhotoPreview(),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.camera),
                      label: const Text('Take Profile Photo'),
                    ),
                    if (_selectedImage != null && !_faceRegistered)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _captureMultipleSamples,
                          icon: const Icon(Icons.face),
                          label: const Text('Extract & Register Face'),
                          style: ElevatedButton.styleFrom(backgroundColor: SlateTheme.success),
                        ),
                      ),
                    if (_faceRegistered)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Chip(
                          label: Text('Face Data Captured ✓'),
                          backgroundColor: SlateTheme.successLight,
                        ),
                      ),
                  ],
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(8)),
                  child: Text(_errorMessage!, style: TextStyle(color: Colors.red.shade700), textAlign: TextAlign.center),
                ),
              ],

              const SizedBox(height: 24),
              const Text('Personal Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo)),
              const Divider(),
              const SizedBox(height: 12),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person)),
                validator: (value) => value == null || value.isEmpty ? 'Enter full name' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _nicController,
                decoration: const InputDecoration(labelText: 'NIC Number', prefixIcon: Icon(Icons.credit_card)),
                validator: (value) => value == null || value.isEmpty ? 'Enter NIC number' : null,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().subtract(const Duration(days: 6570)),
                          firstDate: DateTime(1980),
                          lastDate: DateTime.now(),
                        );
                        if (date != null) {
                          setState(() => _selectedDob = date);
                        }
                      },
                      icon: const Icon(Icons.cake),
                      label: Text(_selectedDob == null
                          ? 'Select DOB'
                          : DateFormat('yyyy-MM-dd').format(_selectedDob!)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedGender,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: GenderOptions.all.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                      onChanged: (val) => setState(() => _selectedGender = val!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone)),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email)),
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  if (val != null && val.trim().isNotEmpty) {
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val.trim())) {
                      return 'Please enter a valid email';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Address', prefixIcon: Icon(Icons.home)),
                maxLines: 2,
              ),

              const SizedBox(height: 24),
              const Text('Academic Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo)),
              const Divider(),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _regNumberController,
                      decoration: const InputDecoration(labelText: 'Registration Number', prefixIcon: Icon(Icons.numbers)),
                      validator: (value) => value == null || value.isEmpty ? 'Enter reg number' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedJoinDate ?? DateTime.now(),
                          firstDate: DateTime(2010),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _selectedJoinDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Course Join Date', prefixIcon: Icon(Icons.calendar_today)),
                        child: Text(_selectedJoinDate != null ? DateFormat('yyyy-MM-dd').format(_selectedJoinDate!) : 'Select Date'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedDept,
                      decoration: const InputDecoration(labelText: 'Department'),
                      items: AppDepartment.allNames
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: isSuper ? (val) => setState(() => _selectedDept = val) : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedStatus,
                      decoration: const InputDecoration(labelText: 'Student Status'),
                      items: StudentStatus.allNames
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedStatus = val!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _selectedStudyMode,
                decoration: const InputDecoration(labelText: 'Study Mode (Attendance Stream)'),
                items: const [
                  DropdownMenuItem(value: 'Full-Time', child: Text('Full-Time (Regular Weekday)')),
                  DropdownMenuItem(value: 'Part-Time', child: Text('Part-Time (Weekend / Evening)')),
                ],
                onChanged: (val) => setState(() => _selectedStudyMode = val!),
              ),

              const SizedBox(height: 24),
              const Text('Emergency Contact', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo)),
              const Divider(),
              const SizedBox(height: 12),

              TextFormField(
                controller: _parentController,
                decoration: const InputDecoration(labelText: 'Guardian/Parent Name', prefixIcon: Icon(Icons.family_restroom)),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _emergencyController,
                decoration: const InputDecoration(labelText: 'Emergency Phone Number', prefixIcon: Icon(Icons.contact_phone)),
                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveStudent,
                  child: _isLoading ? const CircularProgressIndicator() : const Text('Save Student Record'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
