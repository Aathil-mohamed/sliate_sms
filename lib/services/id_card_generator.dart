import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/student_model.dart';
import 'qr_service.dart';

/// Professional Institutional Student Identity Card Generator for SLIATE ATI.
/// Uses custom high-resolution official templates provided for Front and Back sides.
/// Conforms to ISO/IEC 7810 ID-1 standard (CR80 Landscape: 85.6mm x 53.98mm).
class IdCardGenerator {
  // CR80 Landscape Standard Card Dimensions: 85.6mm x 53.98mm (approx 242.6pt x 153.0pt)
  static const double cardWidthMm = 85.6;
  static const double cardHeightMm = 53.98;
  static const double cardWidthPt = cardWidthMm * PdfPageFormat.mm;
  static const double cardHeightPt = cardHeightMm * PdfPageFormat.mm;

  static const PdfPageFormat cr80Landscape = PdfPageFormat(
    cardWidthPt,
    cardHeightPt,
    marginAll: 0.0,
  );

  static const PdfColor _navyText = PdfColor.fromInt(0xFF1B1464);
  static const PdfColor _darkText = PdfColor.fromInt(0xFF1A1A2E);

  static pw.MemoryImage? _cachedFrontTemplate;
  static pw.MemoryImage? _cachedBackTemplate;

  static Future<pw.MemoryImage?> _loadFrontTemplate() async {
    if (_cachedFrontTemplate != null) return _cachedFrontTemplate;
    for (final path in [
      'assets/images/id_template_front.jpg',
      'assets/images/id_template_front.png',
      'assets/images/id_card_front.jpg',
    ]) {
      try {
        final byteData = await rootBundle.load(path);
        _cachedFrontTemplate = pw.MemoryImage(byteData.buffer.asUint8List());
        return _cachedFrontTemplate;
      } catch (_) {}
    }
    return null;
  }

  static Future<pw.MemoryImage?> _loadBackTemplate() async {
    if (_cachedBackTemplate != null) return _cachedBackTemplate;
    for (final path in [
      'assets/images/id_template_back.jpg',
      'assets/images/id_template_back.png',
      'assets/images/id_card_back.jpg',
    ]) {
      try {
        final byteData = await rootBundle.load(path);
        _cachedBackTemplate = pw.MemoryImage(byteData.buffer.asUint8List());
        return _cachedBackTemplate;
      } catch (_) {}
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FRONT SIDE (Custom Template + Dynamic Student Data Overlay)
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget buildFrontCard(
    Student student,
    pw.MemoryImage? frontTemplate,
    pw.MemoryImage? photo,
  ) {
    // Dynamic text sizing based on string length to guarantee clean one-line fit
    final double nameFontSize = student.name.length > 25
        ? 5.2
        : (student.name.length > 18 ? 5.8 : 6.5);
    final double deptFontSize = student.displayDepartment.length > 26 ? 4.8 : 5.5;

    // Relative frame positions computed from the template's dimensions (1024 x 575)
    const double photoLeft = (106 / 1024) * cardWidthPt;
    const double photoTop = (188 / 575) * cardHeightPt;
    const double photoW = ((328 - 106) / 1024) * cardWidthPt;
    const double photoH = ((421 - 188) / 575) * cardHeightPt;

    return pw.Container(
      width: cardWidthPt,
      height: cardHeightPt,
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(6.0),
        border: pw.Border.all(color: _navyText, width: 0.6),
      ),
      child: pw.ClipRRect(
        horizontalRadius: 5.5,
        verticalRadius: 5.5,
        child: pw.Stack(
          children: [
            // ── Background Template Image ───────────────────────────────────
            if (frontTemplate != null)
              pw.Positioned.fill(
                child: pw.Image(frontTemplate, fit: pw.BoxFit.fill),
              ),

            // ── Student Photo inside Designated Left Rounded Frame ─────────
            pw.Positioned(
              left: photoLeft + 1.2,
              top: photoTop + 1.2,
              child: pw.SizedBox(
                width: photoW - 2.4,
                height: photoH - 2.4,
                child: pw.ClipRRect(
                  horizontalRadius: 4.5,
                  verticalRadius: 4.5,
                  child: photo != null
                      ? pw.Image(photo, fit: pw.BoxFit.cover)
                      : pw.Container(
                          color: const PdfColor(0.92, 0.94, 0.98),
                          child: pw.Center(
                            child: pw.Text(
                              student.initials,
                              style: pw.TextStyle(
                                color: _navyText,
                                fontSize: 16,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),

            // ── Dynamic Form Values (aligned next to template labels) ────────

            // 1. FULL NAME
            pw.Positioned(
              left: (496 / 1024) * cardWidthPt,
              top: (200 / 575) * cardHeightPt,
              right: 12,
              child: pw.Text(
                student.name.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: nameFontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: _navyText,
                ),
                maxLines: 1,
                overflow: pw.TextOverflow.clip,
              ),
            ),

            // 2. REGISTRATION NUMBER
            pw.Positioned(
              left: (622 / 1024) * cardWidthPt,
              top: (245 / 575) * cardHeightPt,
              right: 12,
              child: pw.Text(
                student.regNumber,
                style: pw.TextStyle(
                  fontSize: 6.2,
                  fontWeight: pw.FontWeight.bold,
                  color: _navyText,
                ),
                maxLines: 1,
              ),
            ),

            // 3. DEPARTMENT / COURSE
            pw.Positioned(
              left: (626 / 1024) * cardWidthPt,
              top: (290 / 575) * cardHeightPt,
              right: 12,
              child: pw.Text(
                student.displayDepartment,
                style: pw.TextStyle(
                  fontSize: deptFontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: _darkText,
                ),
                maxLines: 1,
              ),
            ),

            // 4. ACADEMIC YEAR AND BATCH (ASCII pipe - no broken unicode glyphs)
            pw.Positioned(
              left: (668 / 1024) * cardWidthPt,
              top: (335 / 575) * cardHeightPt,
              right: 12,
              child: pw.Text(
                '${student.displayAcademicYear}  |  Batch ${student.displayBatch}',
                style: pw.TextStyle(
                  fontSize: 5.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _darkText,
                ),
                maxLines: 1,
              ),
            ),

            // 5. STUDY MODE
            pw.Positioned(
              left: (512 / 1024) * cardWidthPt,
              top: (385 / 575) * cardHeightPt,
              right: 12,
              child: pw.Text(
                student.displayStudyMode,
                style: pw.TextStyle(
                  fontSize: 5.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _darkText,
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BACK SIDE (Custom Template + Dynamic QR Code Overlay)
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget buildBackCard(
    Student student,
    pw.MemoryImage? backTemplate,
  ) {
    final qrData = QrService.generateQrData(student.id);

    // Relative position computed from back template dimensions (1011 x 639)
    const double qrLeft = (744 / 1011) * cardWidthPt;
    const double qrTop = (149 / 639) * cardHeightPt;
    const double qrW = ((948 - 744) / 1011) * cardWidthPt;
    const double qrH = ((355 - 149) / 639) * cardHeightPt;

    return pw.Container(
      width: cardWidthPt,
      height: cardHeightPt,
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(6.0),
        border: pw.Border.all(color: _navyText, width: 0.6),
      ),
      child: pw.ClipRRect(
        horizontalRadius: 5.5,
        verticalRadius: 5.5,
        child: pw.Stack(
          children: [
            // ── Background Template Image ───────────────────────────────────
            if (backTemplate != null)
              pw.Positioned.fill(
                child: pw.Image(backTemplate, fit: pw.BoxFit.fill),
              ),

            // ── QR Code inside Designated Right Rounded Frame ───────────────
            pw.Positioned(
              left: qrLeft + 2.0,
              top: qrTop + 2.0,
              child: pw.SizedBox(
                width: qrW - 4.0,
                height: qrH - 4.0,
                child: pw.ClipRRect(
                  horizontalRadius: 4.0,
                  verticalRadius: 4.0,
                  child: pw.Container(
                    color: PdfColors.white,
                    padding: const pw.EdgeInsets.all(3.0),
                    child: pw.Center(
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: qrData,
                        color: _navyText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // A4 PRINT SHEET (Front and Back side-by-side with cutting guides)
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget buildA4PrintSheet(
    Student student,
    pw.MemoryImage? frontTemplate,
    pw.MemoryImage? backTemplate,
    pw.MemoryImage? photo,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(32),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          // Header on Print Sheet
          pw.Text(
            'SRI LANKA INSTITUTE OF ADVANCED TECHNOLOGICAL EDUCATION (SLIATE)',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _navyText),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Advanced Technological Institute - Samanthurai • Student Identity Card Print Sheet',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: pw.BoxDecoration(
              color: const PdfColor(0.95, 0.96, 0.98),
              borderRadius: pw.BorderRadius.circular(4),
              border: pw.Border.all(color: const PdfColor(0.85, 0.87, 0.92)),
            ),
            child: pw.Text(
              '${student.name}  |  ${student.regNumber}  |  ${student.displayDepartment}',
              style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: _navyText),
            ),
          ),
          pw.SizedBox(height: 28),

          // Front and Back Cards centered (Stacked in Landscape orientation)
          pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // FRONT CARD
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('FRONT SIDE (CR80 Standard)', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: _navyText)),
                      pw.SizedBox(height: 4),
                      buildFrontCard(student, frontTemplate, photo),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // FOLD / CUT GUIDE LINE
              pw.Container(
                width: cardWidthPt,
                child: pw.Row(
                  children: [
                    pw.Expanded(child: pw.Container(height: 0.6, color: PdfColors.grey400)),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8),
                      child: pw.Text('--- Fold / Cut Along Outer Border ---', style: const pw.TextStyle(fontSize: 5, color: PdfColors.grey600)),
                    ),
                    pw.Expanded(child: pw.Container(height: 0.6, color: PdfColors.grey400)),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // BACK CARD
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('BACK SIDE (CR80 Standard)', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: _navyText)),
                      pw.SizedBox(height: 4),
                      buildBackCard(student, backTemplate),
                    ],
                  ),
                ],
              ),
            ],
          ),

          pw.Spacer(),

          // Laminating & Printing Instructions for Administration
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: const PdfColor(0.96, 0.97, 0.99),
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: const PdfColor(0.85, 0.87, 0.92)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Printing & Card Issuing Instructions:',
                  style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: _navyText),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '1. Print at 100% scale ("Actual Size" / "Do Not Scale") on 250gsm+ cardstock or photo paper.\n'
                  '2. Cut along the outer card boundaries (ISO/IEC 7810 ID-1 standard: 85.6 mm x 53.98 mm).\n'
                  '3. Fold or mount front and back together, insert into standard card pouch, and heat laminate.',
                  style: const pw.TextStyle(fontSize: 5.5, color: PdfColors.grey700, lineSpacing: 1.2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PUBLIC PDF GENERATION, DOWNLOAD & PRINTING API
  // ══════════════════════════════════════════════════════════════════════════

  /// Builds raw PDF bytes for a single student at exact CR80 dimensions (85.6mm x 53.98mm).
  /// Page 1 = Front Side, Page 2 = Back Side.
  static Future<Uint8List> generateIdCardPdfBytes(Student student) async {
    final frontTemplate = await _loadFrontTemplate();
    final backTemplate = await _loadBackTemplate();

    pw.MemoryImage? photo;
    final photoData = student.photoBytes;
    if (photoData != null) {
      try {
        photo = pw.MemoryImage(photoData);
      } catch (_) {}
    }

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: cr80Landscape,
        build: (_) => buildFrontCard(student, frontTemplate, photo),
      ),
    );
    pdf.addPage(
      pw.Page(
        pageFormat: cr80Landscape,
        build: (_) => buildBackCard(student, backTemplate),
      ),
    );
    return pdf.save();
  }

  /// Builds raw PDF bytes for a batch of students at exact CR80 dimensions (85.6mm x 53.98mm).
  /// Outputs 2 CR80 pages (Front, then Back) per student, one by one.
  static Future<Uint8List> generateBatchIdCardsPdfBytes(List<Student> students) async {
    final frontTemplate = await _loadFrontTemplate();
    final backTemplate = await _loadBackTemplate();

    final pdf = pw.Document();
    for (final student in students) {
      pw.MemoryImage? photo;
      final photoData = student.photoBytes;
      if (photoData != null) {
        try {
          photo = pw.MemoryImage(photoData);
        } catch (_) {}
      }

      pdf.addPage(
        pw.Page(
          pageFormat: cr80Landscape,
          build: (_) => buildFrontCard(student, frontTemplate, photo),
        ),
      );
      pdf.addPage(
        pw.Page(
          pageFormat: cr80Landscape,
          build: (_) => buildBackCard(student, backTemplate),
        ),
      );
    }
    return pdf.save();
  }

  /// Download (Web) or Share/Save (Mobile) single student ID card PDF in exact CR80 size.
  static Future<void> shareOrDownloadIdCard(Student student) async {
    final bytes = await generateIdCardPdfBytes(student);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'SLIATE_ID_${student.regNumber.replaceAll('/', '_')}.pdf',
    );
  }

  /// Download (Web) or Share/Save (Mobile) batch student ID cards PDF in exact CR80 size.
  static Future<void> shareOrDownloadBatchIdCards(List<Student> students) async {
    if (students.isEmpty) return;
    final bytes = await generateBatchIdCardsPdfBytes(students);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'SLIATE_ID_Batch_${students.length}_Students.pdf',
    );
  }

  /// Print single student ID card at exact standard CR80 physical card dimensions (no A4 margins, ready for direct card printing)
  static Future<void> printIdCard(Student student) async {
    final bytes = await generateIdCardPdfBytes(student);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat _) async => bytes,
      name: 'SLIATE_ID_${student.regNumber.replaceAll('/', '_')}',
      format: cr80Landscape,
      dynamicLayout: false,
    );
  }

  /// Print batch of student ID cards at exact CR80 physical card dimensions
  static Future<void> printBatchIdCards(List<Student> students) async {
    if (students.isEmpty) return;
    final bytes = await generateBatchIdCardsPdfBytes(students);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat _) async => bytes,
      name: 'SLIATE_ID_Batch_${students.length}_Students',
      format: cr80Landscape,
      dynamicLayout: false,
    );
  }
}
