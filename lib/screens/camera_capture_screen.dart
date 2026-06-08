import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  static List<CameraDescription>? _cachedCameras;

  CameraController? _controller;
  bool _isInitializing = true;
  bool _isSwitchingCamera = false;
  bool _isTakingPicture = false;
  String? _error;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<List<CameraDescription>> _loadAvailableCameras() async {
    if (_cachedCameras != null) return _cachedCameras!;
    _cachedCameras = await availableCameras();
    return _cachedCameras!;
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await _loadAvailableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _error = 'No camera found on this device.';
          _isInitializing = false;
        });
        return;
      }

      _selectedCameraIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back);
      if (_selectedCameraIndex < 0) {
        _selectedCameraIndex = 0;
      }

      await _setupCameraController(_selectedCameraIndex);
    } catch (e) {
      setState(() {
        _error = 'Camera error: $e';
        _isInitializing = false;
      });
    }
  }

  Future<void> _setupCameraController(int cameraIndex) async {
    if (cameraIndex >= _cameras.length) return;

    final oldController = _controller;

    // 1. Immediately set the active controller to null and trigger a UI rebuild.
    // This stops the CameraPreview widget from referencing the old controller and frees up the UI texture.
    setState(() {
      _controller = null;
      _selectedCameraIndex = cameraIndex;
    });

    // 2. Fully dispose of the old controller to release hardware resource locks.
    // This prevents Android/iOS OS resource contention when initializing the new camera.
    if (oldController != null) {
      await oldController.dispose();
    }

    // 3. Create the new controller.
    // We use ResolutionPreset.medium (720p) which initializes much faster, takes pictures
    // quickly, uses less memory, and fits perfectly with ML Kit's face detection input requirements.
    final newController = CameraController(
      _cameras[cameraIndex],
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      // 4. Initialize the new controller sequentially.
      await newController.initialize();

      if (!mounted) {
        await newController.dispose();
        return;
      }

      setState(() {
        _controller = newController;
        _isInitializing = false;
        _isSwitchingCamera = false;
        _error = null;
      });
    } catch (e) {
      await newController.dispose();
      if (!mounted) return;
      setState(() {
        _error = 'Failed to initialize camera: $e';
        _isInitializing = false;
        _isSwitchingCamera = false;
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length <= 1) return;

    setState(() {
      _isSwitchingCamera = true;
    });

    // Get the opposite camera type
    final currentLensDirection = _cameras[_selectedCameraIndex].lensDirection;
    int nextIndex;

    if (currentLensDirection == CameraLensDirection.front) {
      // If on front, switch to back
      nextIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back);
      if (nextIndex < 0) nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    } else {
      // If on back, switch to front
      nextIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front);
      if (nextIndex < 0) nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    }

    await _setupCameraController(nextIndex);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    setState(() {
      _isTakingPicture = true;
    });

    try {
      final photo = await _controller!.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(photo);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to capture photo: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTakingPicture = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capture Photo'),
        actions: _cameras.length > 1
            ? [
                IconButton(
                  icon: _isSwitchingCamera
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.switch_camera),
                  onPressed:
                      _isInitializing || _isTakingPicture || _isSwitchingCamera
                          ? null
                          : _switchCamera,
                  tooltip: 'Switch Camera',
                ),
              ]
            : null,
      ),
      body: _isInitializing
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : Stack(
                  children: [
                    Positioned.fill(
                      child: _controller != null &&
                              _controller!.value.isInitialized
                          ? CameraPreview(_controller!)
                          : const Center(child: Text('Camera not available')),
                    ),
                    if (_isSwitchingCamera)
                      Positioned.fill(
                        child: Container(
                          color: Colors.black,
                          child:
                              const Center(child: CircularProgressIndicator()),
                        ),
                      ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        color: Colors.black54,
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _cameras.isNotEmpty &&
                                      _selectedCameraIndex < _cameras.length
                                  ? '${_cameras[_selectedCameraIndex].lensDirection == CameraLensDirection.front ? 'Front' : 'Back'} Camera'
                                  : 'Camera',
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: _isTakingPicture || _isSwitchingCamera
                                  ? null
                                  : _takePicture,
                              icon: const Icon(Icons.camera_alt),
                              label: Text(_isTakingPicture
                                  ? 'Capturing...'
                                  : 'Capture'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(56),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
