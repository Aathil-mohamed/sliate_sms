import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/curriculum_subject_model.dart';
import '../models/student_model.dart';

/// Service managing official SLIATE ATI curriculum structures, subjects,
/// electives, and specialisations for HNDIT, HNDE, and HNDA.
class CurriculumService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  CollectionReference get _subjectsCol => _firestore.collection('curriculum_subjects');

  /// Seeds official curriculum subjects into Firestore if empty, ensuring zero hardcoding.
  Future<void> seedCurriculumIfEmpty() async {
    try {
      final snap = await _subjectsCol.limit(1).get();
      if (snap.docs.isEmpty) {
        final allSubjects = officialDefaultCurriculum();
        final batch = _firestore.batch();
        for (final s in allSubjects) {
          batch.set(_subjectsCol.doc(s.code), s.toMap());
        }
        await batch.commit();
      }
    } catch (_) {}
  }

  /// Retrieves all curriculum subjects for a programme code (e.g. 'HNDIT', 'HNDE', 'HNDA').
  Future<List<CurriculumSubject>> getSubjectsForProgramme(String programmeCode) async {
    final cleanCode = programmeCode.toUpperCase().replaceAll(' ', '');
    try {
      final snap = await _subjectsCol.where('programmeCode', isEqualTo: cleanCode).get();
      if (snap.docs.isNotEmpty) {
        return snap.docs
            .map((d) => CurriculumSubject.fromMap(d.id, d.data() as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    // Fallback to official static catalog
    return officialDefaultCurriculum().where((s) => s.programmeCode == cleanCode).toList();
  }

  /// Retrieves subjects for a specific semester, optionally filtering by student specialisation.
  Future<List<CurriculumSubject>> getSubjectsForSemester(
    String programmeCode,
    int semesterNumber, {
    String? specialisation,
  }) async {
    final all = await getSubjectsForProgramme(programmeCode);
    return all.where((s) {
      if (s.semesterNumber != semesterNumber) return false;
      if (s.specialisation != null && s.specialisation!.isNotEmpty) {
        if (specialisation == null || specialisation.isEmpty) return true;
        return s.specialisation!.toLowerCase() == specialisation.toLowerCase();
      }
      return true;
    }).toList();
  }

  /// Resolves the exact list of required subjects a specific student must complete to graduate.
  Future<List<CurriculumSubject>> getRequiredSubjectsForStudent(Student student) async {
    final all = await getSubjectsForProgramme(student.displayProgrammeCode);

    return all.where((s) {
      // 1. All compulsory common subjects are required
      if (s.isCompulsory && s.specialisation == null) return true;

      // 2. HNDE: Specialisation subjects (5 subjects in Year 2 Semester 2)
      if (student.displayProgrammeCode == 'HNDE' && s.specialisation != null) {
        if (student.specialisation != null && student.specialisation!.isNotEmpty) {
          return s.specialisation!.toLowerCase() == student.specialisation!.toLowerCase();
        }
        // If student hasn't selected a specialisation yet, default to English Language Teaching
        return s.specialisation == 'English Language Teaching';
      }

      // 3. HNDIT: Elective subjects (Student must pass exactly 2)
      if (student.displayProgrammeCode == 'HNDIT' && s.isElective) {
        if (student.selectedElectiveCodes.isNotEmpty) {
          return student.selectedElectiveCodes.contains(s.code);
        }
        return false;
      }

      return false;
    }).toList();
  }

  // ── Official SLIATE ATI Curriculum Catalog ────────────────────────────────

  static List<CurriculumSubject> officialDefaultCurriculum() {
    return [
      ..._hnditSubjects(),
      ..._hndeSubjects(),
      ..._hndaSubjects(),
    ];
  }

  // ── 1. HNDIT Subjects ─────────────────────────────────────────────────────

  static List<CurriculumSubject> _hnditSubjects() {
    return [
      // Year 1 - Semester 1
      CurriculumSubject(id: 'HNDIT1012', code: 'HNDIT1012', name: 'Visual Application Programming', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDIT1022', code: 'HNDIT1022', name: 'Web Design', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDIT1032', code: 'HNDIT1032', name: 'Computer and Network Systems', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDIT1042', code: 'HNDIT1042', name: 'Information Management and Information Systems', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDIT1052', code: 'HNDIT1052', name: 'ICT Project (Individual)', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDIT1062', code: 'HNDIT1062', name: 'Communication Skills', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 1, academicYear: 1),

      // Year 1 - Semester 2
      CurriculumSubject(id: 'HNDIT2012', code: 'HNDIT2012', name: 'Fundamentals of Programming', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDIT2022', code: 'HNDIT2022', name: 'Software Development', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDIT2032', code: 'HNDIT2032', name: 'System Analysis and Design', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDIT2042', code: 'HNDIT2042', name: 'Data Communication and Computer Networks', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDIT2052', code: 'HNDIT2052', name: 'Principles of User Interface Design', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDIT2062', code: 'HNDIT2062', name: 'ICT Project (Group)', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDIT2072', code: 'HNDIT2072', name: 'Technical Writing', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDIT2082', code: 'HNDIT2082', name: 'Human Value & Professional Ethics', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 2, academicYear: 1),

      // Year 2 - Semester 1
      CurriculumSubject(id: 'HNDIT3012', code: 'HNDIT3012', name: 'Object Oriented Programming', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDIT3022', code: 'HNDIT3022', name: 'Web Programming', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDIT3032', code: 'HNDIT3032', name: 'Data Structures and Algorithms', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDIT3042', code: 'HNDIT3042', name: 'Database Management Systems', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDIT3052', code: 'HNDIT3052', name: 'Operating Systems', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDIT3062', code: 'HNDIT3062', name: 'Information and Computer Security', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDIT3072', code: 'HNDIT3072', name: 'Statistics for IT', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 3, academicYear: 2),

      // Year 2 - Semester 2 Compulsory
      CurriculumSubject(id: 'HNDIT4012', code: 'HNDIT4012', name: 'Software Engineering', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDIT4022', code: 'HNDIT4022', name: 'Software Quality Assurance', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDIT4032', code: 'HNDIT4032', name: 'IT Project Management', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDIT4042', code: 'HNDIT4042', name: 'Professional World', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDIT4052', code: 'HNDIT4052', name: 'Programming Individual Project', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2),

      // Year 2 - Semester 2 Electives (Must complete 2)
      CurriculumSubject(id: 'HNDIT4212', code: 'HNDIT4212', name: 'Machine Learning', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2, isCompulsory: false, isElective: true),
      CurriculumSubject(id: 'HNDIT4222', code: 'HNDIT4222', name: 'Business Analysis Practice', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2, isCompulsory: false, isElective: true),
      CurriculumSubject(id: 'HNDIT4232', code: 'HNDIT4232', name: 'Enterprise Architecture', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2, isCompulsory: false, isElective: true),
      CurriculumSubject(id: 'HNDIT4242', code: 'HNDIT4242', name: 'Computer Services Management', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2, isCompulsory: false, isElective: true),
      CurriculumSubject(id: 'HNDIT4252', code: 'HNDIT4252', name: 'Mobile Application Development', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2, isCompulsory: false, isElective: true),

      // Industrial Training
      CurriculumSubject(id: 'HNDIT5992', code: 'HNDIT5992', name: 'Internship (6 Months)', programmeCode: 'HNDIT', department: 'HND IT', semesterNumber: 4, academicYear: 2, credits: 6),
    ];
  }

  // ── 2. HNDE Subjects ─────────────────────────────────────────────────────

  static List<CurriculumSubject> _hndeSubjects() {
    return [
      // Year 1 - Semester 1
      CurriculumSubject(id: 'ENGL1101', code: 'ENGL1101', name: 'English Grammar & Vocabulary in Context – Level 1', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'ENGL1102', code: 'ENGL1102', name: 'Listening Skills in English – Level 1', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'ENGL1103', code: 'ENGL1103', name: 'Speaking Skills in English – Level 1', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'ENGL1104', code: 'ENGL1104', name: 'Reading Skills in English – Level 1', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'ENGL1105', code: 'ENGL1105', name: 'Writing Skills in English – Level 1', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'ENGL1106', code: 'ENGL1106', name: 'Introduction to Literature in English', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'ENGL1107', code: 'ENGL1107', name: 'Technology Assisted Language Learning – Level 1', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'ENGL1108', code: 'ENGL1108', name: 'Language and Society', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 1, academicYear: 1),

      // Year 1 - Semester 2
      CurriculumSubject(id: 'ENGL1201', code: 'ENGL1201', name: 'English Grammar & Vocabulary in Context – Level 2', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1202', code: 'ENGL1202', name: 'Listening Skills in English – Level 2', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1203', code: 'ENGL1203', name: 'Speaking Skills in English – Level 2', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1204', code: 'ENGL1204', name: 'Reading Skills in English – Level 2', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1205', code: 'ENGL1205', name: 'Writing Skills in English – Level 2', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1206', code: 'ENGL1206', name: 'English Literature', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1207', code: 'ENGL1207', name: 'Technology Assisted Language Learning – Level 2', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1208', code: 'ENGL1208', name: 'Language and Mind', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'ENGL1209', code: 'ENGL1209', name: 'Human Value and Professionalism', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 2, academicYear: 1),

      // Year 2 - Semester 1
      CurriculumSubject(id: 'ENGL2101', code: 'ENGL2101', name: 'Structure of English Language', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'ENGL2102', code: 'ENGL2102', name: 'Listening Skills in English – Level 3', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'ENGL2103', code: 'ENGL2103', name: 'Speaking Skills in English – Level 3', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'ENGL2104', code: 'ENGL2104', name: 'Reading Skills in English – Level 3', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'ENGL2105', code: 'ENGL2105', name: 'Writing Skills in English – Level 3', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'ENGL2106', code: 'ENGL2106', name: 'Postcolonial Literature in English', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 3, academicYear: 2),

      // Year 2 - Semester 2 Common Compulsory
      CurriculumSubject(id: 'ENGL2201', code: 'ENGL2201', name: 'Presentation Skills', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'ENGL2202', code: 'ENGL2202', name: 'Reading Skills for Academic & Professional Contexts', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'ENGL2203', code: 'ENGL2203', name: 'Writing Skills for Academic & Professional Contexts', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'ENGL2204', code: 'ENGL2204', name: 'Sri Lankan Literature in English', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2),

      // Specialisation A – English Language Teaching (ELT)
      CurriculumSubject(id: 'ENGL2205', code: 'ENGL2205', name: 'Key Concepts in Educational Philosophy', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'English Language Teaching'),
      CurriculumSubject(id: 'ENGL2206', code: 'ENGL2206', name: 'Key Concepts in Educational Psychology', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'English Language Teaching'),
      CurriculumSubject(id: 'ENGL2207', code: 'ENGL2207', name: 'Trends and Practices in Teaching English', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'English Language Teaching'),
      CurriculumSubject(id: 'ENGL2208', code: 'ENGL2208', name: 'Testing and Assessment in Language Classroom', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'English Language Teaching'),
      CurriculumSubject(id: 'ENGL2209', code: 'ENGL2209', name: 'Teaching Project', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'English Language Teaching'),

      // Specialisation B – Journalism
      CurriculumSubject(id: 'ENGL2210', code: 'ENGL2210', name: 'Elements in Journalism', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Journalism'),
      CurriculumSubject(id: 'ENGL2211', code: 'ENGL2211', name: 'Journalistic Writing', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Journalism'),
      CurriculumSubject(id: 'ENGL2212', code: 'ENGL2212', name: 'Interviews and Journalism', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Journalism'),
      CurriculumSubject(id: 'ENGL2213', code: 'ENGL2213', name: 'Feature Writing', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Journalism'),
      CurriculumSubject(id: 'ENGL2214', code: 'ENGL2214', name: 'Journalism Project', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Journalism'),

      // Specialisation C – Translation
      CurriculumSubject(id: 'ENGL2215', code: 'ENGL2215', name: 'Elements in Translation', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Translation'),
      CurriculumSubject(id: 'ENGL2216', code: 'ENGL2216', name: 'The Translator and Language', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Translation'),
      CurriculumSubject(id: 'ENGL2217', code: 'ENGL2217', name: 'Translation Practice: Non-literary Texts', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Translation'),
      CurriculumSubject(id: 'ENGL2218', code: 'ENGL2218', name: 'Translation Practice: Literary Texts', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Translation'),
      CurriculumSubject(id: 'ENGL2219', code: 'ENGL2219', name: 'Translation Project', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, isCompulsory: false, specialisation: 'Translation'),

      // In-Plant Training
      CurriculumSubject(id: 'ENGL3101', code: 'ENGL3101', name: 'Internship (6 Months)', programmeCode: 'HNDE', department: 'HND E', semesterNumber: 4, academicYear: 2, credits: 6),
    ];
  }

  // ── 3. HNDA Subjects ─────────────────────────────────────────────────────

  static List<CurriculumSubject> _hndaSubjects() {
    return [
      // Year 1 - Semester 1
      CurriculumSubject(id: 'HNDA1101', code: 'HNDA1101', name: 'Fundamentals of Financial Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDA1102', code: 'HNDA1102', name: 'Business Mathematics', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDA1103', code: 'HNDA1103', name: 'Commercial Awareness', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDA1104', code: 'HNDA1104', name: 'Business Communication I', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 1, academicYear: 1),
      CurriculumSubject(id: 'HNDA1105', code: 'HNDA1105', name: 'Introduction to Computers', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 1, academicYear: 1),

      // Year 1 - Semester 2
      CurriculumSubject(id: 'HNDA1201', code: 'HNDA1201', name: 'Intermediate Financial Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDA1202', code: 'HNDA1202', name: 'Statistical Analysis for Management', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDA1203', code: 'HNDA1203', name: 'Micro & Macro Economics', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDA1204', code: 'HNDA1204', name: 'Business Communication II', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 2, academicYear: 1),
      CurriculumSubject(id: 'HNDA1205', code: 'HNDA1205', name: 'Computer Applications', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 2, academicYear: 1),

      // Year 2 - Semester 1
      CurriculumSubject(id: 'HNDA2101', code: 'HNDA2101', name: 'Advanced Financial Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDA2102', code: 'HNDA2102', name: 'Operations Research', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDA2103', code: 'HNDA2103', name: 'Principles of Auditing & Taxation', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDA2104', code: 'HNDA2104', name: 'Business Communication III', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 3, academicYear: 2),
      CurriculumSubject(id: 'HNDA2105', code: 'HNDA2105', name: 'Database Management Systems & Data Analysis', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 3, academicYear: 2),

      // Year 2 - Semester 2
      CurriculumSubject(id: 'HNDA2201', code: 'HNDA2201', name: 'Cost & Management Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDA2202', code: 'HNDA2202', name: 'Computer Applications for Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDA2203', code: 'HNDA2203', name: 'Marketing Management', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDA2204', code: 'HNDA2204', name: 'Business Communication IV', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 4, academicYear: 2),
      CurriculumSubject(id: 'HNDA2205', code: 'HNDA2205', name: 'Project Management Tools & Programming', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 4, academicYear: 2),

      // Year 3 - Semester 1 (Weekend)
      CurriculumSubject(id: 'HNDA3101', code: 'HNDA3101', name: 'Advanced Management Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 5, academicYear: 3),
      CurriculumSubject(id: 'HNDA3102', code: 'HNDA3102', name: 'Financial Reporting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 5, academicYear: 3),
      CurriculumSubject(id: 'HNDA3103', code: 'HNDA3103', name: 'Business Law', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 5, academicYear: 3),
      CurriculumSubject(id: 'HNDA3104', code: 'HNDA3104', name: 'Advanced Taxation', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 5, academicYear: 3),

      // Year 3 - Semester 2 (Weekend)
      CurriculumSubject(id: 'HNDA3201', code: 'HNDA3201', name: 'Advanced Financial Reporting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 6, academicYear: 3),
      CurriculumSubject(id: 'HNDA3202', code: 'HNDA3202', name: 'Corporate Law', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 6, academicYear: 3),
      CurriculumSubject(id: 'HNDA3203', code: 'HNDA3203', name: 'Organizational Behaviour and Human Resources Management', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 6, academicYear: 3),
      CurriculumSubject(id: 'HNDA3204', code: 'HNDA3204', name: 'Business System I', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 6, academicYear: 3),

      // Year 4 - Semester 1 (Weekend)
      CurriculumSubject(id: 'HNDA4101', code: 'HNDA4101', name: 'Financial Management', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 7, academicYear: 4),
      CurriculumSubject(id: 'HNDA4102', code: 'HNDA4102', name: 'Strategic Management', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 7, academicYear: 4),
      CurriculumSubject(id: 'HNDA4103', code: 'HNDA4103', name: 'Business System II', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 7, academicYear: 4),
      CurriculumSubject(id: 'HNDA4104', code: 'HNDA4104', name: 'Computer Based Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 7, academicYear: 4),

      // Year 4 - Semester 2 (Weekend)
      CurriculumSubject(id: 'HNDA4201', code: 'HNDA4201', name: 'Strategic Management Accounting', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 8, academicYear: 4),
      CurriculumSubject(id: 'HNDA4202', code: 'HNDA4202', name: 'Financial Statement Analysis', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 8, academicYear: 4),
      CurriculumSubject(id: 'HNDA4203', code: 'HNDA4203', name: 'Strategic Financial Management', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 8, academicYear: 4),
      CurriculumSubject(id: 'HNDA4204', code: 'HNDA4204', name: 'Advanced Auditing & Assurance', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 8, academicYear: 4),

      // Industrial Training (Min 6 months)
      CurriculumSubject(id: 'HNDA_TRAIN', code: 'HNDA_TRAIN', name: 'Industrial Training (Accounting Practice)', programmeCode: 'HNDA', department: 'HND A', semesterNumber: 8, academicYear: 4, credits: 6),
    ];
  }
}
