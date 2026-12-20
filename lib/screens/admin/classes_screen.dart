import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/crud.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/stat.dart';
import 'school_email_screen.dart';

// ============================ LỚP ============================

class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  Future<bool?> _form(BuildContext context, {ClassItem? c}) async {
    final v = await showFormSheet(
      context,
      title: c == null ? 'Tạo lớp / phòng học' : 'Sửa tên lớp / phòng học',
      fields: [
        FieldSpec(
          'name',
          'Tên lớp / phòng học',
          initial: c?.name,
          hint: 'VD: P.101',
        ),
      ],
    );

    if (v == null || !context.mounted) return false;

    return runAction(
      context,
      () => c == null
          ? SchoolApi.instance.createClass(v['name'])
          : SchoolApi.instance.updateClass(c.id, v['name']),
      success: c == null ? 'Đã thêm lớp.' : 'Đã cập nhật lớp.',
    );
  }

  @override
  Widget build(BuildContext context) => CrudListScreen<ClassItem>(
    title: 'Lớp / phòng học',
    emptyText: 'Chưa có lớp / phòng học. Nhấn Thêm để tạo lớp.',
    load: SchoolApi.instance.classes,
    searchText: (c) => c.name,
    rowOf: (c) => RowView(
      c.name,
      icon: Icons.class_,
    ),
    onAdd: (c) => _form(c),
    onTap: (c, item) async {
      await Navigator.push(
        c,
        MaterialPageRoute(builder: (_) => ClassSessionsScreen(classItem: item)),
      );
      return true;
    },
    actions: [
      RowAction<ClassItem>('Lớp học phần', Icons.list_alt, (c, item) async {
        await Navigator.push(
          c,
          MaterialPageRoute(
            builder: (_) => ClassSessionsScreen(classItem: item),
          ),
        );
        return true;
      }),
      RowAction<ClassItem>('Sửa', Icons.edit, (c, item) => _form(c, c: item)),
      RowAction<ClassItem>('Xoá', Icons.delete, (c, item) async {
        if (!await confirmDialog(
          c,
          'Xoá lớp',
          'Xoá lớp "${item.name}"? Không xoá được nếu lớp đã có lớp học phần.',
          okText: 'Xoá',
        )) {
          return false;
        }

        if (!c.mounted) return false;

        return runAction(
          c,
          () => SchoolApi.instance.deleteClass(item.id),
          success: 'Đã xoá lớp.',
        );
      }, danger: true),
    ],
  );
}

// ============================ LỚP HỌC PHẦN ============================

/// classItem == null: hiển thị toàn bộ lớp học phần.
/// embedded == true: dùng bên trong TabBarView.
class ClassSessionsScreen extends StatelessWidget {
  final ClassItem? classItem;
  final bool embedded;

  const ClassSessionsScreen({super.key, this.classItem, this.embedded = false});

  Color _color(int st) => switch (st) {
    3 || 4 => Colors.green.shade700,
    5 => Colors.grey,
    6 => Colors.red.shade700,
    8 => Colors.deepOrange,
    9 => Colors.teal,
    _ => Colors.orange.shade800,
  };

  // ============================ TẠO LỚP HỌC PHẦN ============================

  Future<bool?> _create(BuildContext context) async {
    late final List<SubjectItem> subjects;
    late final List<SessionItem> sessions;
    late final List<ClassItem> classes;
    late final List<TeacherRow> teachers;

    try {
      subjects = await SchoolApi.instance.subjects();
      sessions = await SchoolApi.instance.classOpeningSessions();

      classes = classItem == null
          ? await SchoolApi.instance.classes()
          : [classItem!];

      teachers = (await SchoolApi.instance.teachers(page: 1, size: 200)).items;
    } catch (e) {
      if (context.mounted) {
        showSnack(context, '$e', error: true);
      }
      return false;
    }

    if (!context.mounted) return false;

    if (sessions.isEmpty) {
      showSnack(
        context,
        'Không có học kỳ còn hiệu lực để mở lớp. '
        'Kiểm tra năm học hiện tại và học kỳ trong Quản lý đào tạo.',
        error: true,
      );
      return false;
    }

    if (subjects.isEmpty || classes.isEmpty) {
      showSnack(
        context,
        'Cần tạo ít nhất 1 lớp / phòng học và 1 môn học. '
        'Tạo lớp tại Quản lý → Lớp / phòng học.',
        error: true,
      );
      return false;
    }

    final v = await showFormSheet(
      context,
      title: 'Mở lớp học phần',
      fields: [
        FieldSpec(
          'classId',
          'Lớp',
          kind: FieldKind.dropdown,
          initial: classItem?.id,
          enabled: classItem == null,
          options: [for (final c in classes) Opt(c.id, c.name)],
        ),
        FieldSpec(
          'subjectId',
          'Môn học',
          kind: FieldKind.dropdown,
          options: [
            for (final s in subjects) Opt(s.id, '${s.name} (${s.credits} TC)'),
          ],
        ),
        FieldSpec(
          'sessionId',
          'Học kỳ',
          kind: FieldKind.dropdown,
          options: [
            for (final s in sessions)
              Opt(s.id, '${s.name} - ${s.academicYear} • ${s.statusName}'),
          ],
        ),
        FieldSpec(
          'teacherId',
          'Giáo viên phụ trách',
          kind: FieldKind.dropdown,
          required: false,
          options: [for (final t in teachers) Opt(t.id, t.fullName)],
        ),
        const FieldSpec(
          'total',
          'Tổng số buổi học',
          kind: FieldKind.integer,
          initial: 15,
          min: 1,
          max: 1000,
        ),
        const FieldSpec(
          'min',
          'Số sinh viên tối thiểu',
          kind: FieldKind.integer,
          initial: 10,
          min: 1,
          max: 1000,
        ),
        const FieldSpec(
          'max',
          'Số sinh viên tối đa',
          kind: FieldKind.integer,
          initial: 40,
          min: 1,
          max: 1000,
        ),
        const FieldSpec('regStart', 'Bắt đầu đăng ký', kind: FieldKind.date),
        const FieldSpec(
          'regEnd',
          'Kết thúc đăng ký',
          kind: FieldKind.date,
          endOfDay: true,
        ),
        const FieldSpec('start', 'Ngày bắt đầu học', kind: FieldKind.date),
        const FieldSpec(
          'end',
          'Ngày kết thúc học',
          kind: FieldKind.date,
          endOfDay: true,
        ),
        const FieldSpec(
          'att',
          'Có điểm danh',
          kind: FieldKind.switchBox,
          initial: true,
          required: false,
        ),
      ],
      validate: (v) {
        if (v['min'] > v['max']) {
          return 'Số sinh viên tối thiểu không được lớn hơn tối đa.';
        }

        if (!(v['regEnd'] as DateTime).isAfter(v['regStart'] as DateTime)) {
          return 'Kết thúc đăng ký phải sau bắt đầu đăng ký.';
        }

        if (!(v['end'] as DateTime).isAfter(v['start'] as DateTime)) {
          return 'Ngày kết thúc học phải sau ngày bắt đầu.';
        }

        if ((v['start'] as DateTime).isBefore(v['regStart'] as DateTime)) {
          return 'Ngày bắt đầu học không được trước ngày mở đăng ký.';
        }

        return null;
      },
    );

    if (v == null || !context.mounted) return false;

    return runAction(
      context,
      () => SchoolApi.instance.createClassSession(
        classId: classItem?.id ?? v['classId'],
        subjectId: v['subjectId'],
        sessionId: v['sessionId'],
        homeroomTeacherId: v['teacherId'],
        hasAttendance: v['att'],
        totalSessions: v['total'],
        minStudents: v['min'],
        maxStudents: v['max'],
        startDate: v['start'],
        endDate: v['end'],
        registrationStart: v['regStart'],
        registrationEnd: v['regEnd'],
      ),
      success: 'Đã mở lớp học phần.',
    );
  }

  // ============================ XÁC NHẬN / HUỶ LỚP ============================

  Future<bool?> _confirm(
    BuildContext c,
    AdminClassSession s,
    bool confirm,
  ) async {
    if (!confirm) return _cancel(c, s);
    if (!await confirmDialog(
      c,
      'Xác nhận lớp học phần',
      'Xác nhận mở lớp "${s.className} - ${s.subjectName}" (${s.enrolledCount} sinh viên)?',
      okText: 'Xác nhận',
    )) return false;
    if (!c.mounted) return false;
    return runAction(c, () => SchoolApi.instance.confirmClassSession(s.id));
  }

  Future<bool?> _cancel(BuildContext c, AdminClassSession s) async {
    late final Map<String, dynamic> preview;
    try {
      preview = await SchoolApi.instance.classCancellationPreview(s.id);
    } catch (e) {
      if (c.mounted) showSnack(c, '$e', error: true);
      return false;
    }
    if (!c.mounted) return false;
    final students = (preview['studentCount'] as num).toInt();
    final refundCount = (preview['refundCount'] as num).toInt();
    final refundAmount = preview['refundAmount'] as num;
    final teacher = preview['hasTeacher'] == true;
    final v = await showFormSheet(
      c,
      title: 'Hủy lớp học phần #${s.id}',
      note: '${s.subjectName} · ${s.className}\n\n'
          'Sinh viên bị ảnh hưởng: $students\n'
          'Khoản học phí chờ hoàn: $refundCount\n'
          'Tổng học phí dự kiến hoàn: ${fmtMoney(refundAmount)}\n'
          'Email thông báo: $students sinh viên${teacher ? ' và 1 giảng viên' : ''}.\n\n'
          'Số tiền trên tính theo học phí, không gồm các giao dịch nộp trùng. '
          'Hệ thống chỉ tạo yêu cầu hoàn tiền, không tự chuyển tiền.',
      submitText: 'Xác nhận hủy lớp',
      fields: const [
        FieldSpec('reason', 'Lý do hủy lớp', minLength: 5, maxLines: 4,
            hint: 'VD: Không đủ số lượng sinh viên tối thiểu'),
      ],
      validate: (values) {
        final reason = (values['reason'] as String).trim();
        return reason.length < 5 || reason.length > 500
            ? 'Lý do phải từ 5 đến 500 ký tự.'
            : null;
      },
    );
    if (v == null || !c.mounted) return false;
    final ok = await runAction(c, () => SchoolApi.instance.cancelClassSession(
      s.id,
      reason: (v['reason'] as String).trim(),
      expectedStudents: students,
      expectedRefundCount: refundCount,
      expectedRefundAmount: refundAmount,
    ));
    if (ok && c.mounted) {
      await Navigator.push(c, MaterialPageRoute(
        builder: (_) => SchoolEmailScreen(classSessionId: s.id),
      ));
    }
    return ok;
  }

  // ============================ THÊM SINH VIÊN ============================

  Future<bool?> _addStudents(BuildContext c, AdminClassSession s) async {
    final ids = await Navigator.push<List<int>>(
      c,
      MaterialPageRoute(builder: (_) => const StudentPickerScreen()),
    );

    if (ids == null || ids.isEmpty || !c.mounted) return false;

    return runAction(
      c,
      () => SchoolApi.instance.addStudentsToClassSession(s.id, ids),
    );
  }

  // ============================ GIA HẠN ĐĂNG KÝ ============================

  Future<bool?> _extendRegistration(BuildContext c, AdminClassSession s) async {
    final now = DateTime.now();

    // Kiểm tra nhanh trước khi mở form.
    if (s.status != 7) {
      showSnack(c, 'Chỉ được gia hạn lớp đã đóng đăng ký.', error: true);
      return false;
    }

    if (now.isBefore(s.registrationEnd)) {
      showSnack(c, 'Lớp chưa hết hạn đăng ký.', error: true);
      return false;
    }

    if (s.enrolledCount >= s.minStudents) {
      showSnack(
        c,
        'Lớp đã đủ số lượng sinh viên tối thiểu, không cần gia hạn.',
        error: true,
      );
      return false;
    }

    final v = await showFormSheet(
      c,
      title: 'Gia hạn thời gian đăng ký',
      fields: [
        FieldSpec(
          'newEnd',
          'Ngày kết thúc đăng ký mới',
          kind: FieldKind.date,
          initial: s.registrationEnd,
          endOfDay: true,
        ),
      ],
      validate: (v) {
        final newEnd = v['newEnd'] as DateTime;

        if (!newEnd.isAfter(s.registrationEnd)) {
          return 'Ngày gia hạn phải sau ngày kết thúc hiện tại '
              '(${fmtDate(s.registrationEnd)}).';
        }

        if (!newEnd.isAfter(DateTime.now())) {
          return 'Ngày gia hạn phải nằm trong tương lai.';
        }

        return null;
      },
    );

    if (v == null || !c.mounted) return false;

    final newEnd = v['newEnd'] as DateTime;

    if (!await confirmDialog(
      c,
      'Xác nhận gia hạn',
      'Gia hạn đăng ký lớp "${s.className} - ${s.subjectName}" '
          'đến ngày ${fmtDate(newEnd)}?',
      okText: 'Gia hạn',
    )) {
      return false;
    }

    if (!c.mounted) return false;

    return runAction(
      c,
      () => SchoolApi.instance.extendClassRegistration(s.id, newEnd),
      success: 'Đã gia hạn thời gian đăng ký.',
    );
  }

  // ============================ MỞ ĐỢT THANH TOÁN ============================

  Future<bool?> _approvePayment(BuildContext c, AdminClassSession s) async {
    if (!await confirmDialog(
      c,
      'Mở đợt thanh toán',
      'Mở đợt thanh toán học phí (7 ngày) cho lớp "${s.className} - ${s.subjectName}"?',
      okText: 'Mở',
    )) {
      return false;
    }

    if (!c.mounted) return false;

    return runAction(c, () => SchoolApi.instance.approvePaymentPeriod(s.id));
  }

  // ============================ THỐNG KÊ THANH TOÁN ============================

  Future<bool?> _summary(BuildContext c, AdminClassSession s) async {
    try {
      final p = await SchoolApi.instance.paymentSummary(s.id);

      if (!c.mounted) return false;

      await showDialog<void>(
        context: c,
        builder: (_) => AlertDialog(
          title: Text('Thanh toán – ${p.className}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProgressCard(
                title: 'Đã nộp',
                leftText: '${p.paidCount}/${p.totalStudents} sinh viên',
                rightText: fmtMoney(p.collectedAmount),
                fraction: p.totalStudents == 0
                    ? 0
                    : p.paidCount / p.totalStudents,
              ),
              const SizedBox(height: 12),
              Text(
                'Chưa nộp: ${p.unpaidCount} sinh viên • ${fmtMoney(p.unpaidAmount)}',
              ),
              if (p.paymentStartDate != null && p.paymentEndDate != null)
                Text(
                  'Hạn: ${fmtDate(p.paymentStartDate!)} → ${fmtDate(p.paymentEndDate!)}',
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (c.mounted) {
        showSnack(c, e.message, error: true);
      }
    }

    return false;
  }

  // ============================ GIAO DIỆN DANH SÁCH ============================

  @override
  Widget build(BuildContext context) => CrudListScreen<AdminClassSession>(
    embedded: embedded,
    title: classItem == null
        ? 'Lớp học phần'
        : 'Lớp học phần – ${classItem!.name}',
    load: () async {
      final l = classItem == null
          ? await SchoolApi.instance.allClassSessions()
          : await SchoolApi.instance.classSessionsOfClass(classItem!.id);

      l.sort((a, b) => b.startDate.compareTo(a.startDate));
      return l;
    },
    emptyText: 'Chưa có lớp học phần',
    searchText: (s) =>
        '${s.className} ${s.subjectName} ${s.homeroomTeacherName}',
    rowOf: (s) => RowView(
      '${s.subjectName.isEmpty ? 'Môn #${s.subjectId}' : s.subjectName}'
      '${classItem == null ? ' • ${s.className}' : ''}',
      subtitle:
          '${fmtDate(s.startDate)} → ${fmtDate(s.endDate)} • '
          '${s.enrolledCount}/${s.maxStudents} SV (tối thiểu ${s.minStudents})'
          '${s.homeroomTeacherName.isEmpty ? '' : '\nGV: ${s.homeroomTeacherName}'}',
      icon: Icons.menu_book,
      badge: StatusChip(s.statusName, _color(s.status)),
    ),
    onAdd: (c) => _create(c),
    actions: [
      RowAction<AdminClassSession>(
        'Thêm sinh viên',
        Icons.person_add,
        _addStudents,
        visible: (s) => s.canConfirmOrCancel,
      ),
      RowAction<AdminClassSession>(
        'Xác nhận lớp',
        Icons.check_circle,
        (c, s) => _confirm(c, s, true),
        visible: (s) => s.status == 10,
      ),

      // NÚT GIA HẠN ĐĂNG KÝ
      RowAction<AdminClassSession>(
        'Gia hạn đăng ký',
        Icons.event_available,
        _extendRegistration,
        visible: (s) =>
            s.status == 7 &&
            DateTime.now().isAfter(s.registrationEnd) &&
            s.enrolledCount < s.minStudents,
      ),

      RowAction<AdminClassSession>(
        'Mở đợt thanh toán',
        Icons.payments,
        _approvePayment,
        visible: (s) => s.awaitingPaymentApproval,
      ),
      RowAction<AdminClassSession>(
        'Thống kê thanh toán',
        Icons.bar_chart,
        _summary,
        visible: (s) => s.status >= 8,
      ),
      RowAction<AdminClassSession>(
        'Huỷ lớp',
        Icons.cancel,
        (c, s) => _confirm(c, s, false),
        danger: true,
        visible: (s) => const [0, 1, 2, 3, 7, 8, 9, 10].contains(s.status),
      ),
      RowAction<AdminClassSession>(
        'Thông báo hủy lớp',
        Icons.mail_outline,
        (c, s) async {
          await Navigator.push(c, MaterialPageRoute(
            builder: (_) => SchoolEmailScreen(classSessionId: s.id),
          ));
          return false;
        },
        visible: (s) => s.status == 6,
      ),
    ],
  );
}

// ============================ CHỌN SINH VIÊN ============================

/// Chọn nhiều sinh viên (có tìm kiếm). Trả về danh sách studentId.
class StudentPickerScreen extends StatefulWidget {
  const StudentPickerScreen({super.key});

  @override
  State<StudentPickerScreen> createState() => _StudentPickerScreenState();
}

class _StudentPickerScreenState extends State<StudentPickerScreen> {
  final _search = TextEditingController();
  final Set<int> _selected = {};
  List<StudentRow> _rows = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final r = await SchoolApi.instance.students(
        page: 1,
        size: 50,
        search: _search.text,
      );

      if (mounted) {
        setState(() => _rows = r.items);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Chọn sinh viên (${_selected.length})')),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton(
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.pop(context, _selected.toList()),
          child: Text('Thêm ${_selected.length} sinh viên'),
        ),
      ),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Tìm theo tên hoặc mã...',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _load(),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _rows.isEmpty
              ? const EmptyView('Không tìm thấy sinh viên')
              : ListView.builder(
                  itemCount: _rows.length,
                  itemBuilder: (context, i) {
                    final s = _rows[i];

                    return CheckboxListTile(
                      value: _selected.contains(s.id),
                      title: Text(s.fullName),
                      subtitle: Text(
                        [
                          if (s.majorName != null) s.majorName!,
                          'Năm ${s.yearLevel}',
                        ].join(' • '),
                      ),
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            _selected.add(s.id);
                          } else {
                            _selected.remove(s.id);
                          }
                        });
                      },
                    );
                  },
                ),
        ),
      ],
    ),
  );
}
