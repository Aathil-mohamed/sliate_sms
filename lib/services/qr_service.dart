/// Simple QR data service — the QR payload is just the student ID.
/// The qr_flutter widget handles actual QR rendering.
class QrService {
  /// Returns the string to encode in the student's QR code.
  static String generateQrData(String studentId) => 'SLIATE:$studentId';

  /// Extracts the student ID from a scanned QR string.
  /// Returns null if the format doesn't match the system format.
  static String? extractStudentId(String qrData) {
    if (qrData.startsWith('SLIATE:')) {
      return qrData.substring('SLIATE:'.length);
    }
    return null;
  }
}
