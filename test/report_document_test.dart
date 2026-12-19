import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app_admin/widgets/report_document.dart';

void main() {
  final report = ReportDocument(
    title: 'Báo cáo học phí',
    scope: 'Học kỳ 1 & 2',
    exportedAt: DateTime(2026, 12, 19, 11, 0),
    sections: reportSections(const [
      ReportRow('Số tiền', 'Tổng số tiền', 12000000, 'VNĐ'),
      ReportRow('Số tiền', 'Tỷ lệ', 62.5, '%'),
      ReportRow('Trạng thái', 'Không có dữ liệu <test>', null, 'lượt'),
      ReportRow('Số tiền', 'Đã thu', 7500000, 'VNĐ'),
    ]),
  );

  test('Giữ thứ tự mục và gom chỉ tiêu cùng nhóm', () {
    expect(report.sections.map((s) => s.title), ['Số tiền', 'Trạng thái']);
    expect(report.sections.first.rows.length, 3);
    expect(formatReportValue(report.sections.first.rows.first), '12.000.000');
    expect(formatReportValue(report.sections.last.rows.first), '—');
  });

  test('Excel giữ kiểu số, phần trăm, tiêu đề và cấu hình in A4', () {
    final zip = ZipDecoder().decodeBytes(buildReportExcel(report));
    String read(String name) =>
        utf8.decode(zip.findFile(name)!.content as List<int>);
    final sheet = read('xl/worksheets/sheet1.xml');
    final book = read('xl/workbook.xml');
    expect(sheet, contains('<v>12000000</v>'));
    expect(sheet, contains('<v>0.625</v>'));
    expect(sheet, contains('1. Số tiền'));
    expect(sheet, contains('2. Trạng thái'));
    expect(sheet, contains('paperSize="9"'));
    expect(sheet, contains('fitToWidth="1"'));
    expect(sheet, contains('Không có dữ liệu &lt;test&gt;'));
    expect(book, contains('_xlnm.Print_Area'));
    expect(book, contains('_xlnm.Print_Titles'));
  });

  test('HTML dùng cùng dữ liệu và thoát ký tự đặc biệt', () {
    final html = buildReportPrintHtml(report);
    expect(html, contains('Học kỳ 1 &amp; 2'));
    expect(html, contains('Không có dữ liệu &lt;test&gt;'));
    expect(html, contains('12.000.000'));
    expect(html, contains('62,50'));
    expect(html, contains('@page { size: A4 portrait'));
    expect(html, contains('.toolbar { display: none; }'));
    expect(html, contains('window.print()'));
  });
}
