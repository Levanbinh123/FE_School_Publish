import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import 'api_client.dart';
import 'models.dart';

/// Toàn bộ lời gọi tới API backend SchoolProject (ASP.NET Core).
class SchoolApi {
  SchoolApi._();

  static final SchoolApi instance = SchoolApi._();
  final ApiClient _c = ApiClient.instance;

  // ======================= AUTH =======================

  Future<UserSession> login(String email, String password) async {
    final res = await _c.post(
      '/api/auth/login',
      body: {'email': email, 'password': password},
    );

    return UserSession.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<void> logout() async {
    try {
      await _c.post('/api/auth/logout');
    } catch (_) {
      // Token vẫn bị xoá phía app dù server báo lỗi.
    }
  }

  // ======================= LỊCH =======================

  Future<List<ScheduleItem>> mySchedule({bool includeHistory = false}) async {
    final response = await _c.get(
      '/api/Schedule/my',
      query: includeHistory ? {'includeHistory': true} : null,
    );
    return asList(response).map(ScheduleItem.fromJson).toList();
  }

  Future<List<ScheduleItem>> myTeachingSchedule() async =>
      asList(await _c.get('/api/Schedule/my-teaching'))
          .map(ScheduleItem.fromJson)
          .toList();

  // ======================= STUDENT =======================

  Future<List<StudentScoreViewModel>> myScores() async =>
      asList(await _c.get('/api/student/scores'))
          .map(StudentScoreViewModel.fromJson)
          .toList();

  Future<List<AttendanceItem>> myAttendance() async =>
      asList(await _c.get('/api/student/attendance'))
          .map(AttendanceItem.fromJson)
          .toList();

  Future<List<AssignmentItem>> myAssignments() async =>
      asList(await _c.get('/api/student/assignments'))
          .map(AssignmentItem.fromJson)
          .toList();

  Future<AssignmentItem> myAssignment(int id) async => AssignmentItem.fromJson(
    Map<String, dynamic>.from(await _c.get('/api/student/assignments/$id')),
  );

  Future<String> submitAssignment(int id, String filePath) async {
    final res = await _c.multipart(
      'POST',
      '/api/student/assignments/$id/submit',
      fileField: 'File',
      filePath: filePath,
    );

    return (res is Map ? res['message'] : null) ?? 'Nộp bài thành công';
  }

  Future<String> submitAssignmentBytes(
    int id, {
    required Uint8List fileBytes,
    required String fileName,
  }) async {
    final res = await _c.multipart(
      'POST',
      '/api/student/assignments/$id/submit',
      fileField: 'File',
      fileBytes: fileBytes,
      fileName: fileName,
    );

    return (res is Map ? res['message'] : null) ?? 'Nộp bài thành công';
  }

  Future<SessionItem?> currentActiveSession() async {
    final allSessions = await sessions();

    final activeSessions = allSessions
        .where((session) => session.status == 1)
        .toList();

    if (activeSessions.isEmpty) return null;

    activeSessions.sort((a, b) => b.start.compareTo(a.start));

    return activeSessions.first;
  }

  // ======================= HỌC PHÍ SINH VIÊN =======================

  Future<List<FeeItem>> myFees() async =>
      asList(unwrapData(await _c.get('/api/student/fees')))
          .map(FeeItem.fromJson)
          .toList();

  Future<void> uploadStudentPaymentEvidence(
    int feeId,
    Uint8List bytes,
    String name,
  ) async {
    await _c.multipart(
      'POST',
      '/api/student/fees/$feeId/payment-evidence',
      fileField: 'file',
      fileBytes: bytes,
      fileName: name,
    );
  }

  Future<Uint8List> downloadStudentPaymentEvidence(int feeId) =>
      _c.downloadBytes('/api/student/fees/$feeId/payment-evidence');

  Future<String> createVnPayUrl(int feeId) async {
    final res = await _c.post('/api/student/fees/$feeId/payment/vnpay');

    final url = res is Map ? res['paymentUrl'] : null;

    if (url == null) {
      throw ApiException('Không nhận được link thanh toán VNPay.');
    }

    return url as String;
  }

  Future<String> createSePayUrl(int feeId) async {
    final res = await _c.post('/api/payment/sepay/create/$feeId');

    if (res is! Map) {
      throw ApiException('API SePay trả về dữ liệu không hợp lệ: $res');
    }

    final data = Map<String, dynamic>.from(res);
    final nestedData = data['data'];

    if (nestedData is Map) {
      data.addAll(Map<String, dynamic>.from(nestedData));
    }

    final rawUrl = data['checkoutUrl'] ?? data['paymentUrl'] ?? data['url'];

    if (rawUrl is! String || rawUrl.trim().isEmpty) {
      throw ApiException(
        'Không tìm thấy URL thanh toán SePay. Phản hồi API: $res',
      );
    }

    final uri = Uri.tryParse(rawUrl.trim());

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      throw ApiException('URL thanh toán SePay không hợp lệ: $rawUrl');
    }

    return uri.toString();
  }

  ///diem danh
  // ============================================================
  // TEACHER: ĐIỂM DANH
  // ============================================================

  /// Lấy danh sách sinh viên cần điểm danh theo lịch học và ngày học.
  /// GET /api/teacher/attendance/schedule/{scheduleId}/students
  Future<List<AttendanceStudent>> studentsForAttendance(
    int scheduleId,
    DateTime date,
  ) async {
    if (scheduleId <= 0) {
      throw ApiException('Mã lịch học không hợp lệ.');
    }

    final res = await _c.get(
      '/api/teacher/attendance/schedule/$scheduleId/students',
      query: {'date': DateFormat('yyyy-MM-dd').format(date)},
    );

    dynamic list = res;

    if (res is Map) {
      list = res['students'] ?? res['data'] ?? res['Students'] ?? res['Data'];
    }

    return asList(list)
        .map((json) => AttendanceStudent.fromJson(json))
        .toList();
  }

  /// Lưu điểm danh hàng loạt.
  /// POST /api/teacher/attendance/bulk
  Future<String> saveBulkAttendance(
    int scheduleId,
    DateTime date,
    List<AttendanceStudent> students,
  ) async {
    if (scheduleId <= 0) {
      throw ApiException('Mã lịch học không hợp lệ.');
    }

    if (students.isEmpty) {
      throw ApiException('Danh sách điểm danh đang trống.');
    }

    final res = await _c.post(
      '/api/teacher/attendance/bulk',
      body: {
        'scheduleId': scheduleId,
        'date': DateFormat('yyyy-MM-dd').format(date),
        'attendances': students.map((student) {
          return {
            'enrollId': student.enrollId,
            'present': student.present,
            'note': student.note.trim().isEmpty ? null : student.note.trim(),
          };
        }).toList(),
      },
    );

    return _msg(res, 'Đã lưu điểm danh thành công.');
  }
  // ======================= ĐĂNG KÝ HỌC PHẦN =======================

  Future<List<ClassSessionItem>> availableClassSessions(int sessionId) async {
    final res = await _c.get(
      '/api/student/registration/class-sessions',
      query: {'sessionId': sessionId},
    );

    print('========== AVAILABLE CLASS SESSIONS ==========');
    print('RAW RESPONSE: $res');

    final data = unwrapData(res);

    print('UNWRAPPED DATA: $data');

    final list = asList(data);

    for (final item in list) {
      print('CLASS SESSION JSON: $item');
    }

    final result = list.map(ClassSessionItem.fromJson).toList();

    print('TOTAL CLASS SESSIONS: ${result.length}');
    print('==============================================');

    return result;
  }

  Future<List<EnrollItem>> myEnrollments(int sessionId) async => asList(
    unwrapData(
      await _c.get(
        '/api/student/registration/my-subjects',
        query: {'sessionId': sessionId},
      ),
    ),
  ).map(EnrollItem.fromJson).toList();

  Future<String> registerClassSession(int classSessionId) async {
    final res = await _c.post(
      '/api/student/registration',
      body: {'classSessionId': classSessionId},
    );

    return _msg(res, 'Đăng ký lớp học thành công.');
  }

  Future<String> cancelRegistration(int classSessionId) async {
    final res = await _c.delete(
      '/api/student/registration',
      body: {'classSessionId': classSessionId},
    );

    return _msg(res, 'Hủy đăng ký lớp học thành công.');
  }

  // ======================= TEACHER: BÀI TẬP =======================

  Future<List<AssignmentItem>> teacherAssignments() async =>
      asList(await _c.get('/api/teacher/assignments'))
          .map(AssignmentItem.fromJson)
          .toList();

  Future<List<TeacherClassSession>> teacherClassSessions() async =>
      asList(await _c.get('/api/teacher/assignments/class-sessions'))
          .map(TeacherClassSession.fromJson)
          .toList();

  Future<List<TeacherStudent>> classSessionStudents(int classSessionId) async =>
      asList(
        await _c.get(
          '/api/teacher/assignments/class-sessions/$classSessionId/students',
        ),
      ).map(TeacherStudent.fromJson).toList();

  Map<String, String> _assignmentFields({
    required String title,
    required String description,
    required DateTime dueDate,
    required int classSessionId,
    required int type,
  }) => {
    'AssignmentJson': jsonEncode({
      'title': title,
      'description': description,
      'dueDate': dueDate.toIso8601String(),
      'classSessionId': classSessionId,
      'type': type,
    }),
  };

  Future<void> createAssignment({
    required String title,
    required String description,
    required DateTime dueDate,
    required int classSessionId,
    required int type,
    Uint8List? fileBytes,
    String? fileName,
    String? filePath,
  }) async {
    await _c.multipart(
      'POST',
      '/api/teacher/assignments',
      fields: _assignmentFields(
        title: title,
        description: description,
        dueDate: dueDate,
        classSessionId: classSessionId,
        type: type,
      ),
      fileField: 'File',
      fileBytes: fileBytes,
      fileName: fileName,
      filePath: filePath,
    );
  }

  Future<void> deleteAssignment(int id) =>
      _c.delete('/api/teacher/assignments/$id');

  Future<List<SubmissionItem>> submissions(int assignmentId) async =>
      asList(await _c.get('/api/teacher/assignments/$assignmentId/submissions'))
          .map(SubmissionItem.fromJson)
          .toList();

  Future<AssignmentSummary> assignmentSummary(int assignmentId) async =>
      AssignmentSummary.fromJson(
        Map<String, dynamic>.from(
          await _c.get('/api/teacher/assignments/$assignmentId/summary'),
        ),
      );

  Future<void> gradeSubmission(int submissionId, double score) => _c.put(
    '/api/teacher/submissions/$submissionId/grade',
    body: {'score': score},
  );

  // ============================================================
  // TEACHER: CẤU HÌNH TÍNH ĐIỂM THEO LỚP HỌC PHẦN
  // ============================================================

  // ============================================================
  // TEACHER - GET ALL SCORES
  // ============================================================

  Future<List<StudentScoreViewModel>> teacherScores() async {
    final res = await _c.get('/api/teacher/scores');

    return asList(res)
        .map((json) => StudentScoreViewModel.fromJson(json))
        .toList();
  }

  // ============================================================
  // TEACHER - CREATE DRAFT SCORE
  // POST: api/teacher/scores
  // ============================================================

  Future<String> createDraftScore(int enrollId) async {
    if (enrollId <= 0) {
      throw ApiException('Mã đăng ký học phần không hợp lệ.');
    }

    final res = await _c.post(
      '/api/teacher/scores',
      body: {'enrollId': enrollId},
    );

    return _msg(res, 'Tạo bảng điểm tạm tính thành công.');
  }

  // ============================================================
  // TEACHER - FINALIZE SCORE
  // PUT: api/teacher/scores/{id}
  // ============================================================

  Future<String> finalizeScore(int scoreId, int enrollId) async {
    if (scoreId <= 0) {
      throw ApiException('Mã bảng điểm không hợp lệ.');
    }

    if (enrollId <= 0) {
      throw ApiException('Mã đăng ký học phần không hợp lệ.');
    }

    final res = await _c.put(
      '/api/teacher/scores/$scoreId',
      body: {'enrollId': enrollId},
    );

    return _msg(res, 'Tổng kết điểm thành công.');
  }

  ///
  Future<GradeConfiguration> gradeConfiguration(int classSessionId) async {
    if (classSessionId <= 0) {
      throw ApiException('Mã lớp học phần không hợp lệ.');
    }

    final res = await _c.get(
      '/api/teacher/grade-configurations/class-session/$classSessionId',
    );

    if (res is! Map) {
      throw ApiException('Dữ liệu cấu hình điểm không hợp lệ.');
    }

    return GradeConfiguration.fromJson(Map<String, dynamic>.from(res));
  }

  Future<GradeConfiguration> createGradeConfiguration({
    required int classSessionId,
    required double attendanceWeight,
    required double quizWeight,
    required double midtermWeight,
    required double finalWeight,
  }) async {
    _validateGradeConfiguration(
      classSessionId: classSessionId,
      attendanceWeight: attendanceWeight,
      quizWeight: quizWeight,
      midtermWeight: midtermWeight,
      finalWeight: finalWeight,
    );

    final res = await _c.post(
      '/api/teacher/grade-configurations',
      body: {
        'classSessionId': classSessionId,
        'attendanceWeight': attendanceWeight,
        'quizWeight': quizWeight,
        'midtermWeight': midtermWeight,
        'finalWeight': finalWeight,
      },
    );

    if (res is! Map) {
      throw ApiException('Không nhận được cấu hình điểm sau khi tạo.');
    }

    return GradeConfiguration.fromJson(Map<String, dynamic>.from(res));
  }

  Future<GradeConfiguration> updateGradeConfiguration({
    required int id,
    required int classSessionId,
    required double attendanceWeight,
    required double quizWeight,
    required double midtermWeight,
    required double finalWeight,
  }) async {
    if (id <= 0) {
      throw ApiException('Mã cấu hình điểm không hợp lệ.');
    }

    _validateGradeConfiguration(
      classSessionId: classSessionId,
      attendanceWeight: attendanceWeight,
      quizWeight: quizWeight,
      midtermWeight: midtermWeight,
      finalWeight: finalWeight,
    );

    final res = await _c.put(
      '/api/teacher/grade-configurations/$id',
      body: {
        'classSessionId': classSessionId,
        'attendanceWeight': attendanceWeight,
        'quizWeight': quizWeight,
        'midtermWeight': midtermWeight,
        'finalWeight': finalWeight,
      },
    );

    if (res is! Map) {
      throw ApiException('Không nhận được cấu hình điểm sau khi cập nhật.');
    }

    return GradeConfiguration.fromJson(Map<String, dynamic>.from(res));
  }

  void _validateGradeConfiguration({
    required int classSessionId,
    required double attendanceWeight,
    required double quizWeight,
    required double midtermWeight,
    required double finalWeight,
  }) {
    if (classSessionId <= 0) {
      throw ApiException('Mã lớp học phần không hợp lệ.');
    }

    final weights = [attendanceWeight, quizWeight, midtermWeight, finalWeight];

    for (final weight in weights) {
      if (!weight.isFinite || weight < 0 || weight > 100) {
        throw ApiException('Trọng số mỗi thành phần phải từ 0 đến 100%.');
      }
    }

    final total = weights.reduce((a, b) => a + b);

    if ((total - 100).abs() > 0.001) {
      throw ApiException(
        'Tổng trọng số phải bằng 100%. '
        'Hiện tại: ${total.toStringAsFixed(2)}%.',
      );
    }
  }

  // ============================================================
  // TEACHER: ĐIỂM
  // ============================================================
  // ============================================================
  // TEACHER - GET ENROLLS ELIGIBLE FOR SCORE CREATION
  // GET: api/teacher/scores/eligible-enrolls
  // ============================================================

  Future<List<EligibleScoreEnroll>> getEligibleEnrollsForScore() async {
    final res = await _c.get('/api/teacher/scores/eligible-enrolls');

    return asList(res)
        .map((json) => EligibleScoreEnroll.fromJson(json))
        .toList();
  }

  // Lấy toàn bộ sinh viên trong lớp học phần
  Future<List<StudentScoreViewModel>> getClassSessionStudents(
    int classSessionId,
  ) async {
    if (classSessionId <= 0) {
      throw ApiException('Mã lớp học phần không hợp lệ.');
    }

    final res = await _c.get(
      '/api/teacher/scores/class-session/$classSessionId/students',
    );

    final list = res is Map ? res['data'] : res;

    return asList(list)
        .map((json) => StudentScoreViewModel.fromJson(json))
        .toList();
  }

  // Tính điểm toàn bộ sinh viên trong lớp học phần
  Future<List<StudentScoreViewModel>> calculateClassScores(
    int classSessionId, {
    bool finalize = true,
  }) async {
    if (classSessionId <= 0) {
      throw ApiException('Mã lớp học phần không hợp lệ.');
    }

    final res = await _c.post(
      '/api/teacher/scores/class-session/$classSessionId/calculate?finalize=$finalize',
      body: {},
    );

    final list = res is Map ? res['data'] : res;

    return asList(list)
        .map((json) => StudentScoreViewModel.fromJson(json))
        .toList();
  }
  // ======================= ADMIN =======================

  Future<DashboardData> dashboard() async => DashboardData.fromJson(
    Map<String, dynamic>.from(unwrapData(await _c.get('/api/admin/dashboard'))),
  );

  // ----- Học phí toàn trường -----

  Future<List<FeeItem>> allFees() async =>
      asList(await _c.get('/api/admin/fees')).map(FeeItem.fromJson).toList();

  Future<FeeItem> feeById(int id) async => FeeItem.fromJson(
    Map<String, dynamic>.from(await _c.get('/api/admin/fees/$id')),
  );

  Future<void> createFee({
    required int studentId,
    required int subjectId,
    required int sessionId,
    required DateTime dueDate,
  }) => _c.post(
    '/api/admin/fees',
    body: {
      'studentId': studentId,
      'subjectId': subjectId,
      'sessionId': sessionId,
      'dueDate': dueDate.toIso8601String(),
    },
  );

  Future<void> updateFee(
    FeeItem fee, {
    required String status,
    required DateTime dueDate,
  }) => _c.put(
    '/api/admin/fees/${fee.id}',
    body: {
      'subjectId': fee.subjectId,
      'sessionId': fee.sessionId,
      'dueDate': dueDate.toIso8601String(),
      'status': status,
    },
  );

  Future<void> confirmCashFee(
    int id, {
    required num amount,
    required String reference,
  }) => _c.post(
    '/api/admin/fees/$id/confirm-cash',
    body: {'amount': amount, 'reference': reference},
  );

  Future<SettlementReviewData> settlementReview(int id) async =>
      SettlementReviewData.fromJson(
        Map<String, dynamic>.from(
          await _c.get('/api/admin/fees/$id/settlement-review') as Map,
        ),
      );

  Future<Uint8List> adminStudentPaymentEvidence(int feeId) =>
      _c.downloadBytes('/api/admin/fees/$feeId/student-evidence');

  Future<SePayVerificationItem> verifySePayPayment(
    int feeId,
    int paymentId,
  ) async => SePayVerificationItem.fromJson(
    Map<String, dynamic>.from(
      await _c.get('/api/admin/fees/$feeId/sepay/$paymentId/verification')
          as Map,
    ),
  );

  Future<Uint8List> settlementStatement(int id) => _c.downloadBytes(
    '/api/admin/fees/$id/settlement-statement',
    contentType: 'application/pdf',
  );

  Future<Uint8List> settlementEvidence(int id) =>
      _c.downloadBytes('/api/admin/fees/$id/settlement-evidence');

  Future<void> confirmSettlement(
    int id, {
    required num amount,
    required String reference,
    required Uint8List evidenceBytes,
    required String evidenceName,
  }) => _c.multipart(
    'POST',
    '/api/admin/fees/$id/confirm-settlement',
    fields: {'amount': amount.toString(), 'reference': reference},
    fileField: 'evidence',
    fileBytes: evidenceBytes,
    fileName: evidenceName,
  );

  Future<void> deleteFee(int id) => _c.delete('/api/admin/fees/$id');

  // ----- Báo cáo học phí -----

  Future<TuitionReport> tuitionOverview() async => TuitionReport.fromJson(
    Map<String, dynamic>.from(
      unwrapData(await _c.get('/api/admin/reports/tuition/overview')),
    ),
  );

  Future<TuitionReport> tuitionBySession(int sessionId) async =>
      TuitionReport.fromJson(
        Map<String, dynamic>.from(
          unwrapData(
            await _c.get('/api/admin/reports/tuition/session/$sessionId'),
          ),
        ),
      );

  // ----- Đơn giá tín chỉ -----

  Future<List<TuitionRate>> tuitionRates() async =>
      asList(await _c.get('/api/admin/tuition-rates'))
          .map(TuitionRate.fromJson)
          .toList();

  Future<void> createTuitionRate(int sessionId, double pricePerCredit) =>
      _c.post(
        '/api/admin/tuition-rates',
        body: {'sessionId': sessionId, 'pricePerCredit': pricePerCredit},
      );

  Future<void> updateTuitionRate(int id, double pricePerCredit) => _c.put(
    '/api/admin/tuition-rates/$id',
    body: {'pricePerCredit': pricePerCredit},
  );

  Future<void> deleteTuitionRate(int id) =>
      _c.delete('/api/admin/tuition-rates/$id');

  // ----- Học kỳ / Môn học -----

  Future<List<SessionItem>> sessions() async =>
      asList(await _c.get('/api/admin/sessions'))
          .map(SessionItem.fromJson)
          .toList();

  // Chỉ dùng cho form mở lớp và xếp lịch. Báo cáo vẫn xem được kỳ cũ.
  Future<List<SessionItem>> classOpeningSessions() async {
    final (terms, years) = await (sessions(), academicYears()).wait;
    final today = DateTime.now();
    return terms.where((term) => term.canOpenClass(years, today)).toList();
  }

  Future<void> setSessionState(int id, {required bool activate}) =>
      _c.put('/api/admin/sessions/${id}/${activate ? 'activate' : 'complete'}');

  Future<List<SubjectItem>> subjects() async =>
      asList(await _c.get('/api/admin/Subjects'))
          .map(SubjectItem.fromJson)
          .toList();

  // ----- Sinh viên / Giáo viên -----

  Future<PagedList<StudentRow>> students({
    int page = 1,
    int size = 20,
    String? search,
  }) async {
    final res = await _c.get(
      '/api/admin/Students',
      query: {
        'pageNumber': page,
        'pageSize': size,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    final m = Map<String, dynamic>.from(res as Map);

    return PagedList(
      asList(m['data']).map(StudentRow.fromJson).toList(),
      (m['totalItems'] as num?)?.toInt() ?? 0,
      page,
    );
  }

  Future<PagedList<TeacherRow>> teachers({int page = 1, int size = 20}) async {
    final res = await _c.get(
      '/api/admin/Teacher',
      query: {'pageNumber': page, 'pageSize': size},
    );

    final m = Map<String, dynamic>.from(res as Map);

    return PagedList(
      asList(m['data']).map(TeacherRow.fromJson).toList(),
      (m['totalItems'] as num?)?.toInt() ?? 0,
      page,
    );
  }

  // ----- Đơn bảo lưu -----

  Future<List<LeaveItem>> leaves() async =>
      asList(await _c.get('/api/admin/StudentLeaves'))
          .map(LeaveItem.fromJson)
          .toList();

  Future<String> approveLeave(int id, String? note) async => _msg(
    await _c.put(
      '/api/admin/StudentLeaves/$id/approve',
      body: {'adminNote': note},
    ),
    'Đã duyệt đơn bảo lưu.',
  );

  Future<String> rejectLeave(int id, String? note) async => _msg(
    await _c.put(
      '/api/admin/StudentLeaves/$id/reject',
      body: {'adminNote': note},
    ),
    'Đã từ chối đơn bảo lưu.',
  );

  Future<String> returnFromLeave(int id) async => _msg(
    await _c.put('/api/admin/StudentLeaves/$id/return'),
    'Đã xác nhận sinh viên quay lại học.',
  );

  // ======================= ADMIN: HỌC KỲ =======================

  Future<String> createSession({
    required String name,
    required DateTime start,
    required DateTime end,
    required int maxCredits,
    required int academicYearId,
    required int semesterNumber,
    required bool isFinalSemester,
  }) async => _msg(
    await _c.post(
      '/api/admin/sessions',
      body: {
        'name': name,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'maxCredits': maxCredits,
        'academicYearId': academicYearId,
        'semesterNumber': semesterNumber,
        'isFinalSemester': isFinalSemester,
      },
    ),
    'Đã tạo học kỳ.',
  );

  Future<String> updateSession(
    int id, {
    required String name,
    required DateTime start,
    required DateTime end,
    required int maxCredits,
    required int semesterNumber,
    required bool isFinalSemester,
  }) async => _msg(
    await _c.put(
      '/api/admin/sessions/$id',
      body: {
        'name': name,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'maxCredits': maxCredits,
        'semesterNumber': semesterNumber,
        'isFinalSemester': isFinalSemester,
      },
    ),
    'Đã cập nhật học kỳ.',
  );

  Future<void> deleteSession(int id) => _c.delete('/api/admin/sessions/$id');

  // ======================= ADMIN: NĂM HỌC =======================

  Future<List<AcademicYearItem>> academicYears() async =>
      asList(await _c.get('/api/admin/academic-years'))
          .map(AcademicYearItem.fromJson)
          .toList();

  Future<void> createAcademicYear(DateTime start, DateTime end) => _c.post(
    '/api/admin/academic-years',
    body: {
      'startDate': start.toIso8601String(),
      'endDate': end.toIso8601String(),
    },
  );

  Future<void> updateAcademicYear(int id, DateTime start, DateTime end) =>
      _c.put(
        '/api/admin/academic-years/$id',
        body: {
          'startDate': start.toIso8601String(),
          'endDate': end.toIso8601String(),
        },
      );

  Future<String> setAcademicYearState(int id, {required bool activate}) async =>
      _msg(
        await _c.put(
          '/api/admin/academic-years/$id/${activate ? 'activate' : 'complete'}',
        ),
        activate ? 'Đã kích hoạt năm học.' : 'Đã kết thúc năm học.',
      );

  Future<String> closeAcademicYear(
    int id, {
    required String confirmation,
    required String signature,
  }) async => _msg(
    await _c.put(
      '/api/admin/academic-years/$id/close',
      body: {
        'confirmReviewed': true,
        'confirmation': confirmation,
        'signatureData': signature,
      },
    ),
    'Đã đóng năm học.',
  );

  // ======================= ADMIN: NGÀNH / MÔN =======================

  Future<List<MajorItem>> majors() async =>
      asList(await _c.get('/api/admin/majors'))
          .map(MajorItem.fromJson)
          .toList();

  Future<void> createMajor(String name, int requiredCredits) => _c.post(
    '/api/admin/majors',
    body: {'name': name, 'requiredCredits': requiredCredits},
  );

  Future<void> updateMajor(int id, String name, int requiredCredits) => _c.put(
    '/api/admin/majors/$id',
    body: {'name': name, 'requiredCredits': requiredCredits},
  );

  Future<void> deleteMajor(int id) => _c.delete('/api/admin/majors/$id');

  Future<void> createSubject(String name, int credits) =>
      _c.post('/api/admin/Subjects', body: {'name': name, 'credits': credits});

  Future<void> updateSubject(int id, String name, int credits) => _c.put(
    '/api/admin/Subjects/$id',
    body: {'name': name, 'credits': credits},
  );

  Future<void> deleteSubject(int id) => _c.delete('/api/admin/Subjects/$id');

  Future<List<MajorSubjectItem>> majorSubjects(int majorId) async => asList(
    unwrapData(await _c.get('/api/admin/major-subjects/major/$majorId')),
  ).map(MajorSubjectItem.fromJson).toList();

  Future<void> assignSubjectToMajor(
    int majorId,
    int subjectId,
    int yearLevel,
  ) => _c.post(
    '/api/admin/major-subjects',
    body: {'majorId': majorId, 'subjectId': subjectId, 'yearLevel': yearLevel},
  );

  Future<void> removeSubjectFromMajor(int majorId, int subjectId) =>
      _c.delete('/api/admin/major-subjects/$majorId/$subjectId');

  // ======================= ADMIN: LỚP & LỚP HỌC PHẦN =======================

  Future<List<ClassItem>> classes() async =>
      asList(await _c.get('/api/admin/class')).map(ClassItem.fromJson).toList();

  Future<void> createClass(String name) =>
      _c.post('/api/admin/class', body: {'name': name});

  Future<void> updateClass(int id, String name) =>
      _c.put('/api/admin/class/$id', body: {'name': name});

  Future<void> deleteClass(int id) => _c.delete('/api/admin/class/$id');

  Future<List<AdminClassSession>> allClassSessions() async =>
      asList(unwrapData(await _c.get('/api/admin/class/sessions')))
          .map(AdminClassSession.fromJson)
          .toList();

  Future<List<AdminClassSession>> classSessionsOfClass(int classId) async =>
      asList(unwrapData(await _c.get('/api/admin/class/$classId/session')))
          .map(AdminClassSession.fromJson)
          .toList();

  Future<void> createClassSession({
    required int classId,
    required int subjectId,
    required int sessionId,
    int? homeroomTeacherId,
    required bool hasAttendance,
    required int totalSessions,
    required int minStudents,
    required int maxStudents,
    required DateTime startDate,
    required DateTime endDate,
    required DateTime registrationStart,
    required DateTime registrationEnd,
  }) => _c.post(
    '/api/admin/class/session',
    body: {
      'classId': classId,
      'subjectId': subjectId,
      'sessionId': sessionId,
      if (homeroomTeacherId != null) 'homeroomTeacherId': homeroomTeacherId,
      'hasAttendance': hasAttendance,
      'totalSessions': totalSessions,
      'minStudents': minStudents,
      'maxStudents': maxStudents,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'registrationStart': registrationStart.toIso8601String(),
      'registrationEnd': registrationEnd.toIso8601String(),
    },
  );
  // ============================================================
  // ADMIN: GIA HẠN THỜI GIAN ĐĂNG KÝ LỚP HỌC PHẦN
  // PUT: /api/admin/class/session/{id}/extend-registration
  // ============================================================

  Future<String> extendClassRegistration(
    int classSessionId,
    DateTime newRegistrationEnd,
  ) async {
    if (classSessionId <= 0) {
      throw ApiException('Mã lớp học phần không hợp lệ.');
    }

    if (newRegistrationEnd.isBefore(DateTime.now()) ||
        newRegistrationEnd.isAtSameMomentAs(DateTime.now())) {
      throw ApiException('Thời gian gia hạn phải nằm trong tương lai.');
    }

    final res = await _c.put(
      '/api/admin/class/session/$classSessionId/extend-registration',
      body: {'newRegistrationEnd': newRegistrationEnd.toIso8601String()},
    );

    return _msg(res, 'Gia hạn thời gian đăng ký thành công.');
  }

  Future<String> confirmClassSession(int id) async => _msg(
    await _c.post('/api/admin/class/session/$id/confirm'),
    'Đã xác nhận lớp học phần.',
  );

  Future<Map<String, dynamic>> classCancellationPreview(int id) async =>
      Map<String, dynamic>.from(
        await _c.get('/api/admin/class/session/$id/cancel-preview') as Map,
      );

  Future<String> cancelClassSession(
    int id, {
    required String reason,
    required int expectedStudents,
    required int expectedRefundCount,
    required num expectedRefundAmount,
  }) async => _msg(
    await _c.post('/api/admin/class/session/$id/cancel', body: {
      'reason': reason,
      'expectedStudents': expectedStudents,
      'expectedRefundCount': expectedRefundCount,
      'expectedRefundAmount': expectedRefundAmount,
    }),
    'Đã hủy lớp và tạo thông báo email.',
  );

  Future<String> addStudentsToClassSession(
    int classSessionId,
    List<int> studentIds,
  ) async => _msg(
    await _c.post(
      '/api/admin/class/students',
      body: {'classSessionId': classSessionId, 'studentList': studentIds},
    ),
    'Đã thêm sinh viên vào lớp học phần.',
  );

  Future<List<AdminClassSession>> classesAwaitingPayment() async =>
      asList(unwrapData(await _c.get('/api/admin/class/payment/waiting')))
          .map(AdminClassSession.fromJson)
          .toList();

  Future<String> approvePaymentPeriod(int classSessionId) async => _msg(
    await _c.post('/api/admin/class/session/$classSessionId/payment/approve'),
    'Đã mở đợt thanh toán.',
  );

  Future<PaymentSummary> paymentSummary(int classSessionId) async =>
      PaymentSummary.fromJson(
        Map<String, dynamic>.from(
          unwrapData(
            await _c.get(
              '/api/admin/class/session/$classSessionId/payment/summary',
            ),
          ),
        ),
      );

  // ======================= ADMIN: LỊCH HỌC =======================

  /// GET /api/Schedule
  Future<List<ScheduleItem>> allSchedules() async {
    try {
      final res = await _c.get('/api/Schedule');

      // In dữ liệu API để kiểm tra
      print('========== GET ALL SCHEDULES ==========');
      print('RESPONSE TYPE: ${res.runtimeType}');
      print('RESPONSE BODY: $res');

      dynamic list = res;

      if (res is Map) {
        list =
            res['data'] ??
            res['Data'] ??
            res['items'] ??
            res['Items'] ??
            res['schedules'] ??
            res['Schedules'];
      }

      if (list is! List) {
        throw ApiException(
          'API Schedule không trả về danh sách hợp lệ. '
          'Kiểu dữ liệu: ${list.runtimeType}. Dữ liệu: $list',
        );
      }

      final schedules = list
          .whereType<Map>()
          .map((json) => ScheduleItem.fromJson(Map<String, dynamic>.from(json)))
          .toList();

      print('TOTAL SCHEDULES: ${schedules.length}');
      print('=======================================');

      return schedules;
    } catch (e, stackTrace) {
      print('GET ALL SCHEDULES ERROR: $e');
      print(stackTrace);
      rethrow;
    }
  }

  /// POST /api/Schedule
  Future<void> createSchedule({
    required int classSessionId,
    required int day,
    required int startPeriodId,
    required int endPeriodId,
  }) async {
    if (classSessionId <= 0) {
      throw ApiException('Mã lớp học phần không hợp lệ.');
    }

    if (day < 0 || day > 6) {
      throw ApiException('Ngày học không hợp lệ.');
    }

    if (startPeriodId <= 0 || endPeriodId <= 0) {
      throw ApiException('Tiết học không hợp lệ.');
    }

    if (endPeriodId < startPeriodId) {
      throw ApiException('Tiết kết thúc phải lớn hơn hoặc bằng tiết bắt đầu.');
    }

    await _c.post(
      '/api/Schedule',
      body: {
        'classSessionId': classSessionId,
        'day': day,
        'startPeriodId': startPeriodId,
        'endPeriodId': endPeriodId,
      },
    );
  }

  /// PUT /api/Schedule/{id}
  Future<void> updateSchedule(
    int id, {
    required int classSessionId,
    required int day,
    required int startPeriodId,
    required int endPeriodId,
  }) async {
    if (id <= 0) {
      throw ApiException('Mã lịch học không hợp lệ.');
    }

    if (classSessionId <= 0) {
      throw ApiException('Mã lớp học phần không hợp lệ.');
    }

    if (day < 0 || day > 6) {
      throw ApiException('Ngày học không hợp lệ.');
    }

    if (startPeriodId <= 0 || endPeriodId <= 0) {
      throw ApiException('Tiết học không hợp lệ.');
    }

    if (endPeriodId < startPeriodId) {
      throw ApiException('Tiết kết thúc phải lớn hơn hoặc bằng tiết bắt đầu.');
    }

    await _c.put(
      '/api/Schedule/$id',
      body: {
        'classSessionId': classSessionId,
        'day': day,
        'startPeriodId': startPeriodId,
        'endPeriodId': endPeriodId,
      },
    );
  }

  /// DELETE /api/Schedule/{id}
  Future<void> deleteSchedule(int id) {
    if (id <= 0) {
      throw ApiException('Mã lịch học không hợp lệ.');
    }

    return _c.delete('/api/Schedule/$id');
  }

  /// GET /api/admin/study-periods
  Future<List<StudyPeriodItem>> studyPeriods() async {
    final res = await _c.get('/api/admin/study-periods');

    dynamic list = res;

    if (res is Map) {
      list = res['data'] ?? res['Data'];
    }

    return asList(list).map((json) => StudyPeriodItem.fromJson(json)).toList();
  }

  // ======================= ADMIN: QUẢN LÝ TIẾT HỌC =======================

  /// POST /api/admin/study-periods
  Future<void> createStudyPeriod(
    String name,
    int periodNumber,
    String startTime,
    String endTime,
    bool isActive,
  ) async {
    if (name.trim().isEmpty) {
      throw ApiException('Tên tiết học không được để trống.');
    }

    if (periodNumber <= 0) {
      throw ApiException('Thứ tự tiết học phải lớn hơn 0.');
    }

    if (startTime.compareTo(endTime) >= 0) {
      throw ApiException('Giờ kết thúc phải sau giờ bắt đầu.');
    }

    await _c.post(
      '/api/admin/study-periods',
      body: {
        'name': name.trim(),
        'periodNumber': periodNumber,
        'startTime': startTime,
        'endTime': endTime,
        'isActive': isActive,
      },
    );
  }

  /// PUT /api/admin/study-periods/{id}
  Future<void> updateStudyPeriod(
    int id,
    String name,
    int periodNumber,
    String startTime,
    String endTime,
    bool isActive,
  ) async {
    if (id <= 0) {
      throw ApiException('Mã tiết học không hợp lệ.');
    }

    if (name.trim().isEmpty) {
      throw ApiException('Tên tiết học không được để trống.');
    }

    if (periodNumber <= 0) {
      throw ApiException('Thứ tự tiết học phải lớn hơn 0.');
    }

    if (startTime.compareTo(endTime) >= 0) {
      throw ApiException('Giờ kết thúc phải sau giờ bắt đầu.');
    }

    await _c.put(
      '/api/admin/study-periods/$id',
      body: {
        'name': name.trim(),
        'periodNumber': periodNumber,
        'startTime': startTime,
        'endTime': endTime,
        'isActive': isActive,
      },
    );
  }

  /// DELETE /api/admin/study-periods/{id}
  Future<void> deleteStudyPeriod(int id) async {
    if (id <= 0) {
      throw ApiException('Mã tiết học không hợp lệ.');
    }

    await _c.delete('/api/admin/study-periods/$id');
  }

  // ======================= ADMIN: SINH VIÊN / GIÁO VIÊN =======================

  Future<StudentDetail> studentById(int id) async => StudentDetail.fromJson(
    Map<String, dynamic>.from(
      unwrapData(await _c.get('/api/admin/Students/$id')),
    ),
  );

  Future<String> createStudent({
    required String firstName,
    required String lastName,
    required DateTime dob,
    required DateTime dateOfJoin,
    required int yearLevel,
    required int majorId,
    required String email,
    required String password,
  }) async => _msg(
    await _c.post(
      '/api/admin/Students',
      body: {
        'firstName': firstName,
        'lastName': lastName,
        'dob': dob.toIso8601String(),
        'dateOfJoin': dateOfJoin.toIso8601String(),
        'yearLevel': yearLevel,
        'majorId': majorId,
        'email': email,
        'password': password,
      },
    ),
    'Đã thêm sinh viên.',
  );

  Future<String> updateStudent(
    int id, {
    required String firstName,
    required String lastName,
    required DateTime dob,
    required DateTime dateOfJoin,
    required int yearLevel,
    required int majorId,
    required String email,
  }) async => _msg(
    await _c.put(
      '/api/admin/Students/$id',
      body: {
        'firstName': firstName,
        'lastName': lastName,
        'dob': dob.toIso8601String(),
        'dateOfJoin': dateOfJoin.toIso8601String(),
        'yearLevel': yearLevel < 1 ? 1 : yearLevel,
        'majorId': majorId,
        'email': email,
        'password': 'unchanged-placeholder',
      },
    ),
    'Đã cập nhật sinh viên.',
  );

  Future<String> deleteStudent(int id) async =>
      _msg(await _c.delete('/api/admin/Students/$id'), 'Đã xoá sinh viên.');

  Future<String> createTeacher({
    required String firstName,
    required String lastName,
    required DateTime dob,
    required DateTime dateOfJoin,
    required String email,
    required String userName,
    required String password,
    required int experience,
    required String qualification,
  }) async => _msg(
    await _c.post(
      '/api/admin/Teacher',
      body: {
        'firstName': firstName,
        'lastName': lastName,
        'dob': dob.toIso8601String(),
        'dateOfJoin': dateOfJoin.toIso8601String(),
        'selected': false,
        'userName': userName,
        'password': password,
        'experience': experience,
        'email': email,
        'qualification': qualification,
      },
    ),
    'Đã thêm giáo viên.',
  );

  Future<String> assignTeachersToSession(
    int sessionId,
    List<int> teacherIds,
  ) async => _msg(
    await _c.post(
      '/api/admin/Teacher/session?sessionId=$sessionId',
      body: teacherIds,
    ),
    'Đã gán giáo viên vào học kỳ.',
  );

  // ======================= ADMIN: BÁO CÁO HỌC TẬP =======================

  Future<SessionReport> sessionReport(int sessionId) async =>
      SessionReport.fromJson(
        Map<String, dynamic>.from(
          unwrapData(
            await _c.get('/api/admin/reports/academic/session/$sessionId'),
          ),
        ),
      );

  Future<AcademicYearReport> academicYearReport(int yearId) async =>
      AcademicYearReport.fromJson(
        Map<String, dynamic>.from(
          unwrapData(await _c.get('/api/admin/reports/academic/year/$yearId')),
        ),
      );

  // ======================= HELPER =======================

  String _msg(dynamic res, String fallback) =>
      (res is Map && res['message'] is String)
      ? res['message'] as String
      : fallback;
}
