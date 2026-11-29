import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/qr_service.dart';
import '../../models/student_model.dart';

class StudentQrScreen extends StatelessWidget {
  final Student student;

  const StudentQrScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final qrData = QrService.generateQrData(student.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student QR Code'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                student.name,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              Text(
                student.regNumber,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 200.0,
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: () {
                  Share.share(
                    'SLIATE Student QR Code for ${student.name} (${student.regNumber}):\n$qrData',
                  );
                },
                icon: const Icon(Icons.share),
                label: const Text('Share QR Data'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
