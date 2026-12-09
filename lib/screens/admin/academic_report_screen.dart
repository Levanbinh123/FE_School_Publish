import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/stat.dart';

String _fmtNum(double? v) => v == null ? '—' : v.toStringAsFixed(2);
String _pct(double v) => '${v.toStringAsFixed(1)}%';

/// Báo cáo học tập của một năm học (kèm từng học kỳ).
class AcademicYearReportScreen extends StatelessWidget {
  final AcademicYearItem year;
  const AcademicYearReportScreen({super.key, required this.year});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Báo cáo năm ${year.displayName}')),
    body: AsyncBody<AcademicYearReport>(
      load: () => SchoolApi.instance.academicYearReport(year.id),
      builder: (context, r, reload) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          StatGrid([
            StatItem(
              'Học kỳ',
              '${r.completedSessions}/${r.totalSessions}',
              Icons.date_range,
            ),
            StatItem('Lớp học phần', '${r.totalClasses}', Icons.class_),
            StatItem('Sinh viên', '${r.totalStudents}', Icons.groups),
            StatItem('Lượt đăng ký', '${r.totalEnrollments}', Icons.how_to_reg),
            StatItem(
              'Đạt',
              '${r.passedStudents}',
              Icons.check_circle,
              color: Colors.green.shade700,
            ),
            StatItem(
              'Không đạt',
              '${r.failedStudents}',
              Icons.cancel,
              color: Colors.red.shade700,
            ),
            StatItem('Bỏ học phần', '${r.droppedStudents}', Icons.exit_to_app),
            StatItem(
              'Quá hạn đóng phí',
              '${r.paymentExpiredStudents}',
              Icons.money_off,
            ),
            StatItem('Điểm TB', _fmtNum(r.averageTotalScore), Icons.grade),
            StatItem('GPA TB', _fmtNum(r.averageGpa), Icons.school),
          ]),
          const SizedBox(height: 12),
          ProgressCard(
            title: 'Tỷ lệ đạt',
            leftText: '${r.passedStudents} đạt',
            rightText: _pct(r.passRate),
            fraction: r.passRate / 100,
          ),
          const SectionTitle('Theo học kỳ'),
          if (r.sessions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Năm học này chưa có học kỳ.'),
            ),
          for (final s in r.sessions) _SessionReportCard(s),
        ],
      ),
    ),
  );
}

class _SessionReportCard extends StatelessWidget {
  final SessionReport s;
  const _SessionReportCard(this.s);

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      title: Text(s.sessionName),
      subtitle: Text(
        'Học kỳ ${s.semesterNumber} • ${s.status} • '
        'đạt ${_pct(s.passRate)}',
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _kv(
          'Lớp học phần',
          '${s.totalClasses} (xong ${s.completedClasses}, đang học ${s.inProgressClasses}, huỷ ${s.cancelledClasses})',
        ),
        _kv(
          'Sinh viên / lượt đăng ký',
          '${s.totalStudents} / ${s.totalEnrollments}',
        ),
        _kv('Chờ duyệt', '${s.pendingEnrollments}'),
        _kv(
          'Hoàn thành / không đạt / bỏ',
          '${s.completedStudents} / ${s.failedStudents} / ${s.droppedStudents}',
        ),
        _kv('Quá hạn đóng phí', '${s.paymentExpiredStudents}'),
        _kv(
          'Điểm đã chốt',
          '${s.totalFinalizedScores} (còn thiếu ${s.missingFinalizedScores})',
        ),
        _kv(
          'Điểm TB / GPA TB',
          '${_fmtNum(s.averageTotalScore)} / ${_fmtNum(s.averageGpa)}',
        ),
        _kv('Tỷ lệ đạt / rớt', '${_pct(s.passRate)} / ${_pct(s.failRate)}'),
      ],
    ),
  );

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(k, style: const TextStyle(color: Colors.grey)),
        ),
        Expanded(flex: 5, child: Text(v, textAlign: TextAlign.right)),
      ],
    ),
  );
}

/// Chọn học kỳ -> xem báo cáo học tập của học kỳ đó.
class SessionReportListScreen extends StatelessWidget {
  const SessionReportListScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Báo cáo học tập')),
    body: AsyncBody<List<SessionItem>>(
      load: () async {
        final l = await SchoolApi.instance.sessions();
        l.sort((a, b) => b.start.compareTo(a.start));
        return l;
      },
      builder: (context, items, reload) {
        if (items.isEmpty) return const EmptyView('Chưa có học kỳ nào');
        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final s = items[i];
            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.analytics)),
                title: Text(s.name),
                subtitle: Text('${s.academicYear} • ${s.statusName}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SessionReportScreen(session: s),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class SessionReportScreen extends StatelessWidget {
  final SessionItem session;
  const SessionReportScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(session.name)),
    body: AsyncBody<SessionReport>(
      load: () => SchoolApi.instance.sessionReport(session.id),
      builder: (context, s, reload) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          StatGrid([
            StatItem('Lớp học phần', '${s.totalClasses}', Icons.class_),
            StatItem('Đang học', '${s.inProgressClasses}', Icons.play_circle),
            StatItem('Hoàn thành', '${s.completedClasses}', Icons.done_all),
            StatItem('Đã huỷ', '${s.cancelledClasses}', Icons.block),
            StatItem('Sinh viên', '${s.totalStudents}', Icons.groups),
            StatItem('Lượt đăng ký', '${s.totalEnrollments}', Icons.how_to_reg),
            StatItem(
              'Chờ duyệt',
              '${s.pendingEnrollments}',
              Icons.hourglass_top,
            ),
            StatItem(
              'Quá hạn đóng phí',
              '${s.paymentExpiredStudents}',
              Icons.money_off,
            ),
            StatItem(
              'Đạt',
              '${s.passedStudents}',
              Icons.check_circle,
              color: Colors.green.shade700,
            ),
            StatItem(
              'Không đạt',
              '${s.failedStudents}',
              Icons.cancel,
              color: Colors.red.shade700,
            ),
            StatItem('Điểm TB', _fmtNum(s.averageTotalScore), Icons.grade),
            StatItem('GPA TB', _fmtNum(s.averageGpa), Icons.school),
          ]),
          const SizedBox(height: 12),
          ProgressCard(
            title: 'Tỷ lệ đạt',
            leftText: '${s.passedStudents} đạt / ${s.failedStudents} rớt',
            rightText: _pct(s.passRate),
            fraction: s.passRate / 100,
          ),
          const SizedBox(height: 8),
          Text(
            'Điểm đã chốt: ${s.totalFinalizedScores} • còn thiếu ${s.missingFinalizedScores}',
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
        ],
      ),
    ),
  );
}
