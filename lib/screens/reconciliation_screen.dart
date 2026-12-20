import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/models.dart';
import '../core/school_api.dart';
import '../widgets/common.dart';
import 'admin/settlement_review_screen.dart';

class ReconciliationScreen extends StatefulWidget {
  const ReconciliationScreen({super.key});
  @override
  State<ReconciliationScreen> createState() => _ReconciliationScreenState();
}

class _ReconciliationScreenState extends State<ReconciliationScreen> {
  List<SessionItem> sessions = [];
  int? selectedSession;
  bool loadingSessions = true;
  String? sessionError;
  bool busy = false, flaggedOnly = false;
  String? error;
  int? loadedSession;
  int page = 1, total = 0;
  static const size = 50;
  Map<String, dynamic> summary = {}, sessionSummary = {};
  List<Map<String, dynamic>> rows = [];
  @override
  void initState() {
    super.initState();
    loadSessions();
  }

  Future<void> loadSessions() async {
    setState(() {
      loadingSessions = true;
      sessionError = null;
    });
    try {
      final result = await SchoolApi.instance.sessions();
      if (!mounted) return;
      setState(() {
        sessions = result;
        if (!sessions.any((s) => s.id == selectedSession)) {
          selectedSession = null;
          loadedSession = null;
          rows = [];
          summary = {};
          sessionSummary = {};
          total = 0;
        }
      });
    } catch (e) {
      if (mounted) setState(() => sessionError = '$e');
    } finally {
      if (mounted) setState(() => loadingSessions = false);
    }
  }

  Future<void> load(int target) async {
    if (busy) return;
    final id = selectedSession;
    if (id == null || id <= 0) {
      setState(() => error = 'Vui lòng chọn học kỳ');
      return;
    }
    setState(() {
      busy = true;
      error = null;
      rows = [];
      summary = {};
      sessionSummary = {};
      loadedSession = null;
      total = 0;
    });
    try {
      final data = unwrapData(
        await ApiClient.instance.get(
          '/api/admin/reconciliation',
          query: {
            'sessionId': id,
            'page': target,
            'pageSize': size,
            'flaggedOnly': flaggedOnly,
          },
        ),
      );
      if (data is! Map ||
          data['summary'] is! Map ||
          data['rows'] is! List ||
          data['total'] is! int)
        throw Exception('Phản hồi không hợp lệ');
      final overall = unwrapData(
        await ApiClient.instance.get(
          '/api/admin/reconciliation/summary',
          query: {'sessionId': id},
        ),
      );
      if (overall is! Map) throw Exception('Phản hồi tổng hợp không hợp lệ');
      if (!mounted) return;
      setState(() {
        sessionSummary = Map<String, dynamic>.from(overall);
        loadedSession = id;
        page = target;
        total = data['total'] as int;
        summary = Map<String, dynamic>.from(data['summary'] as Map);
        rows = asList(data['rows']);
      });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  static const labels = <String, String>{
    'grossRecorded': 'Đã thu ghi nhận',
    'refundedRecorded': 'Đã hoàn ghi nhận',
    'refundPending': 'Chờ hoàn',
    'netRecorded': 'Thu ròng ghi nhận',
    'flaggedFees': 'Hóa đơn có cảnh báo',
  };
  String _money(dynamic amount) => amount is num ? fmtMoney(amount) : '—';
  static const detailLabels = <String, String>{
    'paymentMethod': 'Phương thức thanh toán',
    'expected': 'Số tiền phải thu',
    'grossRecorded': 'Đã thu ghi nhận',
    'refundedRecorded': 'Đã hoàn ghi nhận',
    'refundPending': 'Đang chờ hoàn',
    'netRecorded': 'Thu ròng ghi nhận',
    'heldInvoiceAmount': 'Số tiền đang giữ',
    'transferredInvoiceAmount': 'Đã đối soát',
    'transferPendingInvoiceAmount': 'Chờ đối soát',
  };
  static const warnings = <String, String>{
    'CASH_NOT_VERIFIED': 'Thiếu thông tin phiếu thu tiền mặt',
    'STUDENT_MISMATCH': 'Sai sinh viên',
    'INCOMPLETE_PAYMENT_RECORD': 'Thiếu thông tin giao dịch',
    'MULTIPLE_UNREFUNDED_PAYMENTS': 'Nhiều giao dịch chưa hoàn',
    'PAID_AMOUNT_MISMATCH': 'Sai số tiền',
    'UNALLOCATED_RECEIPT': 'Khoản thu chưa phân bổ',
    'REFUND_NOT_MATCHED': 'Không khớp giao dịch hoàn tiền',
    'VOID_REVIEW': 'Cần kiểm tra giao dịch hủy',
  };
  List<String> flags(Map<String, dynamic> row) => (row['flags'] is List)
      ? (row['flags'] as List).map((v) => v.toString()).toList()
      : [];
  String _status(dynamic status) => switch (status) {
    'Paid' => 'Đã thu',
    'Unpaid' => 'Chưa thu',
    'Pending' => 'Đang xử lý',
    'Overdue' => 'Quá hạn',
    'Cancelled' => 'Đã hủy',
    'NotReceived' => 'Chưa nhận tiền',
    'Held' => 'Đã thu, chưa đối soát',
    'TransferPending' => 'Chờ đối soát',
    'Transferred' => 'Đã đối soát',
    'RefundPending' => 'Chờ hoàn tiền',
    'Refunded' => 'Đã hoàn tiền',
    'Voided' => 'Đã hủy giao dịch',
    'Failed' => 'Thất bại',
    _ => '${status ?? "—"}',
  };

  Future<void> _review(Map<String, dynamic> row) async {
    final id = (row['feeId'] as num).toInt();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SettlementReviewScreen(feeId: id)),
    );
    if (mounted) await load(page);
  }

  Widget _overview() => LayoutBuilder(
    builder: (context, c) {
      final columns = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 420 ? 2 : 1);
      final w = (c.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final e in labels.entries.where((e) => e.key != 'flaggedFees'))
            SizedBox(
              width: w,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.value,
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _money(sessionSummary[e.key]),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final visible = rows;
    return Scaffold(
      appBar: AppBar(title: const Text('Đối soát tài chính')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Đối soát nội bộ từ giao dịch và phiếu thu đã ghi nhận. Không thay thế sao kê ngân hàng.',
          ),
          if (loadingSessions) const LinearProgressIndicator(),
          if (sessionError != null) ...[
            Text(
              sessionError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            OutlinedButton(
              onPressed: loadingSessions ? null : loadSessions,
              child: const Text('Tải lại học kỳ'),
            ),
          ],
          if (!loadingSessions && sessionError == null && sessions.isEmpty)
            const Text('Chưa có học kỳ để đối soát.'),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: ValueKey(selectedSession),
            initialValue: selectedSession,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Chọn học kỳ'),
            items: [
              for (final s in sessions)
                DropdownMenuItem(
                  value: s.id,
                  child: Text(
                    '${s.name} • ${s.academicYear}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: busy || loadingSessions
                ? null
                : (v) => setState(() {
                    selectedSession = v;
                    loadedSession = null;
                    rows = [];
                    summary = {};
                    sessionSummary = {};
                    total = 0;
                    error = null;
                  }),
          ),
          FilledButton(
            onPressed:
                busy ||
                    loadingSessions ||
                    sessionError != null ||
                    selectedSession == null
                ? null
                : () => load(1),
            child: const Text('Xem báo cáo đối soát'),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (loadedSession != null) ...[
            Text(
              'Học kỳ $loadedSession — ${flaggedOnly ? "Có cảnh báo:" : "Tổng:"} $total hóa đơn',
            ),
            const Text(
              'Tổng hợp toàn học kỳ (trực tuyến và tiền mặt)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _overview(),
            const SizedBox(height: 10),
            Text(
              'Phiếu thu tiền mặt: ${sessionSummary['cashFees']} • Chưa đối soát: ${sessionSummary['cashAwaiting']}',
            ),
            Card(
              child: ExpansionTile(
                title: const Text('Tổng hợp trang đang xem'),
                children: [
                  for (final e in labels.entries)
                    ListTile(
                      dense: true,
                      title: Text(e.value),
                      trailing: Text(
                        e.key == 'flaggedFees'
                            ? '${summary[e.key] ?? 0}'
                            : _money(summary[e.key]),
                      ),
                    ),
                ],
              ),
            ),
            SwitchListTile(
              title: const Text('Chỉ hiện hóa đơn có cảnh báo trong học kỳ'),
              value: flaggedOnly,
              onChanged: busy
                  ? null
                  : (v) {
                      setState(() => flaggedOnly = v);
                      load(1);
                    },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: busy || page <= 1 ? null : () => load(page - 1),
                  child: const Text('Trước'),
                ),
                Text('Trang $page'),
                TextButton(
                  onPressed: busy || page * size >= total
                      ? null
                      : () => load(page + 1),
                  child: const Text('Sau'),
                ),
              ],
            ),
            if (visible.isEmpty)
              const Text('Không có hóa đơn phù hợp trên trang này.'),
            for (final r in visible)
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      title: Text(
                        'Khoản phí #${r['feeId']} • SV #${r['studentId']}',
                      ),
                      subtitle: Text(
                        '${_status(r['status'])} · ${_status(r['fundsStatus'])} · ${flags(r).length} cảnh báo',
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: busy ? null : () => _review(r),
                        child: const Text('Kiểm tra'),
                      ),
                    ),
                    ExpansionTile(
                      title: const Text('Số liệu và giao dịch'),
                      children: [
                        for (final e in detailLabels.entries)
                          ListTile(
                            dense: true,
                            title: Text(e.value),
                            trailing: Text(
                              e.key == 'paymentMethod'
                                  ? '${r[e.key] ?? "—"}'
                                  : _money(r[e.key]),
                            ),
                          ),
                        for (final flag in flags(r))
                          ListTile(
                            leading: const Icon(Icons.warning_amber),
                            title: Text(warnings[flag] ?? flag),
                          ),
                        for (final p in asList(r['payments']))
                          ListTile(
                            title: Text(
                              '${p['provider']} #${p['id']} — ${_status(p['status'])}',
                            ),
                            subtitle: Text(
                              'Số tiền: ${_money(p['amount'])} | Mã: ${p['reference'] ?? "—"} | Ngày: ${p['paidAt'] ?? "—"}',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
