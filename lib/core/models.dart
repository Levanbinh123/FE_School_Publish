// Các model khớp với ViewModel của backend ASP.NET Core
// (JSON mặc định camelCase, enum trả về dạng số, TimeSpan dạng "hh:mm:ss").

DateTime _date(dynamic v) => v == null
    ? DateTime.fromMillisecondsSinceEpoch(0)
    : DateTime.parse(v.toString());
DateTime? _dateOrNull(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString());
double _d(dynamic v) => v == null ? 0 : (v as num).toDouble();
int _i(dynamic v) => v == null ? 0 : (v as num).toInt();

// ===================== AUTH =====================
class UserSession {
  final String token;
  final String userId;
  final String email;
  final String? fullName;
  final List<String> roles;

  UserSession({
    required this.token,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.roles,
  });

  factory UserSession.fromJson(Map<String, dynamic> j) => UserSession(
    token: j['token'] as String,
    userId: (j['userId'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    fullName: j['fullName'] as String?,
    roles: (j['roles'] as List? ?? []).map((e) => e.toString()).toList(),
  );

  bool get isStudent => roles.contains('Student');
  bool get isTeacher => roles.contains('Teacher');
  bool get isAdmin => roles.contains('Admin');
  bool get hasSupportedRoles =>
      roles.isNotEmpty &&
      roles.every((r) => const ['Admin', 'Teacher', 'Student'].contains(r));
  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName! : email;
}

// ===================== LỊCH HỌC =====================

// Các ngày của lịch học là ngày trên lịch trường, không phải thời điểm UTC.
int _calendarDay(DateTime date) =>
    date.year * 10000 + date.month * 100 + date.day;

class ScheduleItem {
  final int id;
  final int classSessionId;
  final int? subjectId;
  final String subjectName;
  final int classId;
  final String className;
  final String teacherName;
  final int day;
  final String startTime;
  final String endTime;
  final DateTime startDate;
  final DateTime endDate;

  ScheduleItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      classSessionId = _i(j['classSessionId']),
      subjectId = j['subjectId'] == null ? null : _i(j['subjectId']),
      subjectName = (j['subjectName'] ?? 'Môn học').toString(),
      classId = _i(j['classId']),
      className = (j['className'] ?? '').toString(),
      teacherName = (j['teacherName'] ?? '').toString(),
      day = _i(j['day']),
      startTime = _hm(j['startTime']),
      endTime = _hm(j['endTime']),
      startDate = _date(j['startDate']),
      endDate = _date(j['endDate']);

  static String _hm(dynamic value) {
    final s = (value ?? '').toString();
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  static const dayNames = [
    'Chủ nhật',
    'Thứ 2',
    'Thứ 3',
    'Thứ 4',
    'Thứ 5',
    'Thứ 6',
    'Thứ 7',
  ];

  String get dayName => dayNames[day % 7];
  bool get hasValidDateRange {
    return startDate.millisecondsSinceEpoch > 0 &&
        endDate.millisecondsSinceEpoch > 0 &&
        _calendarDay(startDate) <= _calendarDay(endDate);
  }

  bool occursOn(DateTime date) {
    if (!hasValidDateRange || day != date.weekday % 7) return false;
    final selected = _calendarDay(date);
    return selected >= _calendarDay(startDate) &&
        selected <= _calendarDay(endDate);
  }
}

// ===================== ĐIỂM =====================

class StudentScoreViewModel {
  final int id;
  final int enrollId;
  final int subjectId;
  final int studentId;
  final String studentName;
  final int yearLevel;
  final bool hasScore;
  final double attendanceScore;
  final double quizScore;
  final double midtermScore;
  final double finalScore;
  final double totalScore;
  final String letterGrade;
  final double gpa;
  final bool isFinalized;

  const StudentScoreViewModel({
    required this.id,
    required this.enrollId,
    required this.subjectId,
    required this.studentId,
    required this.studentName,
    required this.yearLevel,
    required this.hasScore,
    required this.attendanceScore,
    required this.quizScore,
    required this.midtermScore,
    required this.finalScore,
    required this.totalScore,
    required this.letterGrade,
    required this.gpa,
    required this.isFinalized,
  });

  factory StudentScoreViewModel.fromJson(Map<String, dynamic> json) {
    return StudentScoreViewModel(
      id: _i(json['id']),
      enrollId: _i(json['enrollId']),
      subjectId: _i(json['subjectId']),
      studentId: _i(json['studentId']),
      studentName: (json['studentName'] ?? '').toString(),
      yearLevel: _i(json['yearLevel']),
      hasScore: json['hasScore'] == true,
      attendanceScore: _d(json['attendanceScore']),
      quizScore: _d(json['quizScore']),
      midtermScore: _d(json['midtermScore']),
      finalScore: _d(json['finalScore']),
      totalScore: _d(json['totalScore']),
      letterGrade: (json['letterGrade'] ?? '').toString(),
      gpa: _d(json['gpa'] ?? json['gpa']),
      isFinalized: json['isFinalized'] == true,
    );
  }
}

// ===================== ĐIỂM DANH =====================
class AttendanceItem {
  final int id;
  final int scheduleId;
  final int enrollId;
  final DateTime date;
  final bool present;
  final String? note;

  AttendanceItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      scheduleId = _i(j['scheduleId']),
      enrollId = _i(j['enrollId']),
      date = _date(j['date']),
      present = j['present'] == true,
      note = j['note'] as String?;
}

// ===================== BÀI TẬP =====================

class AssignmentItem {
  final int id;
  final String title;
  final String description;
  final DateTime dueDate;
  final int classSessionId;
  final int type;
  final String? attachmentUrl;

  // Trạng thái nộp bài của sinh viên hiện tại
  final bool isSubmitted;
  final DateTime? submittedAt;
  final String? submissionFileUrl;
  final double? score;

  AssignmentItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      title = (j['title'] ?? '') as String,
      description = (j['description'] ?? '') as String,
      dueDate = _date(j['dueDate']),
      classSessionId = _i(j['classSessionId']),
      type = _i(j['type']),
      attachmentUrl = j['attachmentUrl'] as String?,
      isSubmitted = j['isSubmitted'] == true,
      submittedAt = _dateOrNull(j['submittedAt']),
      submissionFileUrl = j['submissionFileUrl'] as String?,
      score = j['score'] == null ? null : _d(j['score']);

  String get typeName => switch (type) {
    2 => 'Thi giữa kỳ',
    3 => 'Thi cuối kỳ',
    _ => 'Bài tập',
  };

  bool get overdue => dueDate.isBefore(DateTime.now());

  String get statusName {
    if (isSubmitted) {
      return score != null ? 'Đã chấm điểm' : 'Đã nộp';
    }
    if (overdue) return 'Quá hạn';
    return 'Chưa nộp';
  }
}

class SubmissionItem {
  final int id;
  final int assignmentId;
  final int studentId;
  final String fileUrl;
  final DateTime submittedAt;
  final double? score;

  SubmissionItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id'] ?? j['submissionId']),
      assignmentId = _i(j['assignmentId']),
      studentId = _i(j['studentId']),
      fileUrl = (j['fileUrl'] ?? '') as String,
      submittedAt = _date(j['submittedAt']),
      score = j['score'] == null ? null : _d(j['score']);
}
// ===================== CẤU HÌNH TÍNH ĐIỂM =====================

class GradeConfiguration {
  final int id;
  final int classSessionId;
  final double attendanceWeight;
  final double quizWeight;
  final double midtermWeight;
  final double finalWeight;

  GradeConfiguration({
    required this.id,
    required this.classSessionId,
    required this.attendanceWeight,
    required this.quizWeight,
    required this.midtermWeight,
    required this.finalWeight,
  });

  factory GradeConfiguration.fromJson(Map<String, dynamic> json) {
    return GradeConfiguration(
      id: _i(json['id']),
      classSessionId: _i(json['classSessionId']),
      attendanceWeight: _d(json['attendanceWeight']),
      quizWeight: _d(json['quizWeight']),
      midtermWeight: _d(json['midtermWeight']),
      finalWeight: _d(json['finalWeight']),
    );
  }

  double get totalWeight =>
      attendanceWeight + quizWeight + midtermWeight + finalWeight;
}

class EligibleScoreEnroll {
  final int enrollId;
  final int studentId;
  final int subjectId;
  final int classSessionId;

  const EligibleScoreEnroll({
    required this.enrollId,
    required this.studentId,
    required this.subjectId,
    required this.classSessionId,
  });

  factory EligibleScoreEnroll.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) {
      if (value is int) return value;
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    return EligibleScoreEnroll(
      enrollId: parseInt(json['enrollId']),
      studentId: parseInt(json['studentId']),
      subjectId: parseInt(json['subjectId']),
      classSessionId: parseInt(json['classSessionId']),
    );
  }
}

class AssignmentSummary {
  final String title;
  final int totalStudents;
  final int submitted;
  final int notSubmitted;
  final int graded;
  final int notGraded;

  AssignmentSummary.fromJson(Map<String, dynamic> j)
    : title = (j['title'] ?? '') as String,
      totalStudents = _i(j['totalStudents']),
      submitted = _i(j['submittedStudents']),
      notSubmitted = _i(j['notSubmittedStudents']),
      graded = _i(j['gradedSubmissions']),
      notGraded = _i(j['notGradedSubmissions']);
}

// Structured audit data is only supplied by the admin fee/refund APIs.
class FeeOperationItem {
  final String operation, userId;
  final int feeId;
  final int? paymentId;
  final String? userName, fullName;
  final DateTime? createdAt;

  FeeOperationItem.fromJson(Map<String, dynamic> j)
    : operation = j['operation']?.toString() ?? '',
      userId = j['userId']?.toString() ?? '',
      feeId = _i(j['feeId']),
      paymentId = j['paymentId'] == null ? null : _i(j['paymentId']),
      userName = j['userName'] as String?,
      fullName = j['fullName'] as String?,
      createdAt = _dateOrNull(j['createdAt']);

  String get actorLabel {
    final name = fullName?.trim() ?? '';
    final account = userName?.trim() ?? '';
    if (name.isNotEmpty && account.isNotEmpty) return '$name ($account)';
    if (name.isNotEmpty) return name;
    if (account.isNotEmpty) return account;
    return userId.isNotEmpty ? userId : 'Chưa có thông tin';
  }

  String get label => switch (operation) {
    'CashCollection' => 'Thu tiền mặt',
    'Settlement' => 'Xác nhận đối soát',
    'RefundRequested' => 'Tạo yêu cầu hoàn do hủy lớp',
    'DueDateUpdate' => 'Điều chỉnh hạn đóng',
    'RefundCash' => 'Xác nhận hoàn tiền mặt',
    'RefundSePay' => 'Xác nhận hoàn qua SePay',
    'RefundVnPay' => 'Xác nhận hoàn qua VNPay',
    _ => operation,
  };
}

class StudentPaymentEvidenceItem {
  final String fileName, contentType;
  final int sizeBytes;
  final DateTime? uploadedAt;
  StudentPaymentEvidenceItem.fromJson(Map<String, dynamic> j)
    : fileName = j['fileName'] as String? ?? 'minh-chung',
      contentType = j['contentType'] as String? ?? '',
      sizeBytes = _i(j['sizeBytes']),
      uploadedAt = _dateOrNull(j['uploadedAt']);
}

/// Snapshot read from the Payment Gateway, not a bank statement.
class SePayVerificationItem {
  final int paymentId, feeId;
  final String environment, status, message, localInvoice, localStatus;
  final String? localOrderId,
      localTransactionReference,
      remoteInvoice,
      remoteOrderId,
      remoteOrderStatus,
      remoteCurrency,
      remoteTransactionReference,
      remoteTransactionStatus,
      remoteTransactionDate;
  final double localAmount, feeAmount;
  final double? remoteOrderAmount, remoteTransactionAmount;
  final DateTime? checkedAtUtc;

  SePayVerificationItem.fromJson(Map<String, dynamic> j)
    : paymentId = _i(j['paymentId']),
      feeId = _i(j['feeId']),
      environment = j['environment']?.toString() ?? '',
      status = j['status']?.toString() ?? 'Unavailable',
      message = j['message']?.toString() ?? '',
      localInvoice = j['localInvoice']?.toString() ?? '',
      localStatus = j['localStatus']?.toString() ?? '',
      localOrderId = j['localOrderId'] as String?,
      localTransactionReference = j['localTransactionReference'] as String?,
      remoteInvoice = j['remoteInvoice'] as String?,
      remoteOrderId = j['remoteOrderId'] as String?,
      remoteOrderStatus = j['remoteOrderStatus'] as String?,
      remoteCurrency = j['remoteCurrency'] as String?,
      remoteTransactionReference = j['remoteTransactionReference'] as String?,
      remoteTransactionStatus = j['remoteTransactionStatus'] as String?,
      remoteTransactionDate = j['remoteTransactionDate'] as String?,
      localAmount = _d(j['localAmount']),
      feeAmount = _d(j['feeAmount']),
      remoteOrderAmount = j['remoteOrderAmount'] == null
          ? null
          : _d(j['remoteOrderAmount']),
      remoteTransactionAmount = j['remoteTransactionAmount'] == null
          ? null
          : _d(j['remoteTransactionAmount']),
      checkedAtUtc = _dateOrNull(j['checkedAtUtc']);

  bool get fullyMatched => status == 'Matched';
  bool get amountMatched => status == 'Matched' || status == 'OrderMatched';

  /// Only a full, exact match can supply the gateway reference. The server
  /// independently rechecks on save and never accepts this client value.
  String? verifiedReferenceFor(FeeItem fee) {
    final reference = remoteTransactionReference;
    if (!fullyMatched ||
        fee.paymentMethod != 'SEPAY' ||
        !fee.isPaid ||
        fee.totalAmount <= 0 ||
        fee.id != feeId ||
        paymentId <= 0 ||
        localStatus != 'Paid' ||
        reference == null ||
        reference.trim().isEmpty ||
        reference.length > 200 ||
        fee.transactionId != reference ||
        localTransactionReference != reference ||
        localAmount != fee.totalAmount ||
        feeAmount != fee.totalAmount ||
        remoteOrderAmount != fee.totalAmount ||
        remoteTransactionAmount != fee.totalAmount ||
        remoteCurrency != 'VND' ||
        remoteOrderStatus != 'CAPTURED' ||
        remoteTransactionStatus != 'APPROVED')
      return null;
    return reference;
  }

  String get statusLabel => switch (status) {
    'Matched' => 'Khớp giao dịch',
    'OrderMatched' => 'Khớp đơn - thiếu mã giao dịch',
    'NotRecorded' => 'SePay đã thu, nội bộ chưa khớp',
    'NotPaid' => 'Đơn chưa thanh toán / hủy',
    'NotFound' => 'Không tìm thấy đơn',
    'Mismatch' => 'Không khớp',
    'ReviewRequired' => 'Cần kiểm tra hoàn / hủy',
    'Inconclusive' => 'Chưa đủ dữ liệu',
    _ => 'Chưa truy vấn được',
  };
}

// ===================== HỌC PHÍ =====================
class FeeItem {
  final int id, studentId, subjectId, sessionId, credits;
  final String? studentName, sessionName;
  final String? academicYear, attemptKind;

  String get termLabel {
    final name = sessionName?.trim() ?? '';
    return name.isEmpty ? 'Học kỳ #$sessionId' : name;
  }

  String get attemptLabel => StudyAttempt.labelFor(attemptKind);
  String get termAndYear => [
    termLabel,
    if (academicYear?.isNotEmpty == true && !termLabel.contains(academicYear!))
      academicYear!,
  ].join(' · ');
  final String subjectName;
  final double pricePerCredit, amount, lateFee, totalAmount;
  final DateTime dueDate;
  final DateTime? paymentStartDate, paidAt, transferredAt, refundedAt;
  final String status, fundsStatus;
  final bool? serverWindowOpen, serverOverdue;
  final bool canConfirmSettlement, canUploadStudentEvidence;
  final StudentPaymentEvidenceItem? studentEvidence;
  final List<FeeOperationItem> adminActions;
  final String? paymentMethod,
      transactionId,
      settlementReference,
      settlementCode,
      settlementGatewayReference;

  FeeItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      studentId = _i(j['studentId']),
      studentName = j['studentName'] as String?,
      subjectId = _i(j['subjectId']),
      subjectName = (j['subjectName'] ?? 'Môn #${j['subjectId']}') as String,
      sessionId = _i(j['sessionId']),
      sessionName = j['sessionName'] as String?,
      academicYear = j['academicYear'] as String?,
      attemptKind = j['attemptKind'] as String?,
      credits = _i(j['credits']),
      pricePerCredit = _d(j['pricePerCredit']),
      amount = _d(j['amount']),
      lateFee = _d(j['lateFee']),
      totalAmount = j['totalAmount'] == null
          ? _d(j['amount'])
          : _d(j['totalAmount']),
      dueDate = _date(j['dueDate']),
      paymentStartDate = _dateOrNull(j['paymentStartDate']),
      status = (j['status'] ?? '') as String,
      fundsStatus = (j['fundsStatus'] ?? '') as String,
      serverWindowOpen = j['isPaymentWindowOpen'] as bool?,
      serverOverdue = j['isOverdue'] as bool?,
      canConfirmSettlement = j['canConfirmSettlement'] == true,
      canUploadStudentEvidence = j['canUploadStudentEvidence'] == true,
      studentEvidence = j['studentEvidence'] is Map
          ? StudentPaymentEvidenceItem.fromJson(
              Map<String, dynamic>.from(j['studentEvidence'] as Map),
            )
          : null,
      adminActions = asListDyn(
        j['adminActions'],
      ).map(FeeOperationItem.fromJson).toList(),
      paymentMethod = j['paymentMethod'] as String?,
      transactionId = j['transactionId'] as String?,
      settlementReference = j['settlementReference'] as String?,
      settlementCode = j['settlementCode'] as String?,
      settlementGatewayReference = j['settlementGatewayReference'] as String?,
      paidAt = _dateOrNull(j['paidAt']),
      transferredAt = _dateOrNull(j['transferredAt']),
      refundedAt = _dateOrNull(j['refundedAt']);

  FeeOperationItem? latestAction(String operation) {
    for (final action in adminActions) {
      if (action.operation == operation) return action;
    }
    return null;
  }

  bool get isPaid => status.toLowerCase() == 'paid';
  bool get isCancelled => status.toLowerCase() == 'cancelled';
  bool get awaitingRefund => fundsStatus == 'RefundPending';
  bool get isRefunded => fundsStatus == 'Refunded';
  bool get isReceivable => !isCancelled && !awaitingRefund && !isRefunded;
  bool get isOutstanding => isReceivable && !isPaid;
  bool get overdue =>
      isOutstanding &&
      (serverOverdue ??
          (paymentStartDate != null && dueDate.isBefore(DateTime.now())));
  bool get canPay {
    if (!isOutstanding) return false;
    if (serverWindowOpen != null) return serverWindowOpen!;
    final now = DateTime.now();
    return paymentStartDate != null &&
        !now.isBefore(paymentStartDate!) &&
        !now.isAfter(dueDate);
  }

  String get statusLabel {
    if (awaitingRefund) return 'Chờ hoàn tiền';
    if (isRefunded) return 'Đã hoàn tiền';
    if (overdue) return 'Quá hạn';
    return switch (status.toLowerCase()) {
      'paid' => 'Đã thanh toán',
      'unpaid' => 'Chưa thanh toán',
      'pending' => 'Đang xử lý',
      'cancelled' => 'Đã hủy',
      'overdue' => 'Quá hạn',
      _ => status.isEmpty ? '—' : status,
    };
  }

  String get fundsLabel => switch (fundsStatus) {
    'NotReceived' => 'Chưa nhận tiền',
    'Held' => 'Đã thu, chưa đối soát',
    'TransferPending' => 'Chờ đối soát',
    'Transferred' => 'Đã đối soát',
    'RefundPending' => 'Chờ hoàn tiền',
    'Refunded' => 'Đã hoàn tiền',
    _ => '—',
  };
  String get methodLabel => switch (paymentMethod?.toUpperCase()) {
    'CASH' => 'Tiền mặt',
    'VNPAY' => 'VNPay',
    'SEPAY' => 'SePay',
    _ => paymentMethod ?? '—',
  };
}

// Admin-only details. This is the local payment ledger, not a live bank statement.
class SettlementTransactionItem {
  final int id, studentId;
  final String provider, status;
  final String? method,
      orderReference,
      providerOrderId,
      transactionReference,
      refundReference;
  final double amount;
  final DateTime? createdAt, paidAt, refundedAt;

  SettlementTransactionItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      studentId = _i(j['studentId']),
      provider = j['provider'] as String? ?? '',
      status = j['status'] as String? ?? '',
      method = j['method'] as String?,
      orderReference = j['orderReference'] as String?,
      providerOrderId = j['providerOrderId'] as String?,
      transactionReference = j['transactionReference'] as String?,
      refundReference = j['refundReference'] as String?,
      amount = _d(j['amount']),
      createdAt = _dateOrNull(j['createdAt']),
      paidAt = _dateOrNull(j['paidAt']),
      refundedAt = _dateOrNull(j['refundedAt']);

  String get providerLabel => switch (provider) {
    'CASH' => 'Tiền mặt',
    'SEPAY' => 'SePay',
    'VNPAY' => 'VNPay',
    _ => provider,
  };
  String get statusLabel => switch (status) {
    'Paid' => 'Đã thanh toán',
    'Pending' => 'Đang chờ',
    'RefundPending' => 'Chờ hoàn tiền',
    'Refunded' => 'Đã hoàn tiền',
    'Failed' => 'Thất bại',
    'Expired' => 'Hết hạn',
    'Voided' => 'Đã hủy giao dịch',
    'Cancelled' => 'Đã hủy',
    _ => status,
  };
}

class SettlementEvidenceItem {
  final String fileName, contentType;
  final int sizeBytes;
  final DateTime? createdAt;
  SettlementEvidenceItem.fromJson(Map<String, dynamic> j)
    : fileName = j['fileName'] as String? ?? 'chung-tu',
      contentType = j['contentType'] as String? ?? 'application/octet-stream',
      sizeBytes = _i(j['sizeBytes']),
      createdAt = _dateOrNull(j['createdAt']);
}

class SettlementReviewData {
  final FeeItem fee;
  final double? recordedAmount;
  final bool canConfirm, canDownloadStatement;
  final String? blockReason;
  final List<SettlementTransactionItem> transactions;
  final SettlementEvidenceItem? evidence;

  SettlementReviewData.fromJson(Map<String, dynamic> j)
    : fee = FeeItem.fromJson(Map<String, dynamic>.from(j['fee'] as Map)),
      recordedAmount = j['recordedAmount'] == null
          ? null
          : _d(j['recordedAmount']),
      canConfirm = j['canConfirm'] == true,
      canDownloadStatement = j['canDownloadStatement'] == true,
      blockReason = j['blockReason'] as String?,
      transactions = asListDyn(
        j['transactions'],
      ).map(SettlementTransactionItem.fromJson).toList(),
      evidence = j['evidence'] is Map
          ? SettlementEvidenceItem.fromJson(
              Map<String, dynamic>.from(j['evidence'] as Map),
            )
          : null;

  double? get internalDifference =>
      recordedAmount == null ? null : recordedAmount! - fee.totalAmount;
}

// ===================== ĐĂNG KÝ HỌC PHẦN =====================
class StudyAttempt {
  final String kind;
  final String grade;
  final double? score;
  final String term;

  StudyAttempt.fromJson(Map<String, dynamic>? j)
    : kind = j?['kind'] as String? ?? 'New',
      grade = j?['previousGrade'] as String? ?? '',
      score = (j?['previousScore'] as num?)?.toDouble(),
      term = j?['previousTerm'] as String? ?? '';

  String get label => labelFor(kind);

  static String labelFor(String? kind) => switch (kind) {
    'Improvement' => 'Học cải thiện',
    'Retake' => 'Học lại',
    'New' => 'Học mới',
    _ => 'Chưa xác định',
  };

  String get previous => [
    if (grade.isNotEmpty) grade,
    if (score != null) '${score!.toStringAsFixed(2)}/10',
    if (term.isNotEmpty) term,
  ].join(' · ');
}

class SemesterGpa {
  final bool complete;
  final double gpa;
  final double average;
  final Map<int, bool?> counted;
  SemesterGpa.fromJson(Map<String, dynamic> j)
    : complete = j['isCompleted'] == true,
      gpa = _d(j['gpa4']),
      average = _d(j['average10']),
      counted = {
        for (final subject in j['subjects'] as List? ?? const [])
          _i(subject['subjectId']): subject['countsTowardCumulative'] as bool?,
      };
}

class StudentTranscript {
  final double gpa;
  final double average;
  final int credits;
  final int passedCredits;
  final Map<int, SemesterGpa> terms;
  StudentTranscript.fromJson(Map<String, dynamic> j)
    : gpa = _d(j['cumulativeGpa4']),
      average = _d(j['cumulativeAverage10']),
      credits = _i(j['cumulativeCredits']),
      passedCredits = _i(j['cumulativePassedCredits']),
      terms = {
        for (final term in j['semesters'] as List? ?? const [])
          _i(term['sessionId']): SemesterGpa.fromJson(
            term as Map<String, dynamic>,
          ),
      };
}

class ClassSessionItem {
  final StudyAttempt attempt;
  final int id;
  final String className;
  final String subjectName;
  final int sessionId;
  final String? teacherName;
  final int maxStudents;
  final int enrolledCount;
  final int status;
  final DateTime registrationStart;
  final DateTime registrationEnd;
  final DateTime startDate;
  final DateTime endDate;

  ClassSessionItem.fromJson(Map<String, dynamic> j)
    : attempt = StudyAttempt.fromJson(j['attempt'] as Map<String, dynamic>?),
      id = _i(j['id']),
      className = (j['className'] ?? '') as String,
      subjectName = (j['subjectName'] ?? '') as String,
      sessionId = _i(j['sessionId']),
      teacherName = j['homeroomTeacherName'] as String?,
      maxStudents = _i(j['maxStudents']),
      enrolledCount = _i(j['enrolledCount']),
      status = _i(j['status']),
      registrationStart = _date(j['registrationStart']),
      registrationEnd = _date(j['registrationEnd']),
      startDate = _date(j['startDate']),
      endDate = _date(j['endDate']);

  static const statusNames = [
    'Dự kiến',
    'Đang mở đăng ký',
    'Đã đầy',
    'Đã xác nhận',
    'Đang diễn ra',
    'Đã kết thúc',
    'Đã huỷ',
  ];
  String get statusName =>
      status >= 0 && status < statusNames.length ? statusNames[status] : '—';
}

class EnrollItem {
  final StudyAttempt attempt;
  final int id;
  final int subjectId;
  final String subjectName;
  final int sessionId;
  final String? sessionName;
  final int? classSessionId;
  final String? className;
  final int? classSessionStatus;
  final int credits;

  EnrollItem.fromJson(Map<String, dynamic> j)
    : attempt = StudyAttempt.fromJson(j['attempt'] as Map<String, dynamic>?),
      id = _i(j['id']),
      subjectId = _i(j['subjectId']),
      subjectName = (j['subjectName'] ?? '') as String,
      sessionId = _i(j['sessionId']),
      sessionName = j['sessionName'] as String?,
      classSessionId = j['classSessionId'] == null
          ? null
          : _i(j['classSessionId']),
      className = j['className'] as String?,
      classSessionStatus = j['classSessionStatus'] == null
          ? null
          : _i(j['classSessionStatus']),
      credits = _i(j['credits'] ?? j['subjectCredits']);

  bool get canCancelRegistration =>
      classSessionStatus == 1 || classSessionStatus == 2;
}

// ===================== GIÁO VIÊN =====================
class TeacherClassSession {
  final int id;
  final String className;
  final String subjectName;
  final int sessionId;
  final bool hasAttendance;
  final int status;

  TeacherClassSession.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      className = (j['className'] ?? '') as String,
      subjectName = (j['subjectName'] ?? '') as String,
      sessionId = _i(j['sessionId']),
      hasAttendance = j['hasAttendance'] == true,
      status = _i(j['status']);

  String get label => '$subjectName – $className';

  bool get isCancelled => status == 6;
}

class TeacherStudent {
  final int id;
  final String firstName;
  final String lastName;

  TeacherStudent.fromJson(Map<String, dynamic> j)
    : id = _i(j['id'] ?? j['studentId']),
      firstName = (j['firstName'] ?? '') as String,
      lastName = (j['lastName'] ?? '') as String;

  String get fullName => '$firstName $lastName'.trim();
}

class AttendanceStudent {
  final int enrollId;
  final int studentId;
  final String studentName;
  bool present;
  String note;

  AttendanceStudent.fromJson(Map<String, dynamic> j)
    : enrollId = _i(j['enrollId']),
      studentId = _i(j['studentId']),
      studentName = (j['studentName'] ?? '') as String,
      present =
          j['present'] != false, // chưa điểm danh (null) => mặc định có mặt
      note = (j['note'] ?? '') as String;
}

// ===================== QUẢN TRỊ =====================
class DashboardData {
  final int totalStudents, studyingStudents, suspendedStudents, onLeaveStudents;
  final int droppedOutStudents, graduatedStudents, totalTeachers;
  final int totalClasses, plannedClasses, registrationClasses, confirmedClasses;
  final int inProgressClasses, completedClasses, cancelledClasses;
  final int totalSessions, activeSessions, completedSessions;
  final int totalFees, paidFees, unpaidFees;
  final double expectedAmount, paidAmount, heldAmount, transferredAmount;
  final double unpaidAmount,
      transferPendingAmount,
      refundPendingAmount,
      refundedAmount;
  final DateTime generatedAt;

  DashboardData.fromJson(Map<String, dynamic> j)
    : totalStudents = _i(j['totalStudents']),
      studyingStudents = _i(j['studyingStudents']),
      suspendedStudents = _i(j['suspendedStudents']),
      onLeaveStudents = _i(j['onLeaveStudents']),
      droppedOutStudents = _i(j['droppedOutStudents']),
      graduatedStudents = _i(j['graduatedStudents']),
      totalTeachers = _i(j['totalTeachers']),
      totalClasses = _i(j['totalClasses']),
      plannedClasses = _i(j['plannedClasses']),
      registrationClasses = _i(j['registrationClasses']),
      confirmedClasses = _i(j['confirmedClasses']),
      inProgressClasses = _i(j['inProgressClasses']),
      completedClasses = _i(j['completedClasses']),
      cancelledClasses = _i(j['cancelledClasses']),
      totalSessions = _i(j['totalSessions']),
      activeSessions = _i(j['activeSessions']),
      completedSessions = _i(j['completedSessions']),
      totalFees = _i(j['totalFees']),
      paidFees = _i(j['paidFees']),
      unpaidFees = _i(j['unpaidFees']),
      expectedAmount = _d(j['totalExpectedAmount']),
      paidAmount = _d(j['totalPaidAmount']),
      heldAmount = _d(j['totalHeldAmount']),
      transferredAmount = _d(j['totalTransferredAmount']),
      unpaidAmount = _d(j['totalUnpaidAmount']),
      transferPendingAmount = _d(j['totalTransferPendingAmount']),
      refundPendingAmount = _d(j['totalRefundPendingAmount']),
      refundedAmount = _d(j['totalRefundedAmount']),
      generatedAt = _date(j['generatedAt']);
}

/// Báo cáo học phí: dùng cho cả "tổng quan" và "theo học kỳ".
class TuitionReport {
  final DateTime? generatedAt;
  final String? sessionName;
  final String? academicYear;
  final int totalFees,
      totalStudents,
      paidFees,
      unpaidFees,
      pendingFees,
      overdueFees;
  final double totalAmount,
      totalLateFee,
      expectedAmount,
      paidAmount,
      unpaidAmount;
  final double overdueAmount, heldAmount, transferredAmount;
  final double transferPendingAmount, refundPendingAmount, refundedAmount;
  final int sePayCount;
  final double sePayAmount;

  TuitionReport.fromJson(Map<String, dynamic> j)
    : generatedAt = _dateOrNull(j['generatedAt']),
      sessionName = j['sessionName'] as String?,
      academicYear = j['academicYear'] as String?,
      totalFees = _i(j['totalFees']),
      totalStudents = _i(j['totalStudents']),
      paidFees = _i(j['paidFees']),
      unpaidFees = _i(j['unpaidFees']),
      pendingFees = _i(j['pendingFees']),
      overdueFees = _i(j['overdueFees']),
      totalAmount = _d(j['totalAmount']),
      totalLateFee = _d(j['totalLateFee']),
      expectedAmount = _d(j['totalExpectedAmount']),
      paidAmount = _d(j['totalPaidAmount']),
      unpaidAmount = _d(j['totalUnpaidAmount']),
      overdueAmount = _d(j['totalOverdueAmount']),
      heldAmount = _d(j['totalHeldAmount']),
      transferredAmount = _d(j['totalTransferredAmount']),
      transferPendingAmount = _d(j['totalTransferPendingAmount']),
      refundPendingAmount = _d(j['totalRefundPendingAmount']),
      refundedAmount = _d(j['totalRefundedAmount']),
      sePayCount = _i(j['sePayPaymentCount']),
      sePayAmount = _d(j['sePayPaidAmount']);
}

class TuitionRate {
  final int id;
  final int sessionId;
  final String? sessionName;
  final double pricePerCredit;

  TuitionRate.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      sessionId = _i(j['sessionId']),
      sessionName = (j['session'] is Map)
          ? (j['session']['name'] as String?)
          : null,
      pricePerCredit = _d(j['pricePerCredit']);
}

class SessionItem {
  final int id;
  final String name;
  final DateTime start;
  final DateTime end;
  final int maxCredits;
  final String academicYear;
  final int academicYearId;
  final int semesterNumber;
  final bool isFinalSemester;
  final int status;

  SessionItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = (j['name'] ?? '') as String,
      start = _date(j['start']),
      end = _date(j['end']),
      maxCredits = _i(j['maxCredits']),
      academicYear =
          (j['academicYearDisplayName'] ?? j['academicYear'] ?? '') as String,
      semesterNumber = _i(j['semesterNumber']),
      academicYearId = _i(j['academicYearId']),
      isFinalSemester = j['isFinalSemester'] == true,
      status = _i(j['status']);

  // Khớp với AddClassSession. Có thể chuẩn bị lớp trước khi kích hoạt kỳ.
  bool canOpenClass(Iterable<AcademicYearItem> years, DateTime today) =>
      (status == 0 || status == 1) &&
      _calendarDay(end) >= _calendarDay(today) &&
      years.any(
        (year) =>
            year.id == academicYearId && year.isCurrent && year.status == 1,
      );

  String get statusName => switch (status) {
    1 => 'Đang diễn ra',
    2 => 'Đã kết thúc',
    _ => 'Dự kiến',
  };
}

class SubjectItem {
  final int id;
  final String name;
  final int credits;

  SubjectItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = (j['name'] ?? '') as String,
      credits = _i(j['credits']);
}

class StudentRow {
  final int id;
  final String fullName;
  final String? keyId;
  final String? majorName;
  final int majorId;
  final int? curriculumId;
  final int? status;
  final int yearLevel;
  final DateTime dob;

  StudentRow.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      fullName = ((j['fullName'] as String?)?.trim().isNotEmpty ?? false)
          ? (j['fullName'] as String).trim()
          : '${j['firstName'] ?? ''} ${j['lastName'] ?? ''}'.trim(),
      keyId = j['keyId'] as String?,
      majorName = j['majorName'] as String?,
      majorId = _i(j['majorId']),
      curriculumId = j['curriculumId'] == null ? null : _i(j['curriculumId']),
      status = j['status'] == null ? null : _i(j['status']),
      yearLevel = _i(j['yearLevel']),
      dob = _date(j['dob']);
}

class TeacherRow {
  final int id;
  final String fullName;
  final String qualification;
  final int yearsOfExperience;

  TeacherRow.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      fullName = '${j['firstName'] ?? ''} ${j['lastName'] ?? ''}'.trim(),
      qualification = (j['qualification'] ?? '') as String,
      yearsOfExperience = _i(j['yearOfEx']);
}

class LeaveItem {
  final int id;
  final int studentId;
  final String studentName;
  final DateTime startDate;
  final DateTime expectedReturnDate;
  final DateTime? actualReturnDate;
  final String reason;
  final int status; // 1 Chờ duyệt, 2 Đã duyệt, 3 Từ chối, 4 Đã kết thúc
  final String? adminNote;
  final DateTime createdAt;

  LeaveItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      studentId = _i(j['studentId']),
      studentName = (j['studentName'] ?? '') as String,
      startDate = _date(j['startDate']),
      expectedReturnDate = _date(j['expectedReturnDate']),
      actualReturnDate = _dateOrNull(j['actualReturnDate']),
      reason = (j['reason'] ?? '') as String,
      status = _i(j['status']),
      adminNote = j['adminNote'] as String?,
      createdAt = _date(j['createdAt']);

  String get statusName => switch (status) {
    1 => 'Chờ duyệt',
    2 => 'Đã duyệt',
    3 => 'Bị từ chối',
    4 => 'Đã kết thúc',
    _ => '—',
  };
}

/// Kết quả phân trang của backend: {data, totalItems, pageNumber, pageSize}.
class PagedList<T> {
  final List<T> items;
  final int totalItems;
  final int pageNumber;
  PagedList(this.items, this.totalItems, this.pageNumber);
}

// ===================== ADMIN: DANH MỤC & ĐÀO TẠO =====================

class MajorItem {
  final int id;
  final String name;
  final int requiredCredits;
  final double? minimumGraduationGpa;

  MajorItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = (j['name'] ?? '') as String,
      requiredCredits = _i(j['requiredCredits']),
      minimumGraduationGpa = j['minimumGraduationGpa'] == null
          ? null
          : _d(j['minimumGraduationGpa']);
}

class MajorSubjectItem {
  final int majorId;
  final String majorName;
  final int subjectId;
  final String subjectName;
  final int yearLevel;
  final bool? isRequired;

  MajorSubjectItem.fromJson(Map<String, dynamic> j)
    : majorId = _i(j['majorId']),
      majorName = (j['majorName'] ?? '') as String,
      subjectId = _i(j['subjectId']),
      subjectName = (j['subjectName'] ?? '') as String,
      yearLevel = _i(j['yearLevel']),
      isRequired = j['isRequired'] as bool?;
}

class ClassItem {
  final int id;
  final String name;
  final int sessionCount;

  ClassItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = (j['name'] ?? '') as String,
      sessionCount = (j['classSessions'] is List)
          ? (j['classSessions'] as List).length
          : 0;
}

/// Lớp học phần (ClassSession) – góc nhìn Admin.
class AdminClassSession {
  final int id;
  final int classId;
  final String className;
  final int subjectId;
  final String subjectName;
  final int sessionId;
  final int? homeroomTeacherId;
  final String homeroomTeacherName;
  final bool hasAttendance;
  final int totalSessions;
  final int minStudents;
  final int maxStudents;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime registrationStart;
  final DateTime registrationEnd;
  final int status;
  final int enrolledCount;
  final DateTime? paymentStartDate;
  final DateTime? paymentEndDate;

  AdminClassSession.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      classId = _i(j['classId']),
      className = (j['className'] ?? '') as String,
      subjectId = _i(j['subjectId']),
      subjectName = (j['subjectName'] ?? '') as String,
      sessionId = _i(j['sessionId']),
      homeroomTeacherId = j['homeroomTeacherId'] == null
          ? null
          : _i(j['homeroomTeacherId']),
      homeroomTeacherName = (j['homeroomTeacherName'] ?? '') as String,
      hasAttendance = j['hasAttendance'] == true,
      totalSessions = _i(j['totalSessions']),
      minStudents = _i(j['minStudents']),
      maxStudents = _i(j['maxStudents']),
      startDate = _date(j['startDate']),
      endDate = _date(j['endDate']),
      registrationStart = _date(j['registrationStart']),
      registrationEnd = _date(j['registrationEnd']),
      status = _i(j['status']),
      enrolledCount = _i(j['enrolledCount']),
      paymentStartDate = _dateOrNull(j['paymentStartDate']),
      paymentEndDate = _dateOrNull(j['paymentEndDate']);

  static const statusNames = <int, String>{
    0: 'Dự kiến',
    1: 'Đang mở đăng ký',
    2: 'Đã đầy',
    3: 'Đã xác nhận',
    4: 'Đang học',
    5: 'Hoàn thành',
    6: 'Đã huỷ',
    7: 'Đã đóng đăng ký',
    8: 'Chờ duyệt thanh toán',
    9: 'Đang mở thanh toán',
    10: 'Đã đóng thanh toán',
  };
  String get statusName => statusNames[status] ?? 'Không rõ ($status)';

  /// Chỉ cho xác nhận / huỷ khi lớp chưa hoàn thành hoặc chưa bị huỷ.
  bool get canConfirmOrCancel => status != 5 && status != 6;
  bool get awaitingPaymentApproval => status == 8;

  bool canSchedule(Set<int> openSessionIds, DateTime today) =>
      status == 3 &&
      openSessionIds.contains(sessionId) &&
      _calendarDay(endDate) >= _calendarDay(today);
}

class PaymentSummary {
  final int classSessionId;
  final String className;
  final String subjectName;
  final int totalStudents;
  final int paidCount;
  final int unpaidCount;
  final double collectedAmount;
  final double unpaidAmount;
  final DateTime? paymentStartDate;
  final DateTime? paymentEndDate;
  final int status;

  PaymentSummary.fromJson(Map<String, dynamic> j)
    : classSessionId = _i(j['classSessionId']),
      className = (j['className'] ?? '') as String,
      subjectName = (j['subjectName'] ?? '') as String,
      totalStudents = _i(j['totalStudents']),
      paidCount = _i(j['paidCount']),
      unpaidCount = _i(j['unpaidCount']),
      collectedAmount = _d(j['collectedAmount']),
      unpaidAmount = _d(j['unpaidAmount']),
      paymentStartDate = _dateOrNull(j['paymentStartDate']),
      paymentEndDate = _dateOrNull(j['paymentEndDate']),
      status = _i(j['status']);
}

class StudyPeriodItem {
  final int id;
  final String name;
  final int periodNumber;
  final String startTime;
  final String endTime;
  final bool isActive;

  StudyPeriodItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = (j['name'] ?? '') as String,
      periodNumber = _i(j['periodNumber']),
      startTime = _normalizeTime(j['startTime']),
      endTime = _normalizeTime(j['endTime']),
      isActive = j['isActive'] != false;

  /// Chuẩn hóa thời gian nhận từ backend.
  static String _normalizeTime(dynamic value) {
    if (value == null) return '00:00:00';

    final time = value.toString().trim();

    final match = RegExp(
      r'^(\d{1,2}):(\d{2})(?::(\d{2})(?:\.(\d{1,7}))?)?$',
    ).firstMatch(time);

    if (match == null) return time;

    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final second = int.tryParse(match.group(3) ?? '0') ?? 0;

    if (hour > 23 || minute > 59 || second > 59) {
      return time;
    }

    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}:'
        '${second.toString().padLeft(2, '0')}';
  }

  /// JSON dùng khi tạo mới.
  Map<String, dynamic> toCreateJson() => {
    'name': name,
    'periodNumber': periodNumber,
    'startTime': _normalizeTime(startTime),
    'endTime': _normalizeTime(endTime),
    'isActive': isActive,
  };

  /// JSON dùng khi cập nhật.
  Map<String, dynamic> toJson() => {'id': id, ...toCreateJson()};
}

class AcademicYearItem {
  final int id;
  final DateTime startDate;
  final DateTime endDate;
  final bool isCurrent;
  final int status; // 0 Dự kiến, 1 Đang diễn ra, 2 Đã hoàn thành, 3 Đã đóng
  final int totalSessions;
  final DateTime? closedAt;
  final String? closeConfirmation;

  AcademicYearItem.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      startDate = _date(j['startDate']),
      endDate = _date(j['endDate']),
      isCurrent = j['isCurrent'] == true,
      status = _i(j['status']),
      totalSessions = _i(j['totalSessions']),
      closedAt = _dateOrNull(j['closedAt']),
      closeConfirmation = j['closeConfirmation'] as String?;

  String get displayName => '${startDate.year} - ${endDate.year}';
  String get statusName => switch (status) {
    1 => 'Đang diễn ra',
    2 => 'Đã hoàn thành',
    3 => 'Đã đóng',
    _ => 'Dự kiến',
  };
}

/// Chi tiết sinh viên dùng để điền sẵn form sửa.
class StudentDetail {
  final int id;
  final String firstName;
  final String lastName;
  final DateTime dob;
  final DateTime dateOfJoin;
  final String? keyId;
  final int majorId;
  final String? majorName;
  final int yearLevel;

  StudentDetail.fromJson(Map<String, dynamic> j)
    : id = _i(j['id']),
      firstName = (j['firstName'] ?? '') as String,
      lastName = (j['lastName'] ?? '') as String,
      dob = _date(j['dob']),
      dateOfJoin = _date(j['dateOfJoin']),
      keyId = j['keyId'] as String?,
      majorId = _i(j['majorId']),
      majorName = j['majorName'] as String?,
      yearLevel = _i(j['yearLevel']);
}

// ===================== ADMIN: BÁO CÁO HỌC TẬP =====================

class SessionReport {
  final int sessionId;
  final String sessionName;
  final String academicYear;
  final int semesterNumber;
  final String status;
  final int totalClasses;
  final int completedClasses;
  final int cancelledClasses;
  final int inProgressClasses;
  final int totalEnrollments;
  final int totalStudents;
  final int completedStudents;
  final int failedStudents;
  final int? failedScoreStudents;
  final int droppedStudents;
  final int paymentExpiredStudents;
  final int pendingEnrollments;
  final int totalFinalizedScores;
  final int missingFinalizedScores;
  final double? averageTotalScore;
  final double? averageGpa;
  final int passedStudents;
  final double passRate;
  final double failRate;

  SessionReport.fromJson(Map<String, dynamic> j)
    : sessionId = _i(j['sessionId']),
      sessionName = (j['sessionName'] ?? '') as String,
      academicYear = (j['academicYear'] ?? '') as String,
      semesterNumber = _i(j['semesterNumber']),
      status = (j['status'] ?? '').toString(),
      totalClasses = _i(j['totalClasses']),
      completedClasses = _i(j['completedClasses']),
      cancelledClasses = _i(j['cancelledClasses']),
      inProgressClasses = _i(j['inProgressClasses']),
      totalEnrollments = _i(j['totalEnrollments']),
      totalStudents = _i(j['totalStudents']),
      completedStudents = _i(j['completedStudents']),
      failedStudents = _i(j['failedStudents']),
      failedScoreStudents = j['failedScoreStudents'] == null
          ? null
          : _i(j['failedScoreStudents']),
      droppedStudents = _i(j['droppedStudents']),
      paymentExpiredStudents = _i(j['paymentExpiredStudents']),
      pendingEnrollments = _i(j['pendingEnrollments']),
      totalFinalizedScores = _i(j['totalFinalizedScores']),
      missingFinalizedScores = _i(j['missingFinalizedScores']),
      averageTotalScore = j['averageTotalScore'] == null
          ? null
          : _d(j['averageTotalScore']),
      averageGpa = j['averageGPA'] == null ? null : _d(j['averageGPA']),
      passedStudents = _i(j['passedStudents']),
      passRate = _d(j['passRate']),
      failRate = _d(j['failRate']);
}

class AcademicYearReport {
  final int academicYearId;
  final String academicYearName;
  final String status;
  final int totalSessions;
  final int completedSessions;
  final int totalClasses;
  final int totalStudents;
  final int totalEnrollments;
  final int passedStudents;
  final int failedStudents;
  final int droppedStudents;
  final int paymentExpiredStudents;
  final double? averageTotalScore;
  final double? averageGpa;
  final double passRate;
  final List<SessionReport> sessions;

  AcademicYearReport.fromJson(Map<String, dynamic> j)
    : academicYearId = _i(j['academicYearId']),
      academicYearName = (j['academicYearName'] ?? '') as String,
      status = (j['status'] ?? '').toString(),
      totalSessions = _i(j['totalSessions']),
      completedSessions = _i(j['completedSessions']),
      totalClasses = _i(j['totalClasses']),
      totalStudents = _i(j['totalStudents']),
      totalEnrollments = _i(j['totalEnrollments']),
      passedStudents = _i(j['passedStudents']),
      failedStudents = _i(j['failedStudents']),
      droppedStudents = _i(j['droppedStudents']),
      paymentExpiredStudents = _i(j['paymentExpiredStudents']),
      averageTotalScore = j['averageTotalScore'] == null
          ? null
          : _d(j['averageTotalScore']),
      averageGpa = j['averageGPA'] == null ? null : _d(j['averageGPA']),
      passRate = _d(j['passRate']),
      sessions = asListDyn(j['sessions']).map(SessionReport.fromJson).toList();
}

List<Map<String, dynamic>> asListDyn(dynamic v) => (v is List)
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];
