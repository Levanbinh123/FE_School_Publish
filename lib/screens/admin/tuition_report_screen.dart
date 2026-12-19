import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/report_sheet.dart';

/// Báo cáo toàn trường hoặc theo học kỳ, cùng một dạng bảng và file Excel.
class TuitionReportScreen extends StatefulWidget {
  const TuitionReportScreen({
    super.key,
    this.sessionsLoader,
    this.reportLoader,
    this.saveExcel,
  });

  final Future<List<SessionItem>> Function()? sessionsLoader;
  final Future<TuitionReport> Function(int? sessionId)? reportLoader;
  final ReportExcelSaver? saveExcel;

  @override
  State<TuitionReportScreen> createState() => _TuitionReportScreenState();
}

class _TuitionReportScreenState extends State<TuitionReportScreen> {
  late Future<List<SessionItem>> _sessions = _loadSessions();
  int? _sessionId;

  Future<List<SessionItem>> _loadSessions() =>
      (widget.sessionsLoader ?? SchoolApi.instance.sessions)();

  Future<TuitionReport> _loadReport() {
    final id = _sessionId;
    if (widget.reportLoader != null) return widget.reportLoader!(id);
    return id == null
        ? SchoolApi.instance.tuitionOverview()
        : SchoolApi.instance.tuitionBySession(id);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: FutureBuilder<List<SessionItem>>(
            future: _sessions,
            builder: (context, snap) {
              final sessions = snap.data ?? const <SessionItem>[];
              if (snap.hasError) {
                return Row(
                  children: [
                    const Expanded(
                      child: Text('Không tải được danh sách học kỳ.'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _sessions = _loadSessions();
                      }),
                      child: const Text('Thử lại'),
                    ),
                  ],
                );
              }
              return Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: DropdownButtonFormField<int>(
                    key: ValueKey(_sessionId),
                    value: _sessionId ?? -1,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Phạm vi báo cáo',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: -1,
                        child: Text('Tổng quan toàn trường'),
                      ),
                      for (final s in sessions)
                        DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            '${s.name} – ${s.academicYear}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: snap.connectionState != ConnectionState.done
                        ? null
                        : (v) => setState(() {
                            _sessionId = v == -1 ? null : v;
                          }),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: AsyncBody<TuitionReport>(
            key: ValueKey(_sessionId),
            load: _loadReport,
            builder: (context, r, reload) {
              final all = _sessionId == null;
              final scope = all
                  ? 'Toàn trường'
                  : '${r.sessionName ?? 'Học kỳ #$_sessionId'} ${r.academicYear ?? ''}'
                        .trim();
              return ReportSheet(
                title: 'Báo cáo học phí',
                scope: scope,
                filePrefix: all
                    ? 'BaoCaoHocPhi_ToanTruong'
                    : 'BaoCaoHocPhi_HK$_sessionId',
                reload: reload,
                generatedAt: r.generatedAt,
                saveExcel: widget.saveExcel,
                rows: [
                  ReportRow(
                    'Tổng hợp số tiền học phí',
                    'Học phí gốc',
                    r.totalAmount,
                    'VNĐ',
                  ),
                  if (all)
                    ReportRow(
                      'Tổng hợp số tiền học phí',
                      'Phí trễ hạn',
                      r.totalLateFee,
                      'VNĐ',
                    ),
                  ReportRow(
                    'Tổng hợp số tiền học phí',
                    'Tổng số tiền cần thu',
                    r.expectedAmount,
                    'VNĐ',
                  ),
                  ReportRow(
                    'Tổng hợp số tiền học phí',
                    'Đã thu',
                    r.paidAmount,
                    'VNĐ',
                  ),
                  ReportRow(
                    'Tổng hợp số tiền học phí',
                    'Còn phải thu',
                    r.unpaidAmount,
                    'VNĐ',
                  ),
                  if (all)
                    ReportRow(
                      'Tổng hợp số tiền học phí',
                      'Quá hạn',
                      r.overdueAmount,
                      'VNĐ',
                    ),
                  ReportRow(
                    'Tổng hợp số tiền học phí',
                    'Tỷ lệ thu học phí',
                    r.expectedAmount > 0
                        ? r.paidAmount / r.expectedAmount * 100
                        : null,
                    '%',
                  ),
                  ReportRow(
                    'Thống kê khoản phí',
                    'Tổng khoản phí',
                    r.totalFees,
                    'khoản',
                  ),
                  ReportRow(
                    'Thống kê khoản phí',
                    'Sinh viên có khoản phí',
                    r.totalStudents,
                    'người',
                  ),
                  ReportRow(
                    'Thống kê khoản phí',
                    'Đã thanh toán',
                    r.paidFees,
                    'khoản',
                  ),
                  ReportRow(
                    'Thống kê khoản phí',
                    all
                        ? 'Chưa thanh toán (Unpaid)'
                        : 'Chưa thanh toán (khác Paid)',
                    r.unpaidFees,
                    'khoản',
                  ),
                  if (all)
                    ReportRow(
                      'Thống kê khoản phí',
                      'Đang chờ thanh toán',
                      r.pendingFees,
                      'khoản',
                    ),
                  ReportRow(
                    'Thống kê khoản phí',
                    'Quá hạn',
                    r.overdueFees,
                    'khoản',
                  ),
                  ReportRow(
                    'Đối soát dòng tiền',
                    'Đang giữ',
                    r.heldAmount,
                    'VNĐ',
                  ),
                  ReportRow(
                    'Đối soát dòng tiền',
                    'Đã chuyển',
                    r.transferredAmount,
                    'VNĐ',
                  ),
                  if (all) ...[
                    ReportRow(
                      'Đối soát dòng tiền',
                      'Chờ chuyển',
                      r.transferPendingAmount,
                      'VNĐ',
                    ),
                    ReportRow(
                      'Đối soát dòng tiền',
                      'Chờ hoàn tiền',
                      r.refundPendingAmount,
                      'VNĐ',
                    ),
                    ReportRow(
                      'Đối soát dòng tiền',
                      'Đã hoàn tiền',
                      r.refundedAmount,
                      'VNĐ',
                    ),
                    ReportRow(
                      'Giao dịch SePay',
                      'Giao dịch đã thanh toán',
                      r.sePayCount,
                      'giao dịch',
                    ),
                    ReportRow(
                      'Giao dịch SePay',
                      'Số tiền đã thanh toán',
                      r.sePayAmount,
                      'VNĐ',
                    ),
                  ],
                ],
                note: all
                    ? 'Các khoản phí đã hủy, chờ hoàn hoặc đã hoàn không được tính vào tổng phải thu. Khoản quá hạn là một phần của khoản chưa thu; không cộng gộp hai chỉ tiêu. Tiền hoàn lại được báo cáo riêng.'
                    : 'Các khoản phí đã hủy, chờ hoàn hoặc đã hoàn không được tính vào tổng phải thu. Khoản quá hạn nằm trong khoản chưa thanh toán. Các chỉ tiêu không do API học kỳ cung cấp được ẩn.',
              );
            },
          ),
        ),
      ],
    );
  }
}
