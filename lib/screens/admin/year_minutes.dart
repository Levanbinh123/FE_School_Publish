import 'dart:convert';
// ignore: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';

String _route(int id) => '/api/admin/academic-years/$id/minutes';

Future<String?> reviewYear(BuildContext context, AcademicYearItem year) async {
  try {
    final data = await ApiClient.instance.get('${_route(year.id)}/preview');
    final rows = data['rows'] as List;
    final token = data['token'] as String;
    if (!context.mounted) return null;
    return await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Biên bản tổng kết năm học'),
        content: SizedBox(
          width: 680,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('BẢN XEM TRƯỚC  •  Chưa ký', style: TextStyle(fontSize: 12)),
              for (final row in rows)
                if (row['value'] == '')
                  Container(
                    color: const Color(0xffeeeeee),
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(top: 12),
                    child: Text(row['label'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xffdddddd)))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(flex: 2, child: Text(row['label'])),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: Text(row['value'])),
                    ]),
                  ),
              const SizedBox(height: 16),
              const Text('Sau khi ký, hệ thống sẽ khóa năm học và lưu bản PDF kèm ảnh chữ ký.'),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Quay lại')),
          FilledButton(onPressed: () => Navigator.pop(ctx, token), child: const Text('Đã kiểm tra, tiếp tục ký')),
        ],
      ),
    );
  } catch (e) {
    if (context.mounted) showSnack(context, e.toString());
    return null;
  }
}

Future<String> signYear(AcademicYearItem year, String token, String signature) async {
  await ApiClient.instance.put('/api/admin/academic-years/${year.id}/close', body: {
    'previewToken': token,
    'confirmReviewed': true,
    'confirmation': 'Tôi đã rà soát biên bản tổng kết và đồng ý đóng năm học ${year.displayName}.',
    'signatureData': signature,
  });
  return 'Đã khóa năm học và lưu biên bản. Chọn Tải biên bản PDF để xem lại.';
}

Future<bool?> downloadYear(BuildContext context, AcademicYearItem year) async {
  try {
    final data = await ApiClient.instance.get(_route(year.id));
    final bytes = base64Decode(data['pdf'] as String);
    final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], 'application/pdf'));
    final link = html.AnchorElement(href: url)..download = 'Bien-ban-nam-hoc-${year.id}.pdf';
    html.document.body?.append(link);
    link.click();
    link.remove();
    Future<void>.delayed(const Duration(seconds: 30), () => html.Url.revokeObjectUrl(url));
  } catch (e) {
    if (context.mounted) showSnack(context, e.toString());
  }
  return false;
}
