import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/student_model.dart';
import 'qr_service.dart';

class IdCardGenerator {
  // CR80 Standard Card Dimensions: 53.98mm x 85.6mm (approx 153pt x 242.6pt)
  static const PdfPageFormat cr80Portrait = PdfPageFormat(
    53.98 * PdfPageFormat.mm,
    85.6 * PdfPageFormat.mm,
    marginAll: 0.0,
  );

  // Institutional Brand Colors matching official SLIATE crest
  static const PdfColor _primaryNavy = PdfColor.fromInt(0xFF1B1464);
  static const PdfColor _darkNavy    = PdfColor.fromInt(0xFF0F0C29);
  static const PdfColor _accentGold   = PdfColor.fromInt(0xFFF5A623);
  static const PdfColor _cardBg       = PdfColors.white;
  static const PdfColor _pillBg       = PdfColor.fromInt(0xFFF0F2F8);
  static const PdfColor _textDark     = PdfColor.fromInt(0xFF1A1A2E);
  static const PdfColor _textMuted    = PdfColor.fromInt(0xFF555566);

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

  // ══════════════════════════════════════════════════════════════════════════
  // FRONT SIDE
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget _buildFront(
      Student student, pw.MemoryImage? logo, pw.MemoryImage? photo) {
    const double cardW = 53.98 * PdfPageFormat.mm;
    const double cardH = 85.6 * PdfPageFormat.mm;
    const double headerH = 70.0;
    const double photoD = 54.0;
    const double photoTop = headerH - (photoD / 2); // 43.0

    return pw.Container(
      width: cardW,
      height: cardH,
      color: _cardBg,
      child: pw.Stack(
        children: [
          // ── Header Ribbon ─────────────────────────────────────────────────
          pw.Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: pw.Container(
              height: headerH,
              padding: const pw.EdgeInsets.fromLTRB(8, 8, 8, 14),
              decoration: const pw.BoxDecoration(
                gradient: pw.LinearGradient(
                  begin: pw.Alignment.topLeft,
                  end: pw.Alignment.bottomRight,
                  colors: [_primaryNavy, _darkNavy],
                ),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // Official Logo Emblem
                  pw.Container(
                    width: 32,
                    height: 32,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      color: PdfColors.white,
                      border: pw.Border.all(color: _accentGold, width: 1.2),
                    ),
                    child: logo != null
                        ? pw.ClipOval(child: pw.Image(logo, fit: pw.BoxFit.cover))
                        : pw.Center(
                            child: pw.Text('S',
                                style: pw.TextStyle(
                                    color: _primaryNavy,
                                    fontSize: 14,
                                    fontWeight: pw.FontWeight.bold)),
                          ),
                  ),
                  pw.SizedBox(width: 6),
                  // Institute Title
                  pw.Expanded(
                    child: pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'SLIATE',
                          style: pw.TextStyle(
                            color: _accentGold,
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        pw.Text(
                          'ATI - SAMANTHURAI',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 5.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'STUDENT IDENTITY CARD',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 4.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Gold Accent Pinstripe ─────────────────────────────────────────
          pw.Positioned(
            top: headerH,
            left: 0,
            right: 0,
            child: pw.Container(height: 2.2, color: _accentGold),
          ),

          // ── Centered Student Photo ────────────────────────────────────────
          pw.Positioned(
            top: photoTop,
            left: (cardW - photoD) / 2,
            child: pw.Container(
              width: photoD,
              height: photoD,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                color: PdfColors.white,
                border: pw.Border.all(color: _accentGold, width: 2.2),
              ),
              child: pw.ClipOval(
                child: photo != null
                    ? pw.Image(photo, fit: pw.BoxFit.cover, width: photoD, height: photoD)
                    : pw.Center(
                        child: pw.Text(
                          student.name.isNotEmpty ? student.name[0] : 'S',
                          style: pw.TextStyle(
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                            color: _primaryNavy,
                          ),
                        ),
                      ),
              ),
            ),
          ),

          // ── Student Details Body ──────────────────────────────────────────
          pw.Positioned(
            top: photoTop + photoD + 6,
            left: 8,
            right: 8,
            bottom: 30, // Space reserved for signatures
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // Student Name
                pw.Text(
                  student.name.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _primaryNavy,
                  ),
                  textAlign: pw.TextAlign.center,
                  maxLines: 2,
                ),
                pw.SizedBox(height: 4),

                // Reg Number Pill Badge
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: pw.BoxDecoration(
                    color: _pillBg,
                    borderRadius: pw.BorderRadius.circular(10),
                    border: pw.Border.all(color: _primaryNavy.flatten(background: PdfColors.white), width: 0.5),
                  ),
                  child: pw.Text(
                    student.regNumber,
                    style: pw.TextStyle(
                      fontSize: 7.5,
                      fontWeight: pw.FontWeight.bold,
                      color: _primaryNavy,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                pw.SizedBox(height: 5),

                // Department
                pw.Text(
                  student.displayDepartment,
                  style: pw.TextStyle(
                    fontSize: 6.8,
                    fontWeight: pw.FontWeight.bold,
                    color: _textDark,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 2),

                // Academic Year & Batch
                pw.Text(
                  '${student.displayAcademicYear} • Batch ${student.displayBatch}',
                  style: const pw.TextStyle(fontSize: 6.0, color: _textMuted),
                ),
                pw.SizedBox(height: 2),

                // NIC (if available)
                if (student.nicNumber != null && student.nicNumber!.isNotEmpty)
                  pw.Text(
                    'NIC: ${student.nicNumber}',
                    style: const pw.TextStyle(fontSize: 5.5, color: _textMuted),
                  ),
              ],
            ),
          ),

          // ── Signature Footer ──────────────────────────────────────────────
          pw.Positioned(
            bottom: 6,
            left: 10,
            right: 10,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(width: 48, height: 0.6, color: _primaryNavy),
                    pw.SizedBox(height: 2),
                    pw.Text('Student Signature',
                        style: const pw.TextStyle(fontSize: 4.2, color: _textMuted)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(width: 48, height: 0.6, color: _primaryNavy),
                    pw.SizedBox(height: 2),
                    pw.Text('Director / Registrar',
                        style: pw.TextStyle(
                            fontSize: 4.2,
                            fontWeight: pw.FontWeight.bold,
                            color: _primaryNavy)),
                  ],
                ),
              ],
            ),
          ),

          // Outer Card Border
          pw.Positioned.fill(
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _primaryNavy, width: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BACK SIDE
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget _buildBack(Student student) {
    final qrData = QrService.generateQrData(student.id);
    const double cardW = 53.98 * PdfPageFormat.mm;
    const double cardH = 85.6 * PdfPageFormat.mm;

    return pw.Container(
      width: cardW,
      height: cardH,
      color: _cardBg,
      child: pw.Stack(
        children: [
          // Top Accent Strip
          pw.Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: pw.Container(height: 5, color: _primaryNavy),
          ),

          pw.Positioned.fill(
            child: pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(10, 12, 10, 10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // Terms and Instructions Header
                  pw.Text(
                    'TERMS & INSTRUCTIONS',
                    style: pw.TextStyle(
                      fontSize: 6.5,
                      fontWeight: pw.FontWeight.bold,
                      color: _primaryNavy,
                      letterSpacing: 0.8,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    '1. This card is the property of SLIATE and is non-transferable.\n'
                    '2. Must be presented upon request for examinations, library, & entry.\n'
                    '3. If found, please return to: Director, ATI Samanthurai.',
                    style: const pw.TextStyle(fontSize: 4.8, color: _textMuted, lineSpacing: 1.2),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 8),

                  // High-Res Barcode / QR Code
                  pw.Container(
                    padding: const pw.EdgeInsets.all(5),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      border: pw.Border.all(color: _primaryNavy.flatten(background: PdfColors.white), width: 0.8),
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: qrData,
                      width: 62,
                      height: 62,
                      color: _primaryNavy,
                    ),
                  ),
                  pw.SizedBox(height: 4),

                  pw.Text(
                    'Scan for Student Verification',
                    style: const pw.TextStyle(fontSize: 4.8, color: _textMuted),
                  ),
                  pw.SizedBox(height: 8),

                  pw.Container(width: 80, height: 0.5, color: PdfColors.grey300),
                  pw.SizedBox(height: 6),

                  // Contact & Institution Details (Bug Fixed: Labels properly included!)
                  _backInfoRow('Emergency Tel', student.emergencyContact ?? student.phone ?? '067-2261304'),
                  pw.SizedBox(height: 2.5),
                  _backInfoRow('Institute Office', '067-2261304'),
                  pw.SizedBox(height: 2.5),
                  _backInfoRow('Official Email', 'info@atisamanthurai.sliate.ac.lk'),
                  pw.SizedBox(height: 2.5),
                  _backInfoRow('Campus Location', 'ATI Avenue, Samanthurai'),
                ],
              ),
            ),
          ),

          // Outer Card Border
          pw.Positioned.fill(
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _primaryNavy, width: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper row with bold label + normal value
  static pw.Widget _backInfoRow(String label, String value) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        pw.Text(
          '$label: ',
          style: pw.TextStyle(
            fontSize: 4.8,
            fontWeight: pw.FontWeight.bold,
            color: _primaryNavy,
          ),
        ),
        pw.Text(
          value,
          style: const pw.TextStyle(fontSize: 4.8, color: _textDark),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PRINT ACTION METHODS
  // ══════════════════════════════════════════════════════════════════════════
  static Future<void> printIdCard(Student student) async {
    final logo = await _loadLogo();
    pw.MemoryImage? photo;
    if (student.faceImageBase64.isNotEmpty) {
      try {
        photo = pw.MemoryImage(base64Decode(student.faceImageBase64.split(',').last));
      } catch (_) {}
    }

    final pdf = pw.Document();
    pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => _buildFront(student, logo, photo)));
    pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => _buildBack(student)));

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'ID_Card_${student.regNumber.replaceAll('/', '_')}',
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
          photo = pw.MemoryImage(base64Decode(student.faceImageBase64.split(',').last));
        } catch (_) {}
      }
      pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => _buildFront(student, logo, photo)));
      pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => _buildBack(student)));
    }

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'ID_Cards_Batch_${students.length}_students',
    );
  }
}
