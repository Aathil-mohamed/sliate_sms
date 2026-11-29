/// Official Curriculum Subject Model for SLIATE ATI Programmes.
/// Stores academic subjects, course classifications (compulsory/elective/specialisation),
/// credits, and semester placement.
class CurriculumSubject {
  final String id;
  final String code; // e.g. 'HNDIT1012', 'ENGL1101', 'HNDA1101'
  final String name; // e.g. 'Visual Application Programming'
  final String programmeCode; // 'HNDIT', 'HNDE', 'HNDA'
  final String department; // 'HND IT', 'HND E', 'HND A'
  final int semesterNumber; // 1 to 8
  final int academicYear; // 1 to 4
  final bool isCompulsory;
  final bool isElective;
  final String? specialisation; // 'English Language Teaching', 'Journalism', 'Translation', or null
  final int credits;
  final String syllabusVersion;

  CurriculumSubject({
    required this.id,
    required this.code,
    required this.name,
    required this.programmeCode,
    required this.department,
    required this.semesterNumber,
    required this.academicYear,
    this.isCompulsory = true,
    this.isElective = false,
    this.specialisation,
    this.credits = 2,
    this.syllabusVersion = '2024',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'programmeCode': programmeCode,
      'department': department,
      'semesterNumber': semesterNumber,
      'academicYear': academicYear,
      'isCompulsory': isCompulsory,
      'isElective': isElective,
      if (specialisation != null) 'specialisation': specialisation,
      'credits': credits,
      'syllabusVersion': syllabusVersion,
    };
  }

  factory CurriculumSubject.fromMap(String id, Map<String, dynamic> map) {
    return CurriculumSubject(
      id: id,
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      programmeCode: map['programmeCode'] ?? 'HNDIT',
      department: map['department'] ?? 'HND IT',
      semesterNumber: (map['semesterNumber'] as num?)?.toInt() ?? 1,
      academicYear: (map['academicYear'] as num?)?.toInt() ?? 1,
      isCompulsory: map['isCompulsory'] ?? true,
      isElective: map['isElective'] ?? false,
      specialisation: map['specialisation'],
      credits: (map['credits'] as num?)?.toInt() ?? 2,
      syllabusVersion: map['syllabusVersion'] ?? '2024',
    );
  }
}
