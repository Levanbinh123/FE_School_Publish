import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'common.dart';
import 'report_document.dart';
import 'report_print_stub.dart' if (dart.library.html) 'report_print_web.dart';

export 'report_document.dart' show ReportRow, ReportSection, reportSections;

typedef ReportExcelSaver = Future<void> Function(Uint8List bytes, String name);

/// A conventional report sheet: metadata, independent numbered sections,
/// column headings, units and editable Excel export. Printing uses the same
/// document and never captures the management portal's navigation.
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
  static const _all = '';
  String _selected = _all;
  bool _exporting = false;

  List<ReportSection> get _sections => reportSections(widget.rows);

  String get _active =>
      _sections.any((s) => s.title == _selected) ? _selected : _all;

  ReportDocument _document() {
    final active = _active;
    return ReportDocument(
      title: widget.title,
      scope: active == _all ? widget.scope : '${widget.scope} · Mục: $active',
      sections: _sections
          .where((s) => active == _all || s.title == active)
          .toList(),
      generatedAt: widget.generatedAt,
      note: widget.note,
    );
  }

  Future<void> _export() async {
    if (_exporting) return;
    final report = _document();
    setState(() => _exporting = true);
    try {
      final bytes = buildReportExcel(report);
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(report.exportedAt);
      final name =
          '${widget.filePrefix}${_active == _all ? '' : '_TheoMuc'}_$stamp';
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
      if (mounted) {
        showSnack(context, 'Xuất Excel thất bại: $error', error: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _print() {
    try {
      openReportPrint(buildReportPrintHtml(_document()));
    } catch (error) {
      showSnack(context, 'Không thể mở trang in: $error', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sections;
    final active = _active;
    final visible = sections
        .where((s) => active == _all || s.title == active)
        .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _exporting
                          ? null
                          : () async {
                              await widget.reload();
                            },
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Tải lại'),
                    ),
                    FilledButton.icon(
                      onPressed: _exporting ? null : _export,
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: Text(_exporting ? 'Đang xuất…' : 'Xuất Excel'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _exporting ? null : _print,
                      icon: const Icon(Icons.print_outlined, size: 18),
                      label: const Text('In / Lưu PDF'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (sections.length > 1)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Nội dung hiển thị / xuất / in',
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: active,
                            isExpanded: true,
                            isDense: true,
                            items: [
                              const DropdownMenuItem(
                                value: _all,
                                child: Text('Tất cả các mục'),
                              ),
                              for (final section in sections)
                                DropdownMenuItem(
                                  value: section.title,
                                  child: Text(
                                    section.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _exporting
                                ? null
                                : (value) {
                                    if (value != null)
                                      setState(() => _selected = value);
                                  },
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFD6D6D6)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.title.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF202020),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _metadata('Phạm vi', widget.scope),
                      if (active != _all) _metadata('Nội dung', active),
                      if (widget.generatedAt != null)
                        _metadata(
                          'Cập nhật dữ liệu',
                          reportDate(widget.generatedAt!),
                        ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 2,
                        color: Color(0xFF444444),
                      ),
                      const SizedBox(height: 16),
                      if (visible.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(
                            child: Text('Không có chỉ tiêu báo cáo.'),
                          ),
                        ),
                      for (var i = 0; i < visible.length; i++) ...[
                        _SectionTable(section: visible[i], number: i + 1),
                        const SizedBox(height: 18),
                      ],
                      if (widget.note != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            'Ghi chú: ${widget.note!}',
                            style: const TextStyle(
                              color: Color(0xFF555555),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      const Text(
                        'Dấu —: chưa có dữ liệu hoặc không áp dụng.',
                        style: TextStyle(
                          color: Color(0xFF555555),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _metadata(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 13, color: Color(0xFF333333)),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: value),
        ],
      ),
    ),
  );
}

class _SectionTable extends StatelessWidget {
  const _SectionTable({required this.section, required this.number});
  final ReportSection section;
  final int number;

  Widget _cell(
    String text, {
    TextAlign align = TextAlign.left,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 13,
          color: const Color(0xFF202020),
          fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const center = TextAlign.center;
    const right = TextAlign.right;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFDCDCDC),
            border: Border.all(color: const Color(0xFFAAAAAA)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            '$number. ${section.title}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF202020),
            ),
          ),
        ),
        Table(
          border: const TableBorder(
            left: BorderSide(color: Color(0xFFB9B9B9)),
            right: BorderSide(color: Color(0xFFB9B9B9)),
            bottom: BorderSide(color: Color(0xFFB9B9B9)),
            horizontalInside: BorderSide(color: Color(0xFFCCCCCC)),
            verticalInside: BorderSide(color: Color(0xFFCCCCCC)),
          ),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          columnWidths: const {
            0: FlexColumnWidth(.8),
            1: FlexColumnWidth(4.9),
            2: FlexColumnWidth(2.5),
            3: FlexColumnWidth(1.4),
          },
          children: [
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFF1F1F1)),
              children: [
                _cell('STT', align: center, bold: true),
                _cell('Chỉ tiêu', bold: true),
                _cell('Giá trị', align: right, bold: true),
                _cell('ĐVT', align: center, bold: true),
              ],
            ),
            for (var i = 0; i < section.rows.length; i++)
              TableRow(
                decoration: BoxDecoration(
                  color: i.isEven ? Colors.white : const Color(0xFFFAFAFA),
                ),
                children: [
                  _cell('${i + 1}', align: center),
                  _cell(section.rows[i].label),
                  _cell(
                    formatReportValue(section.rows[i]),
                    align: right,
                    bold: true,
                  ),
                  _cell(section.rows[i].unit, align: center),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
