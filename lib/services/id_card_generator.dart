import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/student_model.dart';
import 'qr_service.dart';

class IdCardGenerator {
  static const PdfPageFormat cr80Portrait = PdfPageFormat(
    53.98 * PdfPageFormat.mm,
    85.6 * PdfPageFormat.mm,
    marginAll: 0.0,
  );

  static const PdfColor _indigo      = PdfColor.fromInt(0xFF2D2680);
  static const PdfColor _indigoDark  = PdfColor.fromInt(0xFF1A165C);
  static const PdfColor _indigoDecor = PdfColor.fromInt(0xFF3D35A0);
  static const PdfColor _mint        = PdfColor.fromInt(0xFFA8D8D2);
  static const PdfColor _white       = PdfColors.white;

  static pw.MemoryImage? _cachedLogo;

  static Future<pw.MemoryImage?> _loadLogo() async {
    if (_cachedLogo != null) return _cachedLogo;
    for (final path in [
      'assets/images/sliate_logo.png',
      'assets/images/logo.jpg',
      'assets/images/App logo.jpeg',
      'assets/images/logo.png',
    ]) {
      try {
        final byteData = await rootBundle.load(path);
        _cachedLogo = pw.MemoryImage(byteData.buffer.asUint8List());
        return _cachedLogo;
      } catch (_) {}
    }
    return null;
  }

  static pw.Widget _buildFront(
      Student student, pw.MemoryImage? logo, pw.MemoryImage? photo) {
    const double cardW = 53.98 * PdfPageFormat.mm;
    const double cardH = 85.6 * PdfPageFormat.mm;
    const double headerH = cardH * 0.42;
    const double photoD = 60.0;
    const double photoTopOffset = headerH - (photoD / 2);
    const double logoD = 38.0;
    const double footerH = 36.0;

    return pw.Stack(
      children: [
        pw.Container(width: cardW, height: cardH, color: _mint),

        pw.Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: pw.Container(
            width: cardW,
            height: headerH,
            decoration: const pw.BoxDecoration(
              gradient: pw.LinearGradient(
                begin: pw.Alignment.topLeft,
                end: pw.Alignment.bottomRight,
                colors: [_indigo, _indigoDark],
              ),
            ),
          ),
        ),

        pw.Positioned(
          top: -22,
          left: -22,
          child: pw.Container(
            width: 88,
            height: 88,
            decoration: const pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _indigoDecor,
            ),
          ),
        ),
        pw.Positioned(
          top: 8,
          left: 8,
          child: pw.Container(
            width: 58,
            height: 58,
            decoration: const pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _indigo,
            ),
          ),
        ),
        pw.Positioned(
          top: -12,
          right: -16,
          child: pw.Container(
            width: 68,
            height: 68,
            decoration: const pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _indigoDecor,
            ),
          ),
        ),
        pw.Positioned(
          top: 28,
          right: 8,
          child: pw.Container(
            width: 44,
            height: 44,
            decoration: const pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _indigo,
            ),
          ),
        ),
        pw.Positioned(
          top: headerH - 36,
          left: cardW / 2 - 18,
          child: pw.Container(
            width: 52,
            height: 52,
            decoration: const pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _indigoDecor,
            ),
          ),
        ),

        pw.Positioned(
          top: 8,
          left: 8,
          child: pw.Container(
            width: logoD,
            height: logoD,
            decoration: pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _white,
              border: pw.Border.all(color: _white, width: 2.5),
            ),
            child: logo != null
                ? pw.ClipOval(
                    child: pw.Image(logo,
                        fit: pw.BoxFit.cover, width: logoD, height: logoD),
                  )
                : pw.Center(
                    child: pw.Text(
                      'S',
                      style: pw.TextStyle(
                        color: _indigo,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
          ),
        ),

        pw.Positioned(
          top: 10,
          left: logoD + 14,
          right: 8,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'SLIATE',
                style: pw.TextStyle(
                  color: _white,
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: _white, width: 0.6),
                  borderRadius: pw.BorderRadius.circular(2),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'ADVANCED TECHNOLOGICAL',
                      style: const pw.TextStyle(color: _white, fontSize: 4.5),
                    ),
                    pw.Text(
                      'INSTITUTE - SAMANTHURAI',
                      style: const pw.TextStyle(color: _white, fontSize: 4.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        pw.Positioned(
          top: photoTopOffset,
          left: (cardW - photoD) / 2,
          child: pw.Container(
            width: photoD,
            height: photoD,
            decoration: pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: PdfColors.grey300,
              border: pw.Border.all(color: _white, width: 3),
            ),
            child: photo != null
                ? pw.ClipOval(
                    child: pw.Image(photo,
                        fit: pw.BoxFit.cover, width: photoD, height: photoD),
                  )
                : pw.Center(
                    child: pw.Text(
                      student.initials,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ),
          ),
        ),

        pw.Positioned(
          top: photoTopOffset + photoD + 8,
          left: 0,
          right: 0,
          bottom: footerH,
          child: pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 14),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              mainAxisAlignment: pw.MainAxisAlignment.start,
              children: [
                pw.Text(
                  student.name,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: _indigo,
                  ),
                  textAlign: pw.TextAlign.center,
                  maxLines: 2,
                  overflow: pw.TextOverflow.clip,
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Student',
                  style: pw.TextStyle(
                    fontSize: 7.5,
                    color: _indigoDark,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
                pw.SizedBox(height: 7),
                pw.Container(height: 0.7, color: _indigo),
                pw.SizedBox(height: 7),
                pw.Text(
                  student.displayDepartment,
                  style: const pw.TextStyle(fontSize: 7.5, color: _indigoDark),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  student.displayAcademicYear,
                  style: const pw.TextStyle(fontSize: 7, color: _indigoDark),
                ),
                if (student.batch != null) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    student.batch!,
                    style: const pw.TextStyle(fontSize: 6.5, color: _indigoDark),
                  ),
                ],
                pw.SizedBox(height: 6),
                pw.RichText(
                  text: pw.TextSpan(
                    children: [
                      const pw.TextSpan(
                        text: 'Student ID: ',
                        style: pw.TextStyle(fontSize: 7.5, color: _indigoDark),
                      ),
                      pw.TextSpan(
                        text: student.regNumber,
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: _indigo,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        pw.Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: pw.Container(
            height: footerH,
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _indigo, width: 0.8),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(height: 12, width: 54),
                    pw.Container(width: 56, height: 0.7, color: _indigo),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Assistant Registrar',
                      style: pw.TextStyle(
                        fontSize: 4.5,
                        fontWeight: pw.FontWeight.bold,
                        color: _indigoDark,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(height: 12, width: 54),
                    pw.Container(width: 56, height: 0.7, color: _indigo),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Director',
                      style: pw.TextStyle(
                        fontSize: 4.5,
                        fontWeight: pw.FontWeight.bold,
                        color: _indigoDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        pw.Positioned.fill(
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _indigo, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildBack(Student student) {
    final qrData = QrService.generateQrData(student.id);
    const double cardW = 53.98 * PdfPageFormat.mm;
    const double cardH = 85.6 * PdfPageFormat.mm;
    const double footerH = cardH * 0.18;

    return pw.Stack(
      children: [
        pw.Container(width: cardW, height: cardH, color: _mint),

        pw.Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: pw.Container(
            height: footerH,
            color: _indigo,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Center(
              child: pw.Text(
                'This card must be presented for institute entry,\n'
                'library access and events. If lost, report\n'
                'immediately to the administration office.',
                style: const pw.TextStyle(color: _white, fontSize: 5.5),
                textAlign: pw.TextAlign.center,
              ),
            ),
          ),
        ),

        pw.Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: footerH,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  color: _white,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: qrData,
                  width: 78,
                  height: 78,
                  color: _indigo,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                student.name,
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _indigo,
                ),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                student.regNumber,
                style: const pw.TextStyle(fontSize: 6.5, color: _indigoDark),
              ),
              pw.SizedBox(height: 14),
              pw.Container(width: cardW * 0.7, height: 0.6, color: _indigo),
              pw.SizedBox(height: 10),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 14),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    _backInfoRow('Email:', 'atisamanthurai@sliate.ac.lk'),
                    pw.SizedBox(height: 4),
                    _backInfoRow('Phone:', '067-2261304'),
                    pw.SizedBox(height: 4),
                    _backInfoRow('Address:', 'ATI Avenue, Samanthurai'),
                  ],
                ),
              ),
              pw.Spacer(),
            ],
          ),
        ),

        pw.Positioned.fill(
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _indigo, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _backInfoRow(String label, String value) {
    return pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(
            text: ' ',
            style: pw.TextStyle(
              fontSize: 6,
              fontWeight: pw.FontWeight.bold,
              color: _indigo,
            ),
          ),
          pw.TextSpan(
            text: value,
            style: const pw.TextStyle(fontSize: 6, color: _indigoDark),
          ),
        ],
      ),
      textAlign: pw.TextAlign.center,
    );
  }

  static Future<void> printIdCard(Student student) async {
    final logo = await _loadLogo();
    pw.MemoryImage? photo;
    if (student.faceImageBase64.isNotEmpty) {
      try {
        photo = pw.MemoryImage(
            base64Decode(student.faceImageBase64.split(',').last));
      } catch (_) {}
    }

    final pdf = pw.Document();
    pdf.addPage(
        pw.Page(pageFormat: cr80Portrait, build: (_) => _buildFront(student, logo, photo)));
    pdf.addPage(
        pw.Page(pageFormat: cr80Portrait, build: (_) => _buildBack(student)));

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'ID_Card_',
    );
  }

  static Future<void> printBatchIdCards(List<Student> students) async {
    if (students.isEmpty) return;

    final logo = await _loadLogo();
    final pdf = pw.Document();

    for (final student in students) {
      pw.MemoryImage? photo;
      if (student.faceImageBase64.isNotEmpty) {
        try {
          photo = pw.MemoryImage(
              base64Decode(student.faceImageBase64.split(',').last));
        } catch (_) {}
      }
      pdf.addPage(
          pw.Page(pageFormat: cr80Portrait, build: (_) => _buildFront(student, logo, photo)));
      pdf.addPage(
          pw.Page(pageFormat: cr80Portrait, build: (_) => _buildBack(student)));
    }

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'ID_Cards_Batch_${students.length}_students',
    );
  }
}
