/// Application-wide constants, enums, and configuration values.
class AppConstants {
  static const String appName = 'SLIATE SMS';
  static const String instituteName = 'SLIATE';
  static const String instituteFullName =
      'Sri Lanka Institute of Advanced Technological Education';
  static const String appVersion = '2.0.0';
}

/// The three departments at SLIATE
enum AppDepartment {
  hndIT('HND IT'),
  hndE('HND E'),
  hndA('HND A');

  const AppDepartment(this.displayName);
  final String displayName;

  static AppDepartment? fromString(String? value) {
    if (value == null) return null;
    for (final e in AppDepartment.values) {
      if (e.displayName == value) return e;
    }
    return null; // Unknown department — do NOT fall back to hndIT
  }

  static List<String> get allNames =>
      AppDepartment.values.map((e) => e.displayName).toList();
}

/// Academic year within a department
enum AcademicYear {
  firstYear('First Year'),
  secondYear('Second Year'),
  thirdYear('Third Year'),
  fourthYear('Fourth Year');

  const AcademicYear(this.displayName);
  final String displayName;

  static AcademicYear? fromString(String? value) {
    if (value == null) return null;
    for (final e in AcademicYear.values) {
      if (e.displayName == value) return e;
    }
    return AcademicYear.firstYear;
  }

  static List<String> get allNames =>
      AcademicYear.values.map((e) => e.displayName).toList();
}

/// Student enrollment status
enum StudentStatus {
  active('Active'),
  inactive('Inactive'),
  graduated('Graduated');

  const StudentStatus(this.displayName);
  final String displayName;

  static StudentStatus fromString(String? value) {
    for (final e in StudentStatus.values) {
      if (e.displayName == value) return e;
    }
    return StudentStatus.active;
  }

  static List<String> get allNames =>
      StudentStatus.values.map((e) => e.displayName).toList();
}

/// Admin role in the system
enum AdminRole {
  superAdmin('superAdmin', 'Super Admin'),
  deptAdmin('deptAdmin', 'Department Admin');

  const AdminRole(this.value, this.displayName);
  final String value;
  final String displayName;

  static AdminRole fromString(String? value) {
    for (final e in AdminRole.values) {
      if (e.value == value) return e;
    }
    return AdminRole.deptAdmin;
  }
}

/// Gender options
class GenderOptions {
  static const List<String> all = ['Male', 'Female', 'Other'];
}
