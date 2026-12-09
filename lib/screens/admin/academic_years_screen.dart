import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/crud.dart';
import '../../widgets/form_sheet.dart';
import 'academic_report_screen.dart';

class AcademicYearsScreen extends StatelessWidget {
  final bool embedded;
  const AcademicYearsScreen({super.key, this.embedded = false});

  static const Color _primary = Color(0xFF343434);
  static const Color _background = Color(0xFFF6F6F6);
  static const Color _text = Color(0xFF1D1D1D);
  static const Color _subText = Color(0xFF696969);

  String? _validate(Map<String, dynamic> v) {
    final s = v['start'] as DateTime;
    final e = v['end'] as DateTime;

    if (!e.isAfter(s)) {
      return 'Ngày kết thúc phải sau ngày bắt đầu.';
    }

    return null;
  }

  Future<bool?> _form(BuildContext context, {AcademicYearItem? y}) async {
    final v = await showFormSheet(
      context,
      title: y == null ? 'Thêm năm học' : 'Sửa năm học ${y.displayName}',
      fields: [
        FieldSpec(
          'start',
          'Ngày bắt đầu',
          kind: FieldKind.date,
          initial: y?.startDate,
        ),
        FieldSpec(
          'end',
          'Ngày kết thúc',
          kind: FieldKind.date,
          initial: y?.endDate,
          endOfDay: true,
        ),
      ],
      validate: _validate,
    );

    if (v == null || !context.mounted) return false;

    return runAction(
      context,
      () => y == null
          ? SchoolApi.instance.createAcademicYear(v['start'], v['end'])
          : SchoolApi.instance.updateAcademicYear(y.id, v['start'], v['end']),
      success: y == null ? 'Đã thêm năm học.' : 'Đã cập nhật năm học.',
    );
  }

  Future<bool?> _setState(
    BuildContext context,
    AcademicYearItem y, {
    required bool activate,
  }) async {
    final confirmed = await confirmDialog(
      context,
      activate ? 'Kích hoạt năm học' : 'Kết thúc năm học',
      '${activate ? 'Kích hoạt' : 'Kết thúc'} năm học ${y.displayName}?',
    );

    if (!confirmed || !context.mounted) return false;

    return runAction(
      context,
      () => SchoolApi.instance.setAcademicYearState(y.id, activate: activate),
    );
  }

  Future<bool?> _close(BuildContext context, AcademicYearItem y) async {
    final v = await showFormSheet(
      context,
      title: 'Đóng năm học ${y.displayName}',
      note:
          'Đóng năm học là thao tác KHÔNG thể hoàn tác: điểm và dữ liệu '
          'của năm học sẽ bị khoá. Hãy chắc chắn đã rà soát đầy đủ.',
      submitText: 'Đóng năm học',
      fields: const [
        FieldSpec(
          'reviewed',
          'Tôi xác nhận đã rà soát toàn bộ dữ liệu',
          kind: FieldKind.switchBox,
          initial: false,
          required: false,
        ),
        FieldSpec(
          'confirmation',
          'Lời xác nhận (tối thiểu 20 ký tự)',
          minLength: 20,
          maxLines: 3,
        ),
        FieldSpec('signature', 'Chữ ký (nhập họ tên người đóng sổ)'),
      ],
      validate: (v) => v['reviewed'] == true
          ? null
          : 'Bạn phải xác nhận đã rà soát dữ liệu.',
    );

    if (v == null || !context.mounted) return false;

    return runAction(
      context,
      () => SchoolApi.instance.closeAcademicYear(
        y.id,
        confirmation: v['confirmation'],
        signature: v['signature'],
      ),
    );
  }

  Color _statusColor(int status) {
    switch (status) {
      case 1:
        return const Color(0xFF39805A);
      case 2:
        return const Color(0xFF3B3B3B);
      case 3:
        return const Color(0xFF474747);
      default:
        return const Color(0xFFAE7833);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: _background,
        colorScheme: Theme.of(context).colorScheme.copyWith(primary: _primary),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: _text,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFEAEAEA)),
          ),
        ),
      ),
      child: CrudListScreen<AcademicYearItem>(
        embedded: embedded,
        title: 'Năm học',
        load: () async {
          final list = await SchoolApi.instance.academicYears();
          list.sort((a, b) => b.startDate.compareTo(a.startDate));
          return list;
        },
        emptyText: 'Chưa có năm học nào',
        rowOf: (y) {
          final color = _statusColor(y.status);

          return RowView(
            'Năm học ${y.displayName}',
            subtitle:
                '${fmtDate(y.startDate)} → ${fmtDate(y.endDate)}'
                ' • ${y.totalSessions} học kỳ',
            icon: Icons.calendar_month_outlined,
            badge: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatusChip(y.statusName, color),
                if (y.isCurrent) ...[
                  const SizedBox(width: 6),
                  const StatusChip('Hiện tại', _primary),
                ],
              ],
            ),
          );
        },
        onAdd: (context) => _form(context),
        actions: [
          RowAction<AcademicYearItem>(
            'Báo cáo học tập',
            Icons.analytics_outlined,
            (context, y) async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AcademicYearReportScreen(year: y),
                ),
              );
              return false;
            },
          ),
          RowAction<AcademicYearItem>(
            'Sửa',
            Icons.edit_outlined,
            (context, y) => _form(context, y: y),
            visible: (y) => y.status < 2,
          ),
          RowAction<AcademicYearItem>(
            'Kích hoạt',
            Icons.play_arrow,
            (context, y) => _setState(context, y, activate: true),
            visible: (y) => y.status == 0,
          ),
          RowAction<AcademicYearItem>(
            'Kết thúc',
            Icons.stop,
            (context, y) => _setState(context, y, activate: false),
            visible: (y) => y.status == 1,
          ),
          RowAction<AcademicYearItem>(
            'Đóng năm học',
            Icons.lock_outline,
            _close,
            danger: true,
            visible: (y) => y.status == 2,
          ),
        ],
      ),
    );
  }
}
