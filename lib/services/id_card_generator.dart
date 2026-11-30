import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/student_model.dart';
import 'qr_service.dart';

/// Professional Institutional Student Identity Card Generator for SLIATE ATI.
/// Conforms to ISO/IEC 7810 ID-1 (CR80: 53.98mm x 85.6mm) standards.
/// Produces official Sri Lankan tertiary institute ID cards with crisp institutional
/// typography, crest emblems, student photo, verification QR code, and dual signatures.
class IdCardGenerator {
  // CR80 Standard Card Dimensions: 53.98mm x 85.6mm (approx 153.0pt x 242.6pt)
  static const double cardWidthMm = 53.98;
  static const double cardHeightMm = 85.6;
  static const double cardWidthPt = cardWidthMm * PdfPageFormat.mm;
  static const double cardHeightPt = cardHeightMm * PdfPageFormat.mm;

  static const PdfPageFormat cr80Portrait = PdfPageFormat(
    cardWidthPt,
    cardHeightPt,
    marginAll: 0.0,
  );

  // Institutional Brand Colors matching official SLIATE crest
  static const PdfColor _navyDark    = PdfColor.fromInt(0xFF140F47);
  static const PdfColor _navyPrimary = PdfColor.fromInt(0xFF1B1464);
  static const PdfColor _navyLight   = PdfColor.fromInt(0xFF2D2680);
  static const PdfColor _goldAccent  = PdfColor.fromInt(0xFFF5A623);
  static const PdfColor _cardWhite   = PdfColors.white;
  static const PdfColor _textPrimary = PdfColor.fromInt(0xFF1A1A2E);
  static const PdfColor _textMuted   = PdfColor.fromInt(0xFF555566);
  static const PdfColor _pillBg      = PdfColor.fromInt(0xFFF0F2FA);
  static const PdfColor _divider     = PdfColor.fromInt(0xFFDCDFEA);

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
  // FRONT SIDE OF ID CARD (CR80)
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget buildFrontCard(
    Student student,
    pw.MemoryImage? logo,
    pw.MemoryImage? photo,
  ) {
    const double headerH = 68.0;
    const double photoSize = 54.0;
    const double footerH = 28.0;

    return pw.Container(
      width: cardWidthPt,
      height: cardHeightPt,
      decoration: pw.BoxDecoration(
        color: _cardWhite,
        border: pw.Border.all(color: _navyPrimary, width: 1.0),
        borderRadius: pw.BorderRadius.circular(6.0),
      ),
      child: pw.ClipRRect(
        horizontalRadius: 5.5,
        verticalRadius: 5.5,
        child: pw.Stack(
          children: [
            // ── Header Ribbon ───────────────────────────────────────────────
            pw.Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: pw.Container(
                height: headerH,
                decoration: const pw.BoxDecoration(
                  gradient: pw.LinearGradient(
                    begin: pw.Alignment.topLeft,
                    end: pw.Alignment.bottomRight,
                    colors: [_navyDark, _navyPrimary, _navyLight],
                  ),
                ),
                padding: const pw.EdgeInsets.fromLTRB(6, 6, 6, 8),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    // Official SLIATE circular crest badge
                    pw.Container(
                      width: 32,
                      height: 32,
                      decoration: pw.BoxDecoration(
                        shape: pw.BoxShape.circle,
                        color: _cardWhite,
                        border: pw.Border.all(color: _goldAccent, width: 1.5),
                      ),
                      child: logo != null
                          ? pw.ClipOval(
                              child: pw.Image(logo, fit: pw.BoxFit.cover),
                            )
                          : pw.Center(
                              child: pw.Text(
                                'S',
                                style: pw.TextStyle(
                                  color: _navyPrimary,
                                  fontSize: 14,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ),
                    ),
                    pw.SizedBox(width: 6),
                    // Institutional Header Typography
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        mainAxisAlignment: pw.MainAxisAlignment.center,
                        children: [
                          pw.Text(
                            'SLIATE',
                            style: pw.TextStyle(
                              color: _cardWhite,
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 2.0,
                            ),
                          ),
                          pw.SizedBox(height: 1),
                          pw.Text(
                            'ADVANCED TECHNOLOGICAL INSTITUTE',
                            style: pw.TextStyle(
                              color: _cardWhite,
                              fontSize: 4.2,
                              fontWeight: pw.FontWeight.normal,
                              letterSpacing: 0.3,
                            ),
                            maxLines: 1,
                          ),
                          pw.Text(
                            'SAMANTHURAI',
                            style: pw.TextStyle(
                              color: _goldAccent,
                              fontSize: 5.5,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Golden Accent Band separating header from body
            pw.Positioned(
              top: headerH - 3,
              left: 0,
              right: 0,
              child: pw.Container(
                height: 3,
                decoration: const pw.BoxDecoration(
                  color: _goldAccent,
                ),
              ),
            ),

            // Card Document Label Ribbon
            pw.Positioned(
              top: headerH + 2,
              left: 0,
              right: 0,
              child: pw.Center(
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
                  decoration: pw.BoxDecoration(
                    color: _navyPrimary,
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.Text(
                    'STUDENT IDENTITY CARD',
                    style: pw.TextStyle(
                      color: _cardWhite,
                      fontSize: 4.8,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),

            // ── Student Portrait Photo ──────────────────────────────────────
            pw.Positioned(
              top: headerH + 16,
              left: (cardWidthPt - photoSize) / 2,
              child: pw.Container(
                width: photoSize,
                height: photoSize,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  color: _cardWhite,
                  border: pw.Border.all(color: _goldAccent, width: 2.0),
                ),
                padding: const pw.EdgeInsets.all(1.5),
                child: photo != null
                    ? pw.ClipOval(
                        child: pw.Image(photo, fit: pw.BoxFit.cover),
                      )
                    : pw.ClipOval(
                        child: pw.Container(
                          color: _pillBg,
                          child: pw.Center(
                            child: pw.Text(
                              student.initials,
                              style: pw.TextStyle(
                                color: _navyPrimary,
                                fontSize: 16,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),

            // ── Student Particulars ─────────────────────────────────────────
            pw.Positioned(
              top: headerH + photoSize + 20,
              left: 8,
              right: 8,
              bottom: footerH + 4,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                mainAxisAlignment: pw.MainAxisAlignment.start,
                children: [
                  // Full Student Name
                  pw.Text(
                    student.name.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: _navyPrimary,
                    ),
                    textAlign: pw.TextAlign.center,
                    maxLines: 2,
                    overflow: pw.TextOverflow.clip,
                  ),
                  pw.SizedBox(height: 4),

                  // Registration Number Pill Badge
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: pw.BoxDecoration(
                      color: _pillBg,
                      borderRadius: pw.BorderRadius.circular(10),
                      border: pw.Border.all(color: _divider, width: 0.6),
                    ),
                    child: pw.Text(
                      student.regNumber,
                      style: pw.TextStyle(
                        fontSize: 7.2,
                        fontWeight: pw.FontWeight.bold,
                        color: _navyPrimary,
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
                      color: _textPrimary,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 2),

                  // Academic Year and Batch (using ASCII pipe - NEVER unicode bullet)
                  pw.Text(
                    '${student.displayAcademicYear}  |  Batch ${student.displayBatch}',
                    style: const pw.TextStyle(
                      fontSize: 6.0,
                      color: _textMuted,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 2),

                  // Study Mode
                  pw.Text(
                    student.displayStudyMode == 'Full-Time' ? 'Full-Time Programme' : 'Part-Time Programme',
                    style: pw.TextStyle(
                      fontSize: 5.0,
                      fontStyle: pw.FontStyle.italic,
                      color: _textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // ── Dual Signature Footer ───────────────────────────────────────
            pw.Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: pw.Container(
                height: footerH,
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: _divider, width: 0.6)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    // Student Signature Line
                    pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.end,
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Container(width: 48, height: 0.6, color: _textMuted),
                        pw.SizedBox(height: 1.5),
                        pw.Text(
                          'Student Signature',
                          style: const pw.TextStyle(fontSize: 4.2, color: _textMuted),
                        ),
                      ],
                    ),
                    // Director / Registrar Line
                    pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.end,
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Container(width: 48, height: 0.6, color: _navyPrimary),
                        pw.SizedBox(height: 1.5),
                        pw.Text(
                          'Director / Registrar',
                          style: pw.TextStyle(
                            fontSize: 4.2,
                            fontWeight: pw.FontWeight.bold,
                            color: _navyPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BACK SIDE OF ID CARD (CR80)
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget buildBackCard(Student student) {
    final qrData = QrService.generateQrData(student.id);
    const double headerH = 22.0;

    return pw.Container(
      width: cardWidthPt,
      height: cardHeightPt,
      decoration: pw.BoxDecoration(
        color: _cardWhite,
        border: pw.Border.all(color: _navyPrimary, width: 1.0),
        borderRadius: pw.BorderRadius.circular(6.0),
      ),
      child: pw.ClipRRect(
        horizontalRadius: 5.5,
        verticalRadius: 5.5,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            // ── Top Header Banner ───────────────────────────────────────────
            pw.Container(
              width: cardWidthPt,
              height: headerH,
              color: _navyPrimary,
              padding: const pw.EdgeInsets.symmetric(horizontal: 8),
              child: pw.Center(
                child: pw.Text(
                  'TERMS & INSTRUCTIONS',
                  style: pw.TextStyle(
                    color: _cardWhite,
                    fontSize: 6.0,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
            pw.Container(height: 2, color: _goldAccent),

            // ── Official Rules & Conditions ─────────────────────────────────
            pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _ruleRow('1', 'This card is the property of SLIATE and is non-transferable.'),
                  pw.SizedBox(height: 3),
                  _ruleRow('2', 'Must be presented upon request for examinations, library, & entry.'),
                  pw.SizedBox(height: 3),
                  _ruleRow('3', 'Loss must be reported immediately to the Assistant Registrar.'),
                  pw.SizedBox(height: 3),
                  _ruleRow('4', 'If found, please return to: Director, ATI Samanthurai.'),
                ],
              ),
            ),

            pw.Spacer(),

            // ── Verification QR Code ────────────────────────────────────────
            pw.Container(
              padding: const pw.EdgeInsets.all(4),
              decoration: pw.BoxDecoration(
                color: _cardWhite,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: _divider, width: 0.8),
              ),
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: qrData,
                width: 60,
                height: 60,
                color: _navyPrimary,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              'Official QR Verification',
              style: const pw.TextStyle(fontSize: 4.5, color: _textMuted),
            ),

            pw.Spacer(),

            // ── Institutional Contact Information ───────────────────────────
            pw.Container(
              width: cardWidthPt,
              padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: const pw.BoxDecoration(
                color: _pillBg,
                border: pw.Border(top: pw.BorderSide(color: _divider, width: 0.6)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    'Advanced Technological Institute - Samanthurai',
                    style: pw.TextStyle(fontSize: 4.8, fontWeight: pw.FontWeight.bold, color: _navyPrimary),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 1),
                  pw.Text(
                    'Tel: 067-2261304  |  Web: www.sliate.ac.lk',
                    style: const pw.TextStyle(fontSize: 4.2, color: _textMuted),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 1),
                  pw.Text(
                    'ATI Avenue, Samanthurai, Sri Lanka',
                    style: const pw.TextStyle(fontSize: 4.0, color: _textMuted),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _ruleRow(String number, String text) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '$number. ',
          style: pw.TextStyle(fontSize: 4.5, fontWeight: pw.FontWeight.bold, color: _navyPrimary),
        ),
        pw.Expanded(
          child: pw.Text(
            text,
            style: const pw.TextStyle(fontSize: 4.5, color: _textPrimary, lineSpacing: 1.0),
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // A4 PRINT SHEET (Front & Back side-by-side with cutting guides)
  // ══════════════════════════════════════════════════════════════════════════
  static pw.Widget buildA4PrintSheet(
    Student student,
    pw.MemoryImage? logo,
    pw.MemoryImage? photo,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(32),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          // Institutional Header on Print Sheet
          pw.Text(
            'SRI LANKA INSTITUTE OF ADVANCED TECHNOLOGICAL EDUCATION (SLIATE)',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _navyPrimary),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Advanced Technological Institute - Samanthurai • Student Identity Card Print Sheet',
            style: const pw.TextStyle(fontSize: 7.5, color: _textMuted),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: pw.BoxDecoration(
              color: _pillBg,
              borderRadius: pw.BorderRadius.circular(4),
              border: pw.Border.all(color: _divider),
            ),
            child: pw.Text(
              '${student.name}  |  ${student.regNumber}  |  ${student.displayDepartment}',
              style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: _navyPrimary),
            ),
          ),
          pw.SizedBox(height: 24),

          // Side-by-Side Front and Back Cards at 100% exact CR80 physical dimensions
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // FRONT CARD WITH CROP MARKS
              pw.Column(
                children: [
                  pw.Text('FRONT SIDE', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: _navyPrimary)),
                  pw.SizedBox(height: 6),
                  buildFrontCard(student, logo, photo),
                ],
              ),
              pw.SizedBox(width: 24),

              // CENTER FOLD / CUT GUIDE
              pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Container(width: 1, height: cardHeightPt + 20, color: _divider),
                  pw.SizedBox(height: 4),
                  pw.Text('Fold / Cut', style: const pw.TextStyle(fontSize: 5, color: _textMuted)),
                ],
              ),
              pw.SizedBox(width: 24),

              // BACK CARD WITH CROP MARKS
              pw.Column(
                children: [
                  pw.Text('BACK SIDE', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: _navyPrimary)),
                  pw.SizedBox(height: 6),
                  buildBackCard(student),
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
              color: _pillBg,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: _divider),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Printing & Card Issuing Instructions:',
                  style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: _navyPrimary),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '1. Print at 100% scale ("Actual Size" / "Do Not Scale") on 250gsm+ cardstock or photo paper.\n'
                  '2. Cut along the outer card boundaries (ISO/IEC 7810 ID-1 standard: 85.6 mm x 53.98 mm).\n'
                  '3. Fold or mount front and back together, insert into standard card pouch, and heat laminate.',
                  style: const pw.TextStyle(fontSize: 5.5, color: _textMuted, lineSpacing: 1.2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PUBLIC PRINTING API
  // ══════════════════════════════════════════════════════════════════════════

  /// Print single student ID card with dynamic format detection (A4 sheet or direct CR80)
  static Future<void> printIdCard(Student student) async {
    final logo = await _loadLogo();
    pw.MemoryImage? photo;
    final photoData = student.photoBytes;
    if (photoData != null) {
      try {
        photo = pw.MemoryImage(photoData);
      } catch (_) {}
    }

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async {
        final pdf = pw.Document();

        // If printing to A4 or larger paper (standard office/home printers):
        if (format.width >= 100 * PdfPageFormat.mm) {
          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4,
              build: (_) => buildA4PrintSheet(student, logo, photo),
            ),
          );
        } else {
          // Direct CR80 card printer:
          pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => buildFrontCard(student, logo, photo)));
          pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => buildBackCard(student)));
        }

        return pdf.save();
      },
      name: 'SLIATE_ID_${student.regNumber.replaceAll('/', '_')}',
      format: PdfPageFormat.a4,
    );
  }

  /// Print batch of student ID cards (each student on an official A4 sheet, or on card printer)
  static Future<void> printBatchIdCards(List<Student> students) async {
    if (students.isEmpty) return;

    final logo = await _loadLogo();

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async {
        final pdf = pw.Document();
        final isA4 = format.width >= 100 * PdfPageFormat.mm;

        for (final student in students) {
          pw.MemoryImage? photo;
          final photoData = student.photoBytes;
          if (photoData != null) {
            try {
              photo = pw.MemoryImage(photoData);
            } catch (_) {}
          }

          if (isA4) {
            pdf.addPage(
              pw.Page(
                pageFormat: PdfPageFormat.a4,
                build: (_) => buildA4PrintSheet(student, logo, photo),
              ),
            );
          } else {
            pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => buildFrontCard(student, logo, photo)));
            pdf.addPage(pw.Page(pageFormat: cr80Portrait, build: (_) => buildBackCard(student)));
          }
        }

        return pdf.save();
      },
      name: 'SLIATE_ID_Batch_${students.length}_Students',
      format: PdfPageFormat.a4,
    );
  }
}
