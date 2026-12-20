import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/report_sheet.dart';

const _scoreNote =
    'Điểm trung bình và GPA trung bình được tính trên các lượt học phần đã chốt điểm theo API; '
    'không phải GPA tích lũy của từng sinh viên. Tỷ lệ đạt/rớt tính trên các lượt đã chốt điểm. '
    'Khi chưa có điểm đã chốt, tỷ lệ không áp dụng (—).';

List<ReportRow> _sessionRows(SessionReport s, {String? section}) {
  String group(String title) => section == null ? title : '$section · $title';
  return [
    ReportRow(
      group('Lớp học phần'),
      'Tổng lớp học phần',
      s.totalClasses,
      'lớp',
    ),
    ReportRow(group('Lớp học phần'), 'Đang học', s.inProgressClasses, 'lớp'),
    ReportRow(group('Lớp học phần'), 'Hoàn thành', s.completedClasses, 'lớp'),
    ReportRow(group('Lớp học phần'), 'Đã hủy', s.cancelledClasses, 'lớp'),
    ReportRow(
      group('Sinh viên và đăng ký'),
      'Sinh viên có đăng ký (không trùng)',
      s.totalStudents,
      'người',
    ),
    ReportRow(
      group('Sinh viên và đăng ký'),
      'Tổng lượt đăng ký học phần',
      s.totalEnrollments,
      'lượt',
    ),
    ReportRow(
      group('Sinh viên và đăng ký'),
      'Đã đăng ký hoặc đã được duyệt',
      s.pendingEnrollments,
      'lượt',
    ),
    ReportRow(
      group('Sinh viên và đăng ký'),
      'Hoàn thành học phần (trạng thái)',
      s.completedStudents,
      'lượt',
    ),
    ReportRow(
      group('Sinh viên và đăng ký'),
      'Không đạt (trạng thái đăng ký)',
      s.failedStudents,
      'lượt',
    ),
    ReportRow(
      group('Sinh viên và đăng ký'),
      'Đã bỏ học phần',
      s.droppedStudents,
      'lượt',
    ),
    ReportRow(
      group('Sinh viên và đăng ký'),
      'Quá hạn đóng phí',
      s.paymentExpiredStudents,
      'lượt',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'Số lượt học phần đã chốt điểm',
      s.totalFinalizedScores,
      'lượt',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'Đăng ký đã duyệt còn thiếu điểm chốt',
      s.missingFinalizedScores,
      'lượt',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'Đạt (điểm tổng kết từ 4/10)',
      s.passedStudents,
      'lượt',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'Không đạt (điểm tổng kết dưới 4/10)',
      s.failedScoreStudents,
      'lượt',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'Điểm tổng kết trung bình (thang 10)',
      s.averageTotalScore,
      'điểm',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'GPA trung bình (thang 4)',
      s.averageGpa,
      'điểm',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'Tỷ lệ đạt',
      s.totalFinalizedScores > 0 ? s.passRate : null,
      '%',
    ),
    ReportRow(
      group('Kết quả học tập đã chốt'),
      'Tỷ lệ không đạt',
      s.totalFinalizedScores > 0 ? s.failRate : null,
      '%',
    ),
  ];
}

class SessionReportBody extends StatelessWidget {
  const SessionReportBody({super.key, required this.session});
  final SessionItem session;

  @override
  Widget build(BuildContext context) => AsyncBody<SessionReport>(
    load: () => SchoolApi.instance.sessionReport(session.id),
    builder: (context, s, reload) => ReportSheet(
      title: 'Báo cáo học tập học kỳ',
      scope:
          '${session.name} · Năm học ${session.academicYear} · ${session.statusName}',
      filePrefix: 'BaoCaoHocTap_HK${session.id}',
      reload: reload,
      rows: _sessionRows(s),
      note: _scoreNote,
    ),
  );
}

class AcademicYearReportBody extends StatelessWidget {
  const AcademicYearReportBody({super.key, required this.year});
  final AcademicYearItem year;

  @override
  Widget build(BuildContext context) => AsyncBody<AcademicYearReport>(
    load: () => SchoolApi.instance.academicYearReport(year.id),
    builder: (context, r, reload) {
      final sessions = [...r.sessions]
        ..sort((a, b) => a.semesterNumber.compareTo(b.semesterNumber));
      final graded = r.passedStudents + r.failedStudents;
      return ReportSheet(
        title: 'Báo cáo học tập năm học',
        scope: '${year.displayName} · ${year.statusName}',
        filePrefix: 'BaoCaoHocTap_Nam${year.id}',
        reload: reload,
        rows: [
          ReportRow(
            'Quy mô đào tạo cả năm',
            'Tổng học kỳ',
            r.totalSessions,
            'học kỳ',
          ),
          ReportRow(
            'Quy mô đào tạo cả năm',
            'Học kỳ đã hoàn thành',
            r.completedSessions,
            'học kỳ',
          ),
          ReportRow(
            'Quy mô đào tạo cả năm',
            'Tổng lớp học phần',
            r.totalClasses,
            'lớp',
          ),
          ReportRow(
            'Quy mô đào tạo cả năm',
            'Sinh viên có đăng ký (không trùng trong năm)',
            r.totalStudents,
            'người',
          ),
          ReportRow(
            'Quy mô đào tạo cả năm',
            'Tổng lượt đăng ký học phần',
            r.totalEnrollments,
            'lượt',
          ),
          ReportRow(
            'Quy mô đào tạo cả năm',
            'Đã bỏ học phần',
            r.droppedStudents,
            'lượt',
          ),
          ReportRow(
            'Quy mô đào tạo cả năm',
            'Quá hạn đóng phí',
            r.paymentExpiredStudents,
            'lượt',
          ),
          ReportRow(
            'Kết quả học tập cả năm',
            'Số lượt học phần đã chốt điểm',
            graded,
            'lượt',
          ),
          ReportRow(
            'Kết quả học tập cả năm',
            'Đạt (điểm tổng kết từ 4/10)',
            r.passedStudents,
            'lượt',
          ),
          ReportRow(
            'Kết quả học tập cả năm',
            'Không đạt (điểm tổng kết dưới 4/10)',
            r.failedStudents,
            'lượt',
          ),
          ReportRow(
            'Kết quả học tập cả năm',
            'Điểm tổng kết trung bình (thang 10)',
            r.averageTotalScore,
            'điểm',
          ),
          ReportRow(
            'Kết quả học tập cả năm',
            'GPA trung bình (thang 4)',
            r.averageGpa,
            'điểm',
          ),
          ReportRow(
            'Kết quả học tập cả năm',
            'Tỷ lệ đạt',
            graded > 0 ? r.passRate : null,
            '%',
          ),
          for (final s in sessions)
            ..._sessionRows(
              s,
              section: 'Học kỳ ${s.semesterNumber} – ${s.sessionName}',
            ),
        ],
        note:
            '$_scoreNote ${sessions.isEmpty ? 'Năm học chưa có học kỳ.' : 'Phần cuối trình bày chi tiết từng học kỳ; không cộng số sinh viên của các học kỳ để suy ra số sinh viên cả năm.'}',
      );
    },
  );
}

/// Keep the existing entry points from Quản lý and Năm học.
class AcademicYearReportScreen extends StatelessWidget {
  const AcademicYearReportScreen({super.key, required this.year});
  final AcademicYearItem year;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Báo cáo năm học')),
    body: AcademicYearReportBody(year: year),
  );
}

class SessionReportScreen extends StatelessWidget {
  const SessionReportScreen({super.key, required this.session});
  final SessionItem session;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Báo cáo học kỳ')),
    body: SessionReportBody(session: session),
  );
}

class SessionReportListScreen extends StatelessWidget {
  const SessionReportListScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Báo cáo học tập')),
    body: const AcademicSessionPicker(),
  );
}

class AcademicSessionPicker extends StatelessWidget {
  const AcademicSessionPicker({super.key});
  @override
  Widget build(BuildContext context) => _AcademicPicker<SessionItem>(
    load: () async {
      final items = [...await SchoolApi.instance.sessions()];
      items.sort((a, b) => b.start.compareTo(a.start));
      return items;
    },
    label: 'Học kỳ báo cáo',
    itemLabel: (s) => '${s.name} – ${s.academicYear}',
    emptyText: 'Chưa có học kỳ.',
    body: (s) => SessionReportBody(key: ValueKey(s.id), session: s),
  );
}

class AcademicYearPicker extends StatelessWidget {
  const AcademicYearPicker({super.key});
  @override
  Widget build(BuildContext context) => _AcademicPicker<AcademicYearItem>(
    load: () async {
      final items = [...await SchoolApi.instance.academicYears()];
      items.sort((a, b) => b.startDate.compareTo(a.startDate));
      return items;
    },
    label: 'Năm học báo cáo',
    itemLabel: (y) => y.displayName,
    emptyText: 'Chưa có năm học.',
    body: (y) => AcademicYearReportBody(key: ValueKey(y.id), year: y),
  );
}

class _AcademicPicker<T> extends StatefulWidget {
  const _AcademicPicker({
    required this.load,
    required this.label,
    required this.itemLabel,
    required this.emptyText,
    required this.body,
  });
  final Future<List<T>> Function() load;
  final String label;
  final String Function(T) itemLabel;
  final String emptyText;
  final Widget Function(T) body;

  @override
  State<_AcademicPicker<T>> createState() => _AcademicPickerState<T>();
}

class _AcademicPickerState<T> extends State<_AcademicPicker<T>> {
  late Future<List<T>> _items = widget.load();
  int _selected = 0;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<T>>(
    future: _items,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return ErrorView(
          message: '${snapshot.error}',
          onRetry: () => setState(() {
            _items = widget.load();
            _selected = 0;
          }),
        );
      }
      final items = snapshot.data ?? <T>[];
      if (items.isEmpty) return EmptyView(widget.emptyText);
      final index = _selected < items.length ? _selected : 0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: DropdownButtonFormField<int>(
                  key: ValueKey(index),
                  initialValue: index,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: widget.label),
                  items: [
                    for (var i = 0; i < items.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          widget.itemLabel(items[i]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (n) {
                    if (n != null) setState(() => _selected = n);
                  },
                ),
              ),
            ),
          ),
          Expanded(child: widget.body(items[index])),
        ],
      );
    },
  );
}
