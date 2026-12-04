# SLIATE SMS — Complete UI/UX Specification for Google AI Studio Redesign

> **How to use this file in Google AI Studio:**
> 1. Upload this file (`AI_STUDIO_UI_SPEC.md`) to **Google AI Studio**.
> 2. Copy and paste the **Prompt** below into the chat.
> 3. Review and refine the interactive visual mockups in AI Studio.
> 4. Once you approve a mockup, bring the screenshot or HTML back to your Flutter assistant to implement it into the real app.

---

## Ready-to-Paste Prompt for Google AI Studio

```text
You are a Senior Mobile UI/UX Designer. Attached is the complete screen-by-screen UI specification for my Flutter mobile app: "SLIATE SMS" (Student Management System for SLIATE - Advanced Technological Institute, Samanthurai).

Please design modern, clean, cohesive, mobile-first interactive HTML/React visual mockups for these screens (keeping a mobile phone viewport frame with screen switcher tabs so I can preview every screen).

Requirements:
1. Keep all existing features, tabs, filters, forms, dialogs, and navigation flows intact — do NOT remove any functionality.
2. Keep the SLIATE institutional brand identity (Deep Indigo #2D2680 + Accent Gold #F5A623 + crisp light-mode surfaces #F4F5FA / #FFFFFF, Poppins typography), but elevate the visual hierarchy, spacing, cards, empty states, badges, and micro-interactions to a polished, production-grade 2026 mobile UI.
3. Respect SLIATE academic rules:
   - HND IT and HND E are 2-year programmes (First Year, Second Year; Semesters 1–4) + 6-month Industrial Training.
   - HND A (Accountancy) is a 4-year programme (First–Fourth Year; Semesters 1–8) + 6-month Industrial Training.
   - 80% attendance eligibility rule for exams.
4. Start by designing the core screens (Login, Super Admin Dashboard, Dept Admin Dashboard, Student Directory, Student Profile, Training Hub, and Generate ID Cards) with clickable navigation, and then let me iterate on the remaining screens.
```

---

## 1. Design System & Brand Tokens (`lib/core/theme.dart`)

- **App Name:** SLIATE SMS (Student Management System)
- **Institution:** Sri Lanka Institute of Advanced Technological Education (SLIATE) — ATI Samanthurai
- **Typography:** Google Fonts `Poppins`
  - `displayLarge`: 32px Bold (`#1A1A2E`)
  - `headlineMedium`: 22px SemiBold (`#1A1A2E`)
  - `titleLarge`: 18px SemiBold (`#1A1A2E`)
  - `titleMedium`: 16px Medium (`#1A1A2E`)
  - `bodyLarge`: 15px (`#1A1A2E`), `bodyMedium`: 14px (`#6B6B8A`), `bodySmall`: 12px (`#AAAAAA`)
- **Color Palette (Light Theme):**
  - Primary Deep Indigo: `#2D2680` (Light: `#3D3491`, Lighter tint: `#EEEDF8`)
  - Accent Gold: `#F5A623` (Dark Gold: `#E09015`, Light Gold tint: `#FFF3DC`)
  - Background: `#F4F5FA`, Surface: `#FFFFFF`, Surface Variant: `#F0F0F8`
  - Text Primary: `#1A1A2E`, Text Secondary: `#6B6B8A`, Text Hint: `#AAAAAA`
  - Status Colors: Success `#27AE60` (`#E8F8F0`), Error `#E74C3C` (`#FDEDEC`), Warning `#F39C12` (`#FEF9E7`)
  - Divider: `#E8E8F0`
- **Core Components:**
  - AppBar: `#2D2680` background, white centered title (18px SemiBold), white icons.
  - Cards: White `#FFFFFF`, `borderRadius: 16px`, subtle indigo shadow.
  - Dialogs: White `#FFFFFF`, `borderRadius: 20px`.

---

## 2. User Roles & Academic Domain Rules

- **Roles:**
  1. **Super Admin:** Full access across all 3 departments (`HND IT`, `HND E`, `HND A`), manages admins, edits all student details, uploads/manages exam results & timetables, views analytics, generates ID cards, manages training placements.
  2. **Department Admin (`deptAdmin`):** Locked to their assigned department (`HND IT`, `HND E`, or `HND A`). Views department enrollment, registers students, scans Face/QR for attendance, views read-only timetables, manages department students & training hub.
- **Departments & Academic Structure:**
  - `HND IT` (2 years: First Year, Second Year; Semesters 1–4)
  - `HND E` (2 years: First Year, Second Year; Semesters 1–4; Year 2 Sem 2 specialisations)
  - `HND A` (4 years: First–Fourth Year; Semesters 1–8)
  - Industrial / In-Plant Training: 6-month (24-week) placement after academic semesters.
  - Exam Eligibility: Minimum **80% attendance** required (`EXAM ELIGIBLE (≥ 80%)` vs `BARRED (< 80%)`).

---

## 3. Complete Screen Inventory (20 Screens)

### A. Authentication & Routing

#### 1. `LoginScreen` (`lib/screens/login_screen.dart`)
- **Header:** No AppBar. Gradient background (`#2D2680` → `#4A3FB5`), centered Card with SLIATE logo, title `SLIATE SMS`, subtitle `Sign in to your portal`.
- **Form Fields:** `Email`, `Password` (with show/hide visibility toggle), conditional red error banner.
- **Actions:** `Sign In` button.

#### 2. `DashboardScreen` (`lib/screens/dashboard_screen.dart`)
- **Purpose:** Role-aware router. Shows branded splash (`Loading your profile...`) while fetching admin profile, then routes to `SuperDashboardScreen` or `DeptDashboardScreen`.

---

### B. Super Admin Screens

#### 3. `SuperDashboardScreen` (`lib/screens/super_admin/super_dashboard_screen.dart`)
- **Header:** Collapsible `SliverAppBar` (`expandedHeight: 180`) with Institute Name, `Super Admin Dashboard`, `Welcome back, {adminName}`, Refresh icon button, and Profile/Menu (`{adminName}`, `Logout`).
- **Section 1 — Student Enrollment Overview:** 3 department cards (`HND IT`, `HND E`, `HND A`), each showing `Total: N` badge + stat pills (`1st Year`, `2nd Year`, plus `3rd Year` & `4th Year` for `HND A`, `Training`, `Graduated`).
- **Section 2 — Quick Actions (2-column Grid, 9 cards):**
  1. `Training Hub` → `TrainingHubScreen`
  2. `Manage Admins` → `ManageAdminsScreen`
  3. `Student Directory` → `StudentManagementScreen`
  4. `Exam Results` → `ExamResultsScreen`
  5. `Timetables` → `TimetableManagementScreen`
  6. `Face Match / Scan` → `FaceScanScreen`
  7. `Scan Student QR` → `QrScannerScreen`
  8. `Analytics` → `AnalyticsScreen`
  9. `Generate ID Cards` → `IdCardHubScreen`

#### 4. `ManageAdminsScreen` (`lib/screens/super_admin/manage_admins_screen.dart`)
- **AppBar:** `Manage Admins`
- **Body:** Live list of admin cards (shield/person avatar, Name, Email, Role badge, optional Department badge).
- **Actions:** Edit & Delete icon buttons per row; FAB `Add Admin`.
- **Dialogs:**
  - `Add Admin`: `Full Name`, `Email`, `Password` (with visibility toggle), `Role` dropdown, `Department` dropdown (if Dept Admin). Buttons: `Cancel`, `Add`.
  - `Edit Admin`: `Full Name`, `Email`, `Role` dropdown, `Department` dropdown (if Dept Admin). Buttons: `Cancel`, `Save`.
  - `Delete Admin`: Confirmation dialog (`Cancel`, `Delete`).

#### 5. `StudentManagementScreen` (`lib/screens/super_admin/student_management_screen.dart`)
- **AppBar:** `Student Directory`
- **Filter Panel:** Search bar (`Search by name or ID...`), Department dropdown (`All Departments`, `HND IT`, `HND E`, `HND A`), Year dropdown (dynamic: `All Years`, `First Year`, `Second Year`; adds `Third Year`, `Fourth Year` for `HND A`), Sort dropdown (`Sort by Name`, `Sort by Reg No`).
- **Body:** Student list cards (photo/initials avatar, Name, Reg No, chips for Department, Academic Year, Academic Status). Tap card → `StudentProfileScreen`. Trailing edit icon → Edit dialog.
- **Dialog — `Edit Student Info`:** `Student Full Name`, `Registration Number`, `Department` dropdown, `Course Join Date` picker, `Status` dropdown, `NIC Number`, `Gender` dropdown, `Date of Birth` picker, `Phone Number`, `Email Address`, `Address`, `Guardian Name`, `Emergency Contact`. Buttons: `Cancel`, `Save Details`.

#### 6. `ExamResultsScreen` (`lib/screens/super_admin/exam_results_screen.dart`)
- **AppBar:** `Manage Exam Results` + `Subjects` icon button.
- **Filter Panel:** Department dropdown, Batch dropdown (`Batch YYYY`), Semester dropdown (`Semester 1–4` or `1–8` for `HND A`).
- **Section 1 — `Upload Results Document`:** `Pick File` button (`.xlsx`, `.xls`, `.csv`, `.pdf`), list of uploaded files with Download & Delete icons.
- **Section 2 — `Student Semester Grades`:** `Add Manually` button + expandable cards (`ExpansionTile`) per student showing subject grades (`code - name`, `marks (grade)`), Edit & Delete icons.
- **Dialogs:**
  - `Manage Semester Subjects`: `Code`, `Name`, add button, subject list with delete icons, `Close`.
  - `Add / Edit Student Result`: `Select Student` dropdown (when adding), per-subject `Marks` & `Grade` inputs, `GPA (optional)`. Buttons: `Cancel`, `Save Result`.

#### 7. `TimetableManagementScreen` (`lib/screens/super_admin/timetable_management_screen.dart`)
- **AppBar:** `Timetable Management` (supports `isReadOnly: true` for Dept Admin).
- **Filter Panel:** Department dropdown, Academic Year dropdown (2 years for IT/E, 4 years for HND A), Semester dropdown.
- **Section 1 — `Templates / Subject Lists`:** `Upload File` button (hidden if read-only), list of uploaded files with Download (and Delete if editable).
- **Section 2 — `Weekly Schedule Grid`:** Horizontally scrollable table (`Time / Day` × `Monday`–`Sunday`, `08.30 - 09.30` to `04.00 - 05.00`, with `12.30 - 01.00 INTERVAL` row). Tap cell to add/edit slot (when editable).
- **Dialog — `Add / Edit Schedule Slot`:** Header (`{day} | {time}`), `Subject` dropdown, `Lecturer Name`, `Classroom / Lab`. Buttons: `Cancel`, `Remove Slot`, `Save Slot`.

#### 8. `AnalyticsScreen` (`lib/screens/super_admin/analytics_screen.dart`)
- **AppBar:** `Analytics` + Refresh icon button.
- **Body:**
  1. `Attendance Trend (Last 7 Days)` — Bar chart
  2. `Students by Department` — Bar chart (`HND IT`, `HND E`, `HND A`)
  3. `Student Status` — Summary stat cards row (`Active`, `Inactive`, `Graduated`, etc.)

#### 9. `IdCardHubScreen` (`lib/screens/super_admin/id_card_hub_screen.dart`)
- **AppBar:** `Generate ID Cards`
- **Top Gradient Panel (`Select Department & Year`):** `Department` dropdown, `Academic Year` dropdown (2 years for IT/E, 4 years for HND A), `Load Students` button.
- **Body:** Summary bar (`{Dept} — {Year}`, `{N} students`), year-grouped list of student cards (photo/initials, index badge, Name, Reg No, Year badge, optional `Training` badge, Download CR80 PDF button, Print button).
- **Bottom FABs (when loaded):** `Save PDF ({N})` and `Print ({N})`.

---

### C. Department Admin Screens

#### 10. `DeptDashboardScreen` (`lib/screens/dept_admin/dept_dashboard_screen.dart`)
- **AppBar:** `{deptName} Dashboard` + Refresh & Logout icon buttons.
- **Welcome Card:** `Welcome, {adminName}!`, `Department: {deptName}`.
- **Overview Section (`{deptName} Enrollment Overview`):** Stat cards (`1st Year`, `2nd Year`, plus `3rd Year` & `4th Year` if `HND A`, `Training`, `Graduated`, `Total`).
- **Quick Actions (`Management & Profile Scanning`, 2-column Grid, 6 cards):**
  1. `Training Hub` → `TrainingHubScreen`
  2. `Register Student` → `RegisterStudentScreen`
  3. `Face Match / Scan` → `FaceScanScreen`
  4. `Scan Student QR` → `QrScannerScreen`
  5. `View Timetables` → `TimetableManagementScreen(isReadOnly: true)`
  6. `Student List` → `StudentListScreen`

---

### D. Shared, Student, Attendance & Training Screens

#### 11. `StudentListScreen` (`lib/screens/student_list_screen.dart`)
- **AppBar:** `{dept} Students` or `Registered Students` + Refresh icon.
- **Body:** Search bar (`Search by name or reg number...`), student count badge, pull-to-refresh list of student cards (avatar, Name, Reg No, Department & Year, Academic Status pill, Edit icon).
- **Navigation:** Tap card → `StudentProfileScreen`.
- **Dialog — `Edit Student`:** `Full Name`, `Registration Number`, `Department` dropdown (locked for Dept Admin). Buttons: `Cancel`, `Save Changes`.

#### 12. `RegisterStudentScreen` (`lib/screens/register_student_screen.dart`)
- **AppBar:** `Register Student`
- **Sections:**
  1. **Photo & Face Registration:** Circular avatar preview, `Take Profile Photo` button, `Extract & Register Face` button, `Face Data Captured ✓` chip.
  2. **Personal Information:** `Full Name`, `NIC Number`, `Select DOB` date button, `Gender` dropdown, `Phone Number`, `Email Address`, `Address`.
  3. **Academic Details:** `Registration Number`, `Course Join Date` picker, `Department` dropdown, `Student Status` dropdown, `Study Mode (Attendance Stream)` dropdown (`Full-Time (Regular Weekday)` / `Part-Time (Weekend / Evening)`).
  4. **Emergency Contact:** `Guardian/Parent Name`, `Emergency Phone Number`.
- **Actions:** `Save Student Record` button; `Capture More Samples` dialog (`Use Current Only`, `Capture More`).

#### 13. `StudentProfileScreen` (`lib/screens/dept_admin/student_profile_screen.dart`)
- **AppBar:** `Student Details` + `View QR Code` & `Print Student Details` icon buttons.
- **Cards:**
  1. **CV Header Card:** Photo/initials, Name, Reg No, chips (Dept, Year, Semester), `PRINT DETAILS` & `PRINT ID CARD` buttons.
  2. **Attendance & Exam Eligibility:** Attendance %, `EXAM ELIGIBLE (≥ 80%)` / `BARRED (< 80%)` badge, progress bar, `Classes Attended`, `SLIATE 80% Rule`.
  3. **Academic Progression & Standing:** Official status, programme/study mode badge, optional repeat warning box, `View Full Academic Progress & Transcript` → `StudentAcademicProgressScreen`, `Evaluate Progression & Results` button (opens standing evaluation dialog with optional `Promote to Next Semester`).
  4. **Industrial / In-Plant Training:** Status badge, organisation & supervisor info, progress bar, `Open Industrial Training Hub` → `TrainingHubScreen`.
  5. **Personal Details:** `NIC Number`, `Gender`, `Date of Birth`, `Age`.
  6. **Contact Information:** `Phone Number`, `Email Address`, `Home Address`.
  7. **Emergency & Academic Info:** `Guardian Name`, `Emergency Contact`, `Admission Date`, `Batch`, `Academic Year`, `Current Semester`, `Academic Status`.

#### 14. `FaceScanScreen` (`lib/screens/face_scan_screen.dart`)
- **AppBar:** `Biometric Profile Lookup`
- **Body:** Large camera/scanner frame container with corner brackets, status banner, bottom button `START BIOMETRIC SCAN` / `PROCESSING EMBEDDINGS...`.
- **Dialogs:** Match result dialog (Student Name, Attendance Recorded/Already Checked-In badge, Reg No, Dept, Confidence %, `View Full Student Profile`, `View Exam Results`, `Scan Next Student`); Web mock mode student picker dialog.

#### 15. `QrScannerScreen` (`lib/screens/dept_admin/qr_scanner_screen.dart`)
- **AppBar:** `Scan Student QR`
- **Body:** Full-screen camera feed with green square scan frame and bottom pill `Align QR code inside the frame`.
- **Dialog (on scan):** Student Name, Attendance Recorded/Already Checked-In banner, Reg No, Dept, `View Student Profile`, `View Exam Results`, `Scan Next Code`.

#### 16. `CameraCaptureScreen` (`lib/screens/camera_capture_screen.dart`)
- **AppBar:** `Capture Photo` + `Switch Camera` icon button.
- **Body:** Full-screen live camera preview + bottom overlay with camera label (`Front Camera` / `Back Camera`) and `Capture` button.

#### 17. `StudentQrScreen` (`lib/screens/shared/student_qr_screen.dart`)
- **AppBar:** `Student QR Code`
- **Body:** Centered Student Name, Reg No, QR code card, and `Share QR Data` button.

#### 18. `StudentResultsViewer` (`lib/screens/shared/student_results_viewer.dart`)
- **AppBar:** `Examination Results` + `Print Result Sheet` icon button.
- **Body:** Horizontal semester `ChoiceChip` bar (`Semester 1–4` or `1–8`), Institute header card (`ADVANCED TECHNOLOGICAL INSTITUTE - SAMANTHURAI` + student details), Grades Table (`Subject`, `Marks`, `Grade`, `Status`, `GPA`).

#### 19. `StudentAcademicProgressScreen` (`lib/screens/student/student_academic_progress_screen.dart`)
- **AppBar:** `Academic Progress & Completion` + Refresh icon.
- **Body:**
  1. Student banner (initials, Name, Reg No/Dept/Study Mode, Batch/Year/Semester/Specialisation chips)
  2. Completion Hero Card (circular % indicator, `PROGRAMME COMPLETED` / `COMPLETION PENDING`)
  3. 4-tile Summary Grid (`Required`, `Passed`, `Repeats`, `Remaining`)
  4. `Outstanding Coursework & Training` card
  5. `SEMESTER-WISE CURRICULUM AUDIT` (`ExpansionTile` per semester with subject status badges + `Elective`/`Compulsory` tags)

#### 20. `TrainingHubScreen` (`lib/screens/training/training_hub_screen.dart`)
- **AppBar:** `Industrial Training Hub` with 4 scrollable tabs: `Active Placements (N)`, `Eligible Students (N)`, `Review & Diaries (N)`, `Completed (N)`.
- **Filter Header:** Search (`Search by student name or reg no...`) + Department dropdown (`All Departments`, `HND IT`, `HND E`, `HND A`).
- **Tab Views:**
  - Placement cards (`Active`, `Review & Diaries`, `Completed`): Student Name, Reg No, Programme/Mode, Status badge, Organisation, Supervisor, progress bar, buttons: `Diaries (N)`, `Reports (N)`, `Sign Off Training`.
  - Eligible cards: Student info + `Eligible for 6-Month Training` badge + `Assign` button.
- **FAB:** `Register Placement`
- **Dialogs:**
  1. `Register Training Placement` (`Select Eligible Student`, `Organisation / Company Name *`, `Organisation Address`, `Industry Sector`, `Company Supervisor Name *`, `Supervisor Phone`, `Supervisor Email`, `Placement Start Date` picker)
  2. `Weekly Diaries` (`N / 24 weeks`, `Log Week Entry` button, diary list with Approve icon)
  3. `Log Week N Diary Entry` (`Tasks Undertaken this Week *`, `Skills & Tools Used`)
  4. `Training Reports` (`Submitted Reports: N`, `Submit Report` button, report list)
  5. `Submit Training Report` (`Report Title *`, `Report Type` dropdown: `Monthly Progress Report`, `Mid-Term Progress Report`, `Final Comprehensive Report`)
  6. `Sign Off Training` (`Evaluation Score (0 - 100) *`, `Final Grade` dropdown: `Distinction (≥75)`, `Merit (65-74)`, `Pass (50-64)`, `Fail (<50)`, `ATI Sign-Off Remarks`, button `Verify & Complete Training`)
