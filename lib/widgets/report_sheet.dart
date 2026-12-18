import 'dart:typed_data';

import 'package:excel/excel.dart'
    show Excel, TextCellValue, IntCellValue, DoubleCellValue;
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'common.dart';

/// A single source of truth for both the on-screen grid and the Excel file.
class ReportRow {
  final String group;
  final String label;
  final num? value;
  final String unit;

  const ReportRow(this.group, this.label, this.value, this.unit);
}

typedef ReportExcelSaver = Future<void> Function(Uint8List bytes, String name);

class ReportSheet extends StatefulWidget {
  const ReportSheet({
    super.key,
    required this.title,
    required this.scope,
    required this.filePrefix,
    required this.rows,
    required this.reload,
    this.generatedAt,
    this.note,
    this.saveExcel,
  });

  final String title, scope, filePrefix;
  final List<ReportRow> rows;
  final Future<void> Function() reload;
  final DateTime? generatedAt;
  final String? note;
  final ReportExcelSaver? saveExcel;

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  static const _headers = ['STT', 'Nhóm', 'Chỉ tiêu', 'Giá trị', 'Đơn vị'];
  static final _number = NumberFormat.decimalPattern('vi_VN');
  static final _percent = NumberFormat('0.0', 'vi_VN');
  final _horizontal = ScrollController();
  bool _exporting = false;

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  String _format(ReportRow row) {
    final value = row.value;
    if (value == null) return '—';
    return row.unit == '%' ? _percent.format(value) : _number.format(value);
  }

  Future<void> _export() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final excel = Excel.createExcel();
      final sheet = excel['Sheet1'];
      sheet.appendRow([TextCellValue(widget.title)]);
      sheet.appendRow([TextCellValue('Phạm vi'), TextCellValue(widget.scope)]);
      if (widget.generatedAt != null) {
        sheet.appendRow([
          TextCellValue('Dữ liệu cập nhật lúc'),
          TextCellValue(fmtDateTime(widget.generatedAt!)),
        ]);
      }
      sheet.appendRow([
        TextCellValue('Thời điểm xuất'),
        TextCellValue(fmtDateTime(DateTime.now())),
      ]);
      sheet.appendRow([]);
      sheet.appendRow(_headers.map((s) => TextCellValue(s)).toList());
      for (var i = 0; i < widget.rows.length; i++) {
        final row = widget.rows[i];
        final value = row.value;
        sheet.appendRow([
          IntCellValue(i + 1),
          TextCellValue(row.group),
          TextCellValue(row.label),
          if (value == null)
            TextCellValue('—')
          else if (value is int)
            IntCellValue(value)
          else
            DoubleCellValue(value.toDouble()),
          TextCellValue(row.unit),
        ]);
      }
      if (widget.note != null) {
        sheet.appendRow([]);
        sheet.appendRow([TextCellValue('Ghi chú'), TextCellValue(widget.note!)]);
      }
      // Wide enough to read labels without manually resizing every column.
      sheet.setColumnWidth(0, 10);
      sheet.setColumnWidth(1, 32);
      sheet.setColumnWidth(2, 46);
      sheet.setColumnWidth(3, 23);
      sheet.setColumnWidth(4, 14);
      final encoded = excel.encode();
      if (encoded == null) throw StateError('Không thể tạo file Excel.');
      final bytes = Uint8List.fromList(encoded);
      final name = '${widget.filePrefix}_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}';
      if (widget.saveExcel != null) {
        await widget.saveExcel!(bytes, name);
      } else {
        await FileSaver.instance.saveFile(
          name: name,
          bytes: bytes,
          fileExtension: 'xlsx',
          mimeType: MimeType.microsoftExcel,
        );
      }
      if (mounted) showSnack(context, 'Đã tạo file Excel.');
    } catch (error) {
      if (mounted) showSnack(context, 'Xuất Excel thất bại: $error', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _cell(String text, {bool header = false, bool numeric = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      child: Text(
        text,
        textAlign: numeric ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          color: const Color(0xFF202124),
          fontSize: 13,
          fontWeight: header ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(widget.title,
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Text(widget.scope, style: const TextStyle(color: Color(0xFF616161))),
        if (widget.generatedAt != null)
          Text('Cập nhật: ${fmtDateTime(widget.generatedAt!)}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF616161))),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _exporting ? null : () async { await widget.reload(); },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Tải lại'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF303030),
                foregroundColor: Colors.white,
              ),
              onPressed: _exporting ? null : _export,
              icon: const Icon(Icons.download_outlined, size: 18),
              label: Text(_exporting ? 'Đang xuất…' : 'Xuất Excel'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, constraints) {
          final width = constraints.maxWidth < 700 ? 700.0 : constraints.maxWidth;
          return Scrollbar(
            controller: _horizontal,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _horizontal,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: width,
                child: Table(
                  border: TableBorder.all(color: const Color(0xFFD9D9D9)),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  columnWidths: const {
                    0: FixedColumnWidth(54),
                    1: FlexColumnWidth(1.1),
                    2: FlexColumnWidth(1.9),
                    3: FlexColumnWidth(1),
                    4: FixedColumnWidth(88),
                  },
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(color: Color(0xFFE8E8E8)),
                      children: [
                        for (final header in _headers)
                          _cell(header, header: true, numeric: header == 'Giá trị'),
                      ],
                    ),
                    for (var i = 0; i < widget.rows.length; i++)
                      TableRow(
                        decoration: BoxDecoration(
                          color: i.isEven ? Colors.white : const Color(0xFFF8F8F8)),
                        children: [
                          _cell('${i + 1}'),
                          _cell(widget.rows[i].group),
                          _cell(widget.rows[i].label),
                          _cell(_format(widget.rows[i]), numeric: true),
                          _cell(widget.rows[i].unit),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
        if (widget.note != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(widget.note!, style: const TextStyle(
              color: Color(0xFF616161), fontSize: 12)),
          ),
      ],
    );
  }
}
