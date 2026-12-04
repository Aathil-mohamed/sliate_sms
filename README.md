# SLIATE SMS — Smart Student Management & Face Attendance System

A comprehensive Flutter & Firebase mobile/web application built for the **Sri Lanka Institute of Advanced Technological Education (SLIATE) — Advanced Technological Institute (ATI), Samanthurai**.

SLIATE SMS streamlines student registration, biometric face & QR attendance tracking, exam eligibility (80% rule), semester-wise curriculum progression, industrial training management, timetable scheduling, and direct CR80 student ID card printing.

---

## Key Features

### Role-Based Portals
- **Super Admin Dashboard:** Full institutional oversight across all departments (`HND IT`, `HND E`, `HND A`), admin account management, global student directory, exam results, timetables, analytics, and batch ID card generation.
- **Department Admin Dashboard:** Scoped to the admin's assigned department with enrollment summaries, student registration, Face/QR attendance scanning, read-only timetable access, and industrial training management.

### Biometric Face Recognition & QR Attendance
- **On-Device Face Recognition:** Uses Google ML Kit Face Detection (`google_mlkit_face_detection`) and TensorFlow Lite (`tflite_flutter`) embeddings for fast, offline-capable biometric student lookup and attendance check-in.
- **QR Code Scanning & Sharing:** Instant attendance check-in and profile/results lookup via `mobile_scanner` and `qr_flutter`.
- **80% Attendance Eligibility Rule:** Automatically calculates attendance percentages and flags exam eligibility (`EXAM ELIGIBLE ≥ 80%` vs `BARRED < 80%`).

### SLIATE Academic Curriculum & Progression
Supports institutional programme rules out of the box:
- **HND IT (Information Technology):** 2-year academic programme (4 semesters) + 6-month Industrial Training.
- **HND E (English):** 2-year academic programme (4 semesters, with Year 2 Sem 2 specialisations) + 6-month Industrial Training.
- **HND A (Accountancy):** 4-year academic programme (8 semesters) + 6-month Industrial Training.
- **Full-Time & Part-Time Modes:** Supports Regular Weekday and Weekend/Evening streams.
- **Curriculum Audit & Transcript:** Tracks compulsory/elective subjects, non-destructive repeat attempt history, semester promotion, and official academic standing.

### Industrial / In-Plant Training Hub
- Tracks **Active Placements**, **Eligible Students**, **Weekly Diaries (24-week log)**, **Monthly/Mid-Term/Final Reports**, and **ATI Sign-Off & Grading**.

### Official CR80 Student ID Card Generator
- Generates front & back student ID cards at exact **ISO/IEC 7810 ID-1 (CR80: 85.6 mm × 53.98 mm)** dimensions with student photo, registration details, and verification QR code.
- Supports **Direct CR80 PDF Download** (`Save PDF`) and **Card Printer Output** (`Print`) for individual students or filtered batches.

### Exam Results, Timetables & Analytics
- **Exam Results:** Upload Excel/CSV/PDF result sheets or manage semester subjects and student marks/grades manually, with printable student result sheets.
- **Timetables:** Weekly schedule grid (`08:30 – 17:00`) and downloadable timetable templates.
- **Analytics:** 7-day attendance trends, department enrollment charts (`fl_chart`), and student status breakdowns.

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `>=3.0.0 <4.0.0`)
- **Backend & Auth:** Firebase Core, Firebase Auth, Cloud Firestore
- **State Management:** Provider
- **AI / Biometrics:** `google_mlkit_face_detection`, `tflite_flutter`, `camera`, `image`
- **QR & Scanning:** `qr_flutter`, `mobile_scanner`
- **PDF & Printing:** `pdf`, `printing`, `share_plus`
- **Charts & Utilities:** `fl_chart`, `google_fonts` (Poppins), `intl`, `file_picker`, `excel`

---

## Project Structure

```text
lib/
├── core/           # Theme (SlateTheme) and institutional constants
├── models/         # Student, Admin, TrainingPlacement, Curriculum, Timetable, ExamResult models
├── services/       # AuthService, FirestoreService, FaceRecognitionService, IdCardGenerator, CurriculumService, QRService
├── screens/
│   ├── super_admin/    # Super Dashboard, Manage Admins, Student Directory, Exam Results, Timetables, Analytics, ID Card Hub
│   ├── dept_admin/     # Dept Dashboard, Student Profile, QR Scanner
│   ├── training/       # Industrial Training Hub
│   ├── student/        # Academic Progress & Curriculum Audit
│   └── shared/         # Student QR Code, Exam Results Viewer
└── main.dart
test/               # Unit & workflow tests (curriculum, progression, face similarity, model resilience)
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`>=3.0.0`)
- Android Studio / VS Code with Android SDK or Chrome for web testing
- A Firebase project with **Email/Password Authentication** and **Cloud Firestore** enabled

### Setup
1. **Clone the repository:**
   ```bash
   git clone https://github.com/Aathil-mohamed/sliate_sms.git
   cd sliate_sms
   ```
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Configure Firebase:**
   - Replace `android/app/google-services.json` and `lib/firebase_options.dart` with your own Firebase project configuration (`flutterfire configure`).
   - Create an initial Super Admin account in Firebase Auth and add its corresponding document to the `admins` Firestore collection.
4. **Run the app:**
   ```bash
   flutter run
   ```

### Verification & Testing
```bash
flutter analyze lib test
flutter test
```
