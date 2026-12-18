import 'dart:typed_data';

import 'package:excel/excel.dart'
    show Excel, TextCellValue, IntCellValue, DoubleCellValue;
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.loader, this.saveExcel});

  // Optional dependencies for testing; the production screen uses real services.
  final Future<DashboardData> Function()? loader;
  final Future<void> Function(Uint8List bytes, String name)? saveExcel;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _background = Color(0xFFF6F7F8);
  static const _ink = Color(0xFF202124);
  static const _muted = Color(0xFF686B70);
  static const _line = Color(0xFFE4E5E7);
  static const _dark = Color(0xFF323438);
  static const _green = Color(0xFF416653);
  static final _number = NumberFormat.decimalPattern('vi_VN');
  static final _percent = NumberFormat('0.0', 'vi_VN');

  bool _exporting = false;

  String _value(_Metric m) => m.unit == 'đ'
      ? fmtMoney(m.value.toDouble())
      : _number.format(m.value);

  String _share(num value, num? total) {
    if (total == null || total <= 0) return '—';
    return '${_percent.format(value / total * 100)}%';
  }

  List<_Group> _groups(DashboardData d) => [
    _Group(
      'Học phí',
      Icons.receipt_long_outlined,
      [
        _Metric('Tổng số khoản phí', d.totalFees, 'khoản'),
        _Metric('Đã thanh toán', d.paidFees, 'khoản', d.totalFees),
        _Metric('Chưa có trạng thái Paid', d.unpaidFees, 'khoản', d.totalFees),
        _Metric('Tổng số tiền theo hệ thống', d.expectedAmount, 'đ'),
        _Metric('Số tiền đã thanh toán', d.paidAmount, 'đ', d.expectedAmount),
        _Metric('Tiền đang giữ (Held)', d.heldAmount, 'đ', d.paidAmount),
        _Metric('Tiền đã chuyển (Transferred)', d.transferredAmount, 'đ', d.paidAmount),
      ],
      note: 'Tổng khoản phí và khoản chưa Paid theo số liệu API có thể bao gồm khoản đã hủy; không phải toàn bộ là công nợ phải thu.',
    ),
    _Group(
      'Sinh viên và giảng viên',
      Icons.groups_outlined,
      [
        _Metric('Tổng sinh viên', d.totalStudents, 'người'),
        _Metric('Đang học', d.studyingStudents, 'người', d.totalStudents),
        _Metric('Bảo lưu', d.onLeaveStudents, 'người', d.totalStudents),
        _Metric('Đình chỉ', d.suspendedStudents, 'người', d.totalStudents),
        _Metric('Thôi học', d.droppedOutStudents, 'người', d.totalStudents),
        _Metric('Đã tốt nghiệp', d.graduatedStudents, 'người', d.totalStudents),
        _Metric('Tổng giảng viên', d.totalTeachers, 'người'),
      ],
    ),
    _Group(
      'Lớp học phần',
      Icons.class_outlined,
      [
        _Metric('Tổng lớp học phần', d.totalClasses, 'lớp'),
        _Metric('Dự kiến', d.plannedClasses, 'lớp', d.totalClasses),
        _Metric('Giai đoạn đăng ký / thanh toán', d.registrationClasses, 'lớp', d.totalClasses),
        _Metric('Đã xác nhận', d.confirmedClasses, 'lớp', d.totalClasses),
        _Metric('Đang học', d.inProgressClasses, 'lớp', d.totalClasses),
        _Metric('Đã hoàn thành', d.completedClasses, 'lớp', d.totalClasses),
        _Metric('Đã hủy', d.cancelledClasses, 'lớp', d.totalClasses),
      ],
    ),
    _Group(
      'Học kỳ',
      Icons.calendar_month_outlined,
      [
        _Metric('Tổng học kỳ', d.totalSessions, 'học kỳ'),
        _Metric('Đang hoạt động', d.activeSessions, 'học kỳ', d.totalSessions),
        _Metric('Đã hoàn thành', d.completedSessions, 'học kỳ', d.totalSessions),
      ],
    ),
  ];

  // Export the very same metrics used by the dashboard; preserve numeric types.
  Future<void> _exportExcel(DashboardData data, List<_Group> groups) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final excel = Excel.createExcel();
      final sheet = excel['Sheet1'];
      sheet.appendRow([TextCellValue('TỔNG QUAN HỆ THỐNG ĐÀO TẠO')]);
      sheet.appendRow([
        TextCellValue('Thời điểm cập nhật dữ liệu'),
        TextCellValue(fmtDateTime(data.generatedAt)),
      ]);
      sheet.appendRow([
        TextCellValue('Phạm vi'),
        TextCellValue('Toàn hệ thống (theo API dashboard)'),
      ]);
      sheet.appendRow([]);
      sheet.appendRow([
        TextCellValue('Nhóm'),
        TextCellValue('Chỉ tiêu'),
        TextCellValue('Giá trị'),
        TextCellValue('Đơn vị'),
        TextCellValue('Tỷ lệ (%)'),
      ]);

      for (final group in groups) {
        for (final metric in group.metrics) {
          final base = metric.total;
          final num value = metric.value;
          sheet.appendRow([
            TextCellValue(group.title),
            TextCellValue(metric.label),
            value is int ? IntCellValue(value) : DoubleCellValue(value.toDouble()),
            TextCellValue(metric.unit),
            base != null && base > 0
                ? DoubleCellValue(value / base * 100)
                : TextCellValue('—'),
          ]);
        }
      }
      sheet.appendRow([]);
      for (final group in groups) {
        if (group.note != null) {
          sheet.appendRow([
            TextCellValue('Lưu ý: ${group.title}'),
            TextCellValue(group.note!),
          ]);
        }
      }

      final bytes = excel.encode();
      if (bytes == null) throw StateError('Không thể tạo nội dung Excel.');
      final name = 'TongQuan_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}';
      final content = Uint8List.fromList(bytes);
      final save = widget.saveExcel;
      if (save != null) {
        await save(content, name);
      } else {
        await FileSaver.instance.saveFile(
          name: name,
          bytes: content,
          fileExtension: 'xlsx',
          mimeType: MimeType.microsoftExcel,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xuất báo cáo tổng quan Excel.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xuất Excel: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody<DashboardData>(
      load: widget.loader ?? SchoolApi.instance.dashboard,
      builder: (context, data, reload) {
        final groups = _groups(data);
        return Container(
          color: _background,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1050;
              final half = constraints.maxWidth >= 650;
              final padding = wide ? 24.0 : 14.0;
              final contentWidth = constraints.maxWidth - padding * 2;
              final columns = wide ? 4 : (half ? 2 : 1);
              final cardWidth = (contentWidth - (columns - 1) * 12) / columns;
              final panelWidth = wide ? (contentWidth - 16) / 2 : contentWidth;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(padding),
                children: [
                  _header(data, groups, reload),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(width: cardWidth, child: _kpi(
                        'Sinh viên', _number.format(data.totalStudents),
                        Icons.groups_outlined,
                        '${_number.format(data.studyingStudents)} đang học',
                      )),
                      SizedBox(width: cardWidth, child: _kpi(
                        'Giảng viên', _number.format(data.totalTeachers),
                        Icons.person_outline,
                        'Tổng số giảng viên',
                      )),
                      SizedBox(width: cardWidth, child: _kpi(
                        'Lớp học phần', _number.format(data.totalClasses),
                        Icons.class_outlined,
                        '${_number.format(data.inProgressClasses)} đang học',
                      )),
                      SizedBox(width: cardWidth, child: _kpi(
                        'Học phí đã thanh toán', fmtMoney(data.paidAmount),
                        Icons.account_balance_wallet_outlined,
                        '${_share(data.paidAmount, data.expectedAmount)} so với tổng số tiền',
                        highlighted: true,
                      )),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _tuitionProgress(data),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final group in groups)
                        SizedBox(width: panelWidth, child: _table(group)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('Cập nhật lúc ${fmtDateTime(data.generatedAt)}',
                    style: const TextStyle(fontSize: 12, color: _muted)),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _header(DashboardData data, List<_Group> groups, Future<void> Function() reload) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tổng quan hệ thống',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: _ink)),
            SizedBox(height: 5),
            Text('Thống kê toàn hệ thống đào tạo',
              style: TextStyle(fontSize: 13, color: _muted)),
          ],
        ),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _exporting ? null : () async { await reload(); },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Tải lại'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _dark, foregroundColor: Colors.white),
              onPressed: _exporting ? null : () => _exportExcel(data, groups),
              icon: _exporting
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.download_outlined, size: 18),
              label: Text(_exporting ? 'Đang xuất…' : 'Xuất Excel'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _kpi(String label, String value, IconData icon, String detail, {bool highlighted = false}) {
    final fg = highlighted ? Colors.white : _ink;
    final muted = highlighted ? const Color(0xFFD5D7D9) : _muted;
    return Container(
      constraints: const BoxConstraints(minHeight: 124),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlighted ? _dark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: highlighted ? _dark : _line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: TextStyle(color: muted, fontSize: 13))),
          Icon(icon, color: muted, size: 20),
        ]),
        const SizedBox(height: 12),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: fg))),
        const SizedBox(height: 8),
        Text(detail, style: TextStyle(color: muted, fontSize: 12)),
      ]),
    );
  }

  Widget _tuitionProgress(DashboardData d) {
    final progress = d.expectedAmount <= 0
        ? 0.0
        : (d.paidAmount / d.expectedAmount).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _panelDecoration(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Tỷ lệ thanh toán học phí',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink))),
          Text(_share(d.paidAmount, d.expectedAmount),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _green)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: progress, minHeight: 9,
            color: _green, backgroundColor: const Color(0xFFE7EBE8))),
        const SizedBox(height: 12),
        Wrap(spacing: 18, runSpacing: 6, children: [
          Text('Đã thanh toán: ${fmtMoney(d.paidAmount)}',
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w600)),
          Text('Tổng số tiền: ${fmtMoney(d.expectedAmount)}',
            style: const TextStyle(color: _muted)),
        ]),
      ]),
    );
  }

  BoxDecoration _panelDecoration() => BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _line),
    borderRadius: BorderRadius.circular(12),
  );

  Widget _table(_Group group) {
    return Container(
      decoration: _panelDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(children: [
            Icon(group.icon, size: 20, color: _dark),
            const SizedBox(width: 9),
            Expanded(child: Text(group.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink))),
          ]),
        ),
        Table(
          columnWidths: const {
            0: FlexColumnWidth(2.4),
            1: FlexColumnWidth(1.65),
            2: FlexColumnWidth(1),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: const TableBorder(horizontalInside: BorderSide(color: _line)),
          children: [
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFF0F1F2)),
              children: [
                _cell('Chỉ tiêu', header: true),
                _cell('Giá trị', numeric: true, header: true),
                _cell('Tỷ lệ', numeric: true, header: true),
              ],
            ),
            for (var i = 0; i < group.metrics.length; i++)
              TableRow(
                decoration: BoxDecoration(color: i.isEven ? Colors.white : const Color(0xFFFAFAFA)),
                children: [
                  _cell(group.metrics[i].label),
                  _cell(_value(group.metrics[i]), numeric: true, emphasized: true),
                  _cell(_share(group.metrics[i].value, group.metrics[i].total), numeric: true),
                ],
              ),
          ],
        ),
        if (group.note != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(group.note!, style: const TextStyle(color: _muted, fontSize: 11, height: 1.4)),
          ),
      ]),
    );
  }

  Widget _cell(String value, {bool numeric = false, bool header = false, bool emphasized = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(value,
        textAlign: numeric ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          fontSize: header ? 12 : 13,
          color: header ? _muted : _ink,
          fontWeight: header || emphasized ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

class _Metric {
  final String label;
  final num value;
  final String unit;
  final num? total;
  const _Metric(this.label, this.value, this.unit, [this.total]);
}

class _Group {
  final String title;
  final IconData icon;
  final List<_Metric> metrics;
  final String? note;
  const _Group(this.title, this.icon, this.metrics, {this.note});
}
