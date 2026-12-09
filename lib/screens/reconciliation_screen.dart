import 'package:flutter/material.dart';
import '../core/api_client.dart';

class ReconciliationScreen extends StatefulWidget {
  const ReconciliationScreen({super.key});
  @override
  State<ReconciliationScreen> createState() => _ReconciliationScreenState();
}

class _ReconciliationScreenState extends State<ReconciliationScreen> {
  final session = TextEditingController();
  bool busy = false, flaggedOnly = false;
  String? error;
  int? loadedSession;
  int page = 1, total = 0;
  static const size = 50;
  Map<String, dynamic> summary = {}, sessionSummary = {};
  List<Map<String, dynamic>> rows = [];
  @override
  void dispose() { session.dispose(); super.dispose(); }

  Future<void> load(int target) async {
    if (busy) return;
    final id = int.tryParse(session.text.trim());
    if (id == null || id <= 0) {
      setState(() => error = 'Nhập ID học kỳ hợp lệ');
      return;
    }
    setState(() { busy = true; error = null; rows = []; summary = {}; sessionSummary = {}; loadedSession = null; total = 0; });
    try {
      final data = unwrapData(await ApiClient.instance.get('/api/accountant/reconciliation', query: {'sessionId': id, 'page': target, 'pageSize': size, 'flaggedOnly': flaggedOnly}));
      if (data is! Map || data['summary'] is! Map || data['rows'] is! List || data['total'] is! int) throw Exception('Phản hồi không hợp lệ');
      final overall = unwrapData(await ApiClient.instance.get('/api/accountant/reconciliation/summary', query: {'sessionId': id}));
      if (overall is! Map) throw Exception('Phản hồi tổng hợp không hợp lệ');
      if (!mounted) return;
      setState(() { sessionSummary = Map<String, dynamic>.from(overall); loadedSession = id; page = target; total = data['total'] as int; summary = Map<String, dynamic>.from(data['summary'] as Map); rows = asList(data['rows']); });
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }

  static const labels = <String, String>{'grossRecorded':'Đã thu ghi nhận', 'refundedRecorded':'Đã hoàn ghi nhận', 'refundPending':'Chờ hoàn', 'netRecorded':'Thu ròng ghi nhận', 'flaggedFees':'Hóa đơn có cảnh báo'};
  static const warnings = <String, String>{'CASH_NOT_VERIFIED':'Chưa xác minh tiền mặt','STUDENT_MISMATCH':'Sai sinh viên','INCOMPLETE_PAYMENT_RECORD':'Thiếu thông tin giao dịch','MULTIPLE_UNREFUNDED_PAYMENTS':'Nhiều giao dịch chưa hoàn','PAID_AMOUNT_MISMATCH':'Sai số tiền','UNALLOCATED_RECEIPT':'Khoản thu chưa phân bổ','REFUND_NOT_MATCHED':'Không khớp giao dịch hoàn tiền','VOID_REVIEW':'Cần kiểm tra giao dịch hủy'};
  List<String> flags(Map<String, dynamic> row) => (row['flags'] is List) ? (row['flags'] as List).map((v) => v.toString()).toList() : [];
  @override
  Widget build(BuildContext context) {
    final visible = rows;
    return Scaffold(appBar: AppBar(title: const Text('Đối soát tài chính')), body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Đối soát nội bộ, chỉ đọc. Chưa xác minh sao kê ngân hàng và tiền mặt.'),
      TextField(controller: session, enabled: !busy, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ID học kỳ'), onChanged: (_) => setState(() { loadedSession = null; rows = []; summary = {}; sessionSummary = {}; total = 0; error = null; })),
      FilledButton(onPressed: busy ? null : () => load(1), child: const Text('Đối soát')),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (loadedSession != null) ...[
        Text('Học kỳ $loadedSession — ${flaggedOnly ? "Có cảnh báo:" : "Tổng:"} $total hóa đơn'),
        const Text('Tổng hợp toàn học kỳ (chỉ giao dịch trực tuyến)', style: TextStyle(fontWeight: FontWeight.bold)),
        for (final e in labels.entries.where((e) => e.key != 'flaggedFees')) ListTile(dense: true, title: Text(e.value), trailing: Text('${sessionSummary[e.key] ?? "—"}')),
        Text('Hóa đơn tiền mặt chưa xác minh: ${sessionSummary['cashFees']}'),
        const Text('Tổng hợp trang hiện tại (VND, trừ số lượng hóa đơn)', style: TextStyle(fontWeight: FontWeight.bold)),
        for (final e in labels.entries) ListTile(dense: true, title: Text(e.value), trailing: Text('${summary[e.key] ?? 0}')),
        SwitchListTile(title: const Text('Chỉ hiện hóa đơn có cảnh báo trong học kỳ'), value: flaggedOnly, onChanged: busy ? null : (v) { setState(() => flaggedOnly = v); load(1); }),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [TextButton(onPressed: busy || page <= 1 ? null : () => load(page - 1), child: const Text('Trước')), Text('Trang $page'), TextButton(onPressed: busy || page * size >= total ? null : () => load(page + 1), child: const Text('Sau'))]),
        if (visible.isEmpty) const Text('Không có hóa đơn phù hợp trên trang này.'),
        for (final r in visible) Card(child: ExpansionTile(title: Text('Hóa đơn #${r['feeId']} — SV #${r['studentId']}'), subtitle: Text('${r['status']} | ${r['fundsStatus']} | ${flags(r).length} cảnh báo'), children: [
          for (final key in ['paymentMethod','expected','grossRecorded','refundedRecorded','refundPending','netRecorded','heldInvoiceAmount','transferredInvoiceAmount']) ListTile(dense: true, title: Text(key), trailing: Text('${r[key] ?? "—"}')),
          for (final flag in flags(r)) ListTile(leading: const Icon(Icons.warning_amber), title: Text(warnings[flag] ?? flag)),
          for (final p in asList(r['payments'])) ListTile(title: Text('${p['provider']} #${p['id']} — ${p['status']}'), subtitle: Text('Số tiền: ${p['amount']} | Mã: ${p['reference'] ?? "—"} | Ngày: ${p['paidAt'] ?? "—"}')),
        ])),
      ],
    ]));
  }
}
