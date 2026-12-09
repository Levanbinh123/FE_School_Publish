import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/stat.dart';

/// Báo cáo học phí: tổng quan toàn trường hoặc theo từng học kỳ.
class TuitionReportScreen extends StatefulWidget {
  const TuitionReportScreen({super.key});

  @override
  State<TuitionReportScreen> createState() => _TuitionReportScreenState();
}

class _TuitionReportScreenState extends State<TuitionReportScreen> {
  late final Future<List<SessionItem>> _sessions = SchoolApi.instance.sessions();
  int? _sessionId; // null = tổng quan

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: FutureBuilder<List<SessionItem>>(
            future: _sessions,
            builder: (context, snap) {
              final sessions = snap.data ?? const <SessionItem>[];
              return DropdownButtonFormField<int?>(
                value: _sessionId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Phạm vi báo cáo', isDense: true),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Tổng quan toàn trường')),
                  for (final s in sessions)
                    DropdownMenuItem<int?>(
                        value: s.id,
                        child: Text('${s.name} – ${s.academicYear}',
                            overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _sessionId = v),
              );
            },
          ),
        ),
        Expanded(
          child: AsyncBody<TuitionReport>(
            key: ValueKey(_sessionId),
            load: () => _sessionId == null
                ? SchoolApi.instance.tuitionOverview()
                : SchoolApi.instance.tuitionBySession(_sessionId!),
            builder: (context, r, reload) {
              final collected =
                  r.expectedAmount > 0 ? r.paidAmount / r.expectedAmount : 0.0;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                children: [
                  if (r.sessionName != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${r.sessionName} – ${r.academicYear ?? ''}',
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                  ProgressCard(
                    title: 'Tiến độ thu học phí',
                    leftText: 'Đã thu ${fmtMoney(r.paidAmount)}',
                    rightText: 'Dự kiến ${fmtMoney(r.expectedAmount)}',
                    fraction: collected,
                  ),
                  const SectionTitle('Số tiền'),
                  StatGrid([
                    StatItem('Tổng phải thu', fmtMoney(r.totalAmount), Icons.account_balance_wallet),
                    StatItem('Đã thu', fmtMoney(r.paidAmount), Icons.check_circle,
                        color: Colors.green.shade700),
                    StatItem('Chưa thu', fmtMoney(r.unpaidAmount), Icons.pending_actions,
                        color: Colors.orange.shade800),
                    StatItem('Quá hạn', fmtMoney(r.overdueAmount), Icons.warning_amber,
                        color: Colors.red.shade700),
                    if (r.totalLateFee > 0)
                      StatItem('Phí trễ hạn', fmtMoney(r.totalLateFee), Icons.timer_off),
                  ]),
                  const SectionTitle('Số lượng khoản phí'),
                  StatGrid([
                    StatItem('Tổng khoản', '${r.totalFees}', Icons.receipt_long),
                    StatItem('Sinh viên', '${r.totalStudents}', Icons.groups),
                    StatItem('Đã thanh toán', '${r.paidFees}', Icons.check_circle,
                        color: Colors.green.shade700),
                    StatItem('Chưa thanh toán', '${r.unpaidFees}', Icons.pending_actions),
                    if (_sessionId == null)
                      StatItem('Đang xử lý', '${r.pendingFees}', Icons.hourglass_bottom),
                    StatItem('Quá hạn', '${r.overdueFees}', Icons.warning_amber,
                        color: Colors.red.shade700),
                  ]),
                  const SectionTitle('Dòng tiền'),
                  StatGrid([
                    StatItem('Đang giữ', fmtMoney(r.heldAmount), Icons.lock_clock,
                        color: Colors.orange.shade800),
                    StatItem('Đã chuyển', fmtMoney(r.transferredAmount), Icons.send,
                        color: Colors.grey.shade800),
                    if (_sessionId == null) ...[
                      StatItem('Chờ chuyển', fmtMoney(r.transferPendingAmount), Icons.schedule_send),
                      StatItem('Chờ hoàn tiền', fmtMoney(r.refundPendingAmount), Icons.undo),
                      StatItem('Đã hoàn tiền', fmtMoney(r.refundedAmount), Icons.assignment_return),
                      StatItem('SePay (${r.sePayCount} GD)', fmtMoney(r.sePayAmount), Icons.qr_code_2),
                    ],
                  ]),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
