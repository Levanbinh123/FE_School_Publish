class ApiConstants {
  static const String baseUrl =
      'https://subatomic-pound-botch.ngrok-free.dev/api';

  static const String login = '$baseUrl/auth/login';

  static const String logout = '$baseUrl/auth/logout';

  static const String students = '$baseUrl/admin/Students';

  static const String studentCount = '$students/count';

  static const String enrollStudents = '$baseUrl/Students/enroll-students';
  //grade
  static const String grades = '$baseUrl/Grades';
  //class
  static const String classes = '$baseUrl/admin/Class';
  //session
  //class
  static const String sessions = '$baseUrl/admin/sessions';
  // Endpoint học phí.
  static const String tuitionRates = '$baseUrl/admin/tuition-rates';
  static const String majors = '$baseUrl/admin/majors';

  // Quản lý môn học
  static const String subjects = '$baseUrl/admin/Subjects';

  // Gán môn học vào ngành
  static const String majorSubjects = '$baseUrl/admin/major-subjects';
  //
  static const String teachers = '$baseUrl/admin/teacher';
  static const String teachersCountUrl = '$teachers/count';
  static String addTeachersToSessionUrl(int sessionId) {
    return '$teachers/session?sessionId=$sessionId';
  }

  static const String studyPeriods = '$baseUrl/admin/study-periods';
  static const String activeStudyPeriods = '$studyPeriods/active';
  static const String schedules = '$baseUrl/Schedule';
}
