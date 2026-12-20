import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:intl/intl.dart';

/// The same data and section ordering are used for the screen, XLSX and print.
class ReportRow {
  final String group;
  final String label;
  final num? value;
  final String unit;

  const ReportRow(this.group, this.label, this.value, this.unit);
}

class ReportSection {
  final String title;
  final List<ReportRow> rows;
  const ReportSection(this.title, this.rows);
}

List<ReportSection> reportSections(List<ReportRow> rows) {
  final grouped = <String, List<ReportRow>>{};
  for (final row in rows) {
    grouped.putIfAbsent(row.group, () => []).add(row);
  }
  return [
    for (final entry in grouped.entries) ReportSection(entry.key, entry.value),
  ];
}

String formatReportValue(ReportRow row) {
  final value = row.value;
  if (value == null || !value.isFinite) return '—';
  final pattern = row.unit == '%'
      ? '#,##0.00'
      : row.unit == 'điểm'
      ? '#,##0.00'
      : '#,##0.##';
  return NumberFormat(pattern, 'vi_VN').format(value);
}

String reportDate(DateTime date) => DateFormat('dd/MM/yyyy HH:mm').format(date);

class ReportDocument {
  final String title;
  final String scope;
  final DateTime? generatedAt;
  final DateTime exportedAt;
  final String? note;
  final List<ReportSection> sections;

  ReportDocument({
    required this.title,
    required this.scope,
    required this.sections,
    this.generatedAt,
    this.note,
    DateTime? exportedAt,
  }) : exportedAt = exportedAt ?? DateTime.now();

  List<String> get metadata => [
    'Phạm vi: $scope',
    if (generatedAt != null) 'Cập nhật dữ liệu: ${reportDate(generatedAt!)}',
    'Lập báo cáo: ${reportDate(exportedAt)}',
  ];
}

String _escape(String value) =>
    const HtmlEscape(HtmlEscapeMode.element)
        .convert(value)
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

/// Print view is plain HTML (not a screenshot of Flutter). Each section stays
/// together on A4 where possible, and table heads repeat on longer tables.
String buildReportPrintHtml(ReportDocument report) {
  final out = StringBuffer('''<!doctype html><html lang="vi"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${_escape(report.title)}</title>
<style>
@page { size: A4 portrait; margin: 13mm 13mm 15mm;
  @bottom-center { content: "Trang " counter(page) " / " counter(pages); font: 10px Arial, sans-serif; } }
* { box-sizing: border-box; }
body { color: #111; background: #eee; font: 14px Arial, sans-serif; margin: 0; }
.toolbar { max-width: 210mm; margin: 14px auto; display: flex; flex-wrap: wrap;
  align-items: center; justify-content: space-between; gap: 10px; padding: 0 10px; }
button { border: 1px solid #222; background: #222; color: white; padding: 10px 18px;
  border-radius: 5px; font: inherit; cursor: pointer; }
main { background: white; max-width: 210mm; margin: 12px auto; padding: 13mm; }
header { border-bottom: 2px solid #222; padding-bottom: 8px; margin-bottom: 15px; }
h1 { margin: 0 0 10px; font-size: 21px; text-transform: uppercase; text-align: center; }
.meta { font-size: 12px; line-height: 1.55; overflow-wrap: anywhere; }
section { margin: 0 0 15px; break-inside: avoid; page-break-inside: avoid; }
h2 { font-size: 14px; margin: 0; padding: 8px 9px; border: 1px solid #777;
  background: #dedede; break-after: avoid; page-break-after: avoid; }
table { width: 100%; border-collapse: collapse; table-layout: fixed; font-size: 12px; }
thead { display: table-header-group; }
th,td { padding: 6px 8px; border: 1px solid #999; vertical-align: middle; overflow-wrap: anywhere; }
th { background: #f1f1f1; text-align: left; font-weight: bold; }
tr { break-inside: avoid; page-break-inside: avoid; }
th:first-child, td:first-child { text-align: center; }
th:nth-child(3), td:nth-child(3) { text-align: right; font-variant-numeric: tabular-nums; }
td:nth-child(3) { font-weight: bold; }
th:last-child,td:last-child { text-align:center; }
.note { font-size: 11px; line-height: 1.5; border-top: 1px solid #999; padding-top: 9px; }
@media print {
  body { background: white; }
  .toolbar { display: none; }
  main { max-width: none; margin: 0; padding: 0; }
  h2,th { print-color-adjust: exact; -webkit-print-color-adjust: exact; }
}
</style></head><body><div class="toolbar"><span>Khổ giấy A4 · Có thể chọn Lưu dưới dạng PDF</span>
<button type="button" onclick="window.print()">In / Lưu PDF</button></div>
<main><header><h1>${_escape(report.title)}</h1>''');
  for (final item in report.metadata) {
    out.write('<div class="meta">${_escape(item)}</div>');
  }
  out.write('</header>');
  for (var i = 0; i < report.sections.length; i++) {
    final section = report.sections[i];
    out.write(
      '<section><h2>${i + 1}. ${_escape(section.title)}</h2>'
      '<table><colgroup><col style="width:9%"><col style="width:53%">'
      '<col style="width:25%"><col style="width:13%"></colgroup>'
      '<thead><tr><th>STT</th><th>Chỉ tiêu</th><th>Giá trị</th><th>ĐVT</th></tr></thead><tbody>',
    );
    for (var j = 0; j < section.rows.length; j++) {
      final row = section.rows[j];
      out.write(
        '<tr><td>${j + 1}</td><td>${_escape(row.label)}</td>'
        '<td>${_escape(formatReportValue(row))}</td><td>${_escape(row.unit)}</td></tr>',
      );
    }
    out.write('</tbody></table></section>');
  }
  if (report.sections.isEmpty) out.write('<p>Không có chỉ tiêu báo cáo.</p>');
  out.write(
    '<p class="note">${report.note == null ? '' : 'Ghi chú: ${_escape(report.note!)}<br>'}'
    'Dấu —: chưa có dữ liệu hoặc không áp dụng.</p></main></body></html>',
  );
  return out.toString();
}

// A standard Open XML workbook with editable numeric cells, grouped tables,
// named print area and print titles. No macros, formulas or external links.
Uint8List buildReportExcel(ReportDocument report) {
  const ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const rel =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const prefix = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  final archive = Archive();
  void add(String name, String xml) {
    final bytes = utf8.encode('$prefix$xml');
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }

  final rows = StringBuffer();
  final merges = <String>[];
  var index = 0;
  String cell(String col, Object? value, int style) {
    final ref = '$col$index';
    if (value is num && value.isFinite) {
      return '<c r="$ref" s="$style"><v>$value</v></c>';
    }
    return '<c r="$ref" s="$style" t="inlineStr"><is><t xml:space="preserve">'
        '${_escape(value?.toString() ?? '—')}</t></is></c>';
  }

  void line(double height, List<Object?> values, List<int> styles) {
    index++;
    rows.write('<row r="$index" ht="$height" customHeight="1">');
    for (var c = 0; c < values.length; c++) {
      rows.write(cell('ABCD'[c], values[c], styles[c]));
    }
    rows.write('</row>');
  }

  void mergedLine(String value, int style, double height) {
    line(height, [value, '', '', ''], [style, style, style, style]);
    merges.add('A$index:D$index');
  }

  mergedLine(report.title.toUpperCase(), 1, 32);
  for (final meta in report.metadata) {
    mergedLine(meta, 2, meta.length > 85 ? 32 : 21);
  }
  final titleRows = index;
  for (var i = 0; i < report.sections.length; i++) {
    final section = report.sections[i];
    line(9, [], []);
    mergedLine(
      '${i + 1}. ${section.title}',
      3,
      section.title.length > 72 ? 34 : 25,
    );
    line(23, ['STT', 'Chỉ tiêu', 'Giá trị', 'ĐVT'], [4, 5, 6, 4]);
    for (var j = 0; j < section.rows.length; j++) {
      final row = section.rows[j];
      // Store percentages as true Excel ratios, not text or 100x values.
      final number = row.value;
      final valid = number != null && number.isFinite;
      final value = valid ? (row.unit == '%' ? number / 100 : number) : null;
      final style = !valid
          ? 13
          : row.unit == '%'
          ? 10
          : row.unit == 'điểm'
          ? 11
          : number % 1 == 0
          ? 14
          : 9;
      line(
        row.label.length > 42 ? 33 : 21,
        [j + 1, row.label, value, row.unit],
        [7, 8, style, 7],
      );
    }
  }
  if (report.sections.isEmpty) mergedLine('Không có chỉ tiêu báo cáo.', 2, 24);
  line(9, [], []);
  if (report.note != null) {
    final note = 'Ghi chú: ${report.note!}';
    mergedLine(note, 12, 19.0 * ((note.length + 79) ~/ 80));
  }
  mergedLine('Dấu —: chưa có dữ liệu hoặc không áp dụng.', 12, 21);

  add('[Content_Types].xml', '''
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>''');
  add('_rels/.rels', '''
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="$rel/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''');
  add('xl/_rels/workbook.xml.rels', '''
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="$rel/worksheet" Target="worksheets/sheet1.xml"/>
<Relationship Id="rId2" Type="$rel/styles" Target="styles.xml"/>
</Relationships>''');
  add('xl/workbook.xml', '''
<workbook xmlns="$ns" xmlns:r="$rel">
<bookViews><workbookView activeTab="0"/></bookViews>
<sheets><sheet name="Báo cáo" sheetId="1" r:id="rId1"/></sheets>
<definedNames>
<definedName name="_xlnm.Print_Area" localSheetId="0">'Báo cáo'!\$A\$1:\$D\$$index</definedName>
<definedName name="_xlnm.Print_Titles" localSheetId="0">'Báo cáo'!\$1:\$$titleRows</definedName>
</definedNames></workbook>''');
  add('xl/worksheets/sheet1.xml', '''
<worksheet xmlns="$ns">
<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>
<dimension ref="A1:D$index"/>
<sheetViews><sheetView showGridLines="0" workbookViewId="0">
<pane ySplit="$titleRows" topLeftCell="A${titleRows + 1}" activePane="bottomLeft" state="frozen"/>
<selection pane="bottomLeft" activeCell="A${titleRows + 1}" sqref="A${titleRows + 1}"/>
</sheetView></sheetViews>
<sheetFormatPr defaultRowHeight="21"/>
<cols><col min="1" max="1" width="8" customWidth="1"/>
<col min="2" max="2" width="54" customWidth="1"/>
<col min="3" max="3" width="24" customWidth="1"/>
<col min="4" max="4" width="15" customWidth="1"/></cols>
<sheetData>$rows</sheetData>
<mergeCells count="${merges.length}">${merges.map((ref) => '<mergeCell ref="$ref"/>').join()}</mergeCells>
<printOptions horizontalCentered="1"/>
<pageMargins left="0.39" right="0.39" top="0.5" bottom="0.5" header="0.2" footer="0.2"/>
<pageSetup paperSize="9" orientation="portrait" fitToWidth="1" fitToHeight="0"/>
<headerFooter><oddFooter>&amp;CTrang &amp;P / &amp;N</oddFooter></headerFooter>
</worksheet>''');
  add('xl/styles.xml', '''
<styleSheet xmlns="$ns">
<numFmts count="1"><numFmt numFmtId="164" formatCode="#,##0.##"/></numFmts>
<fonts count="4">
<font><sz val="11"/><name val="Arial"/><color rgb="FF202020"/></font>
<font><b/><sz val="17"/><name val="Arial"/><color rgb="FF202020"/></font>
<font><b/><sz val="11"/><name val="Arial"/><color rgb="FF202020"/></font>
<font><i/><sz val="10"/><name val="Arial"/><color rgb="FF444444"/></font>
</fonts>
<fills count="4"><fill><patternFill patternType="none"/></fill>
<fill><patternFill patternType="gray125"/></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFD9D9D9"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFF0F0F0"/><bgColor indexed="64"/></patternFill></fill></fills>
<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>
<border>${['left', 'right', 'top', 'bottom'].map((s) => '<$s style="thin"><color rgb="FFAAAAAA"/></$s>').join()}<diagonal/></border></borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="15">
${_style(0, 0, 0, 0, 'left')}
${_style(0, 1, 0, 0, 'center')}
${_style(0, 0, 0, 0, 'left')}
${_style(0, 2, 2, 1, 'left')}
${_style(0, 2, 3, 1, 'center')}
${_style(0, 2, 3, 1, 'left')}
${_style(0, 2, 3, 1, 'right')}
${_style(0, 0, 0, 1, 'center')}
${_style(0, 0, 0, 1, 'left')}
${_style(164, 2, 0, 1, 'right')}
${_style(10, 2, 0, 1, 'right')}
${_style(4, 2, 0, 1, 'right')}
${_style(0, 3, 0, 0, 'left')}
${_style(0, 0, 0, 1, 'right')}
${_style(3, 2, 0, 1, 'right')}
</cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''');
  final bytes = ZipEncoder().encode(archive);
  if (bytes == null) throw StateError('Không thể tạo file Excel.');
  return Uint8List.fromList(bytes);
}

String _style(int format, int font, int fill, int border, String align) =>
    '<xf numFmtId="$format" fontId="$font" fillId="$fill" borderId="$border" xfId="0" '
    'applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">'
    '<alignment horizontal="$align" vertical="center" wrapText="1"/></xf>';
