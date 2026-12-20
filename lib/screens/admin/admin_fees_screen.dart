import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';
import '../business/refunds_screen.dart';
import '../reconciliation_screen.dart';
import 'settlement_review_screen.dart';

enum _FeeFilter {
  all,
  unpaid,
  paid,
  settlement,
  proof,
  overdue,
  refund,
  cancelled,
}

class AdminFeesScreen extends StatefulWidget {
  const AdminFeesScreen({super.key});

  @override
  State<AdminFeesScreen> createState() => _AdminFeesScreenState();
}

class _AdminFeesScreenState extends State<AdminFeesScreen> {
  int _tick = 0;
  String _query = '';
  final _searchController = TextEditingController();
  _FeeFilter _filter = _FeeFilter.all;
  int? _session;
  String _method = '';
  int _page = 0;
  static const _size = 25;

  bool _match(FeeItem f) {
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty &&
        ![
          f.studentName ?? '',
          f.subjectName,
          f.id.toString(),
          f.studentId.toString(),
          f.transactionId ?? '',
          f.settlementCode ?? '',
          f.settlementGatewayReference ?? '',
          f.settlementReference ?? '',
        ].any((s) => s.toLowerCase().contains(q)))
      return false;
    if (_session != null && f.sessionId != _session) return false;
    if (_method.isNotEmpty && f.paymentMethod?.toUpperCase() != _method)
      return false;
    return switch (_filter) {
      _FeeFilter.all => true,
      _FeeFilter.unpaid => f.isOutstanding,
      _FeeFilter.paid => f.isReceivable && f.isPaid,
      _FeeFilter.settlement => f.canConfirmSettlement,
      _FeeFilter.proof => f.studentEvidence != null,
      _FeeFilter.overdue => f.overdue,
      _FeeFilter.refund => f.awaitingRefund || f.isRefunded,
      _FeeFilter.cancelled =>
        f.isCancelled && !f.awaitingRefund && !f.isRefunded,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted)
      setState(() {
        _tick++;
        _page = 0;
      });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody<List<FeeItem>>(
      key: ValueKey(_tick),
      load: () async {
        final items = await SchoolApi.instance.allFees();
        items.sort((a, b) => b.id.compareTo(a.id));
        return items;
      },
      builder: (context, all, reload) {
        final sessions = <int, String>{
          for (final f in all)
            f.sessionId: f.sessionName ?? 'Học kỳ #${f.sessionId}',
        };
        final visible = all.where(_match).toList();
        final scope = all
            .where((f) => _session == null || f.sessionId == _session)
            .toList();
        final active = scope.where((f) => f.isReceivable).toList();
        double sum(Iterable<FeeItem> fees) =>
            fees.fold<double>(0, (a, b) => a + b.totalAmount);
        final total = sum(active), paid = sum(active.where((f) => f.isPaid));
        final outstanding = sum(active.where((f) => f.isOutstanding));
        final cashRefund = sum(scope.where((f) => f.awaitingRefund));
        final settlement = sum(scope.where((f) => f.canConfirmSettlement));
        final pageCount = (visible.length / _size).ceil();
        final page = pageCount == 0 ? 0 : _page.clamp(0, pageCount - 1).toInt();
        final shown = visible.skip(page * _size).take(_size);
        return ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(
              'Quản lý học phí',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Khoản phải thu, thanh toán, công nợ và hoàn tiền theo học kỳ.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => _open(const CreateFeeScreen()),
                  icon: const Icon(Icons.add),
                  label: const Text('Tạo bổ sung học phí'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => setState(() {
                    _filter = _FeeFilter.settlement;
                    _page = 0;
                  }),
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(
                    'Chờ đối soát (${scope.where((f) => f.canConfirmSettlement).length})',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _filter = _FeeFilter.proof;
                    _page = 0;
                  }),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    'Minh chứng SV (${scope.where((f) => f.studentEvidence != null).length})',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(const RefundsScreen()),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Hoàn tiền'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(const ReconciliationScreen()),
                  icon: const Icon(Icons.balance_outlined),
                  label: const Text('Báo cáo đối soát'),
                ),
                OutlinedButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tải lại'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: DropdownButtonFormField<int>(
                initialValue: sessions.containsKey(_session) ? _session : 0,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Học kỳ'),
                items: [
                  const DropdownMenuItem(
                    value: 0,
                    child: Text('Tất cả học kỳ'),
                  ),
                  for (final e in sessions.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text(e.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _session = v == 0 ? null : v;
                  _page = 0;
                }),
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                final columns = c.maxWidth >= 1100
                    ? 5
                    : (c.maxWidth >= 540 ? 3 : 2);
                final w = (c.maxWidth - 12 * (columns - 1)) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _metric('Tổng cần thu', total, w),
                    _metric('Đã thu', paid, w),
                    _metric('Còn phải thu', outstanding, w),
                    _metric('Khoản phí chờ hoàn', cashRefund, w),
                    _metric('Khoản chờ đối soát', settlement, w),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Tổng hợp theo học kỳ; không tính khoản đã hủy/chờ hoàn vào số phải thu. Giao dịch thu trùng xem ở Hoàn tiền.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText:
                          'Tên sinh viên, môn, mã phí, giao dịch, đối soát',
                    ),
                    onChanged: (v) => setState(() {
                      _query = v;
                      _page = 0;
                    }),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 230),
                  child: DropdownButtonFormField<String>(
                    initialValue: _method,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Phương thức'),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('Tất cả')),
                      DropdownMenuItem(value: 'CASH', child: Text('Tiền mặt')),
                      DropdownMenuItem(value: 'SEPAY', child: Text('SePay')),
                      DropdownMenuItem(value: 'VNPAY', child: Text('VNPay')),
                    ],
                    onChanged: (v) => setState(() {
                      _method = v ?? '';
                      _page = 0;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in const {
                  _FeeFilter.all: 'Tất cả',
                  _FeeFilter.unpaid: 'Chưa thu',
                  _FeeFilter.paid: 'Đã thu',
                  _FeeFilter.settlement: 'Chờ đối soát',
                  _FeeFilter.proof: 'Có minh chứng SV',
                  _FeeFilter.overdue: 'Quá hạn',
                  _FeeFilter.refund: 'Hoàn tiền',
                  _FeeFilter.cancelled: 'Đã hủy',
                }.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _filter == e.key,
                    onSelected: (_) => setState(() {
                      _filter = e.key;
                      _page = 0;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${visible.length} khoản theo bộ lọc · Tổng giá trị ${fmtMoney(sum(visible))}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (visible.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: Text('Không có khoản phí phù hợp.')),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 820) {
                    return Column(
                      children: [
                        for (final f in shown)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          f.studentName ?? 'SV #${f.studentId}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        fmtMoney(f.totalAmount),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '#${f.id} • ${f.subjectName} • ${f.sessionName ?? "HK #${f.sessionId}"}',
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      StatusChip(
                                        f.statusLabel,
                                        Colors.grey.shade800,
                                      ),
                                      Text(f.fundsLabel),
                                      Text(f.methodLabel),
                                      if (f.studentEvidence != null)
                                        const Text(
                                          'Có minh chứng SV',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      Text('Hạn: ${fmtDate(f.dueDate)}'),
                                    ],
                                  ),
                                  const Divider(),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            _open(FeeDetailScreen(fee: f)),
                                        child: const Text('Chi tiết'),
                                      ),
                                      if (f.canConfirmSettlement ||
                                          f.studentEvidence != null)
                                        FilledButton(
                                          onPressed: () => _open(
                                            SettlementReviewScreen(feeId: f.id),
                                          ),
                                          child: Text(
                                            f.canConfirmSettlement
                                                ? 'Đối soát'
                                                : 'Kiểm tra',
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  }
                  return Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 18,
                        horizontalMargin: 14,
                        dataRowMinHeight: 64,
                        dataRowMaxHeight: 84,
                        columns: const [
                          DataColumn(label: Text('Sinh viên / Mã phí')),
                          DataColumn(label: Text('Môn học / Học kỳ')),
                          DataColumn(label: Text('Tổng tiền'), numeric: true),
                          DataColumn(label: Text('Hạn đóng')),
                          DataColumn(label: Text('Thanh toán / Dòng tiền')),
                          DataColumn(label: Text('Xử lý')),
                        ],
                        rows: [
                          for (final f in shown)
                            DataRow(
                              cells: [
                                DataCell(
                                  SizedBox(
                                    width: 155,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          f.studentName ?? 'SV #${f.studentId}',
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '#${f.id}',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(
                                  SizedBox(
                                    width: 180,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          f.subjectName,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 2,
                                        ),
                                        Text(
                                          f.sessionName ?? 'HK #${f.sessionId}',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    fmtMoney(f.totalAmount),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataCell(Text(fmtDate(f.dueDate))),
                                DataCell(
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      StatusChip(
                                        f.statusLabel,
                                        f.awaitingRefund || f.overdue
                                            ? Colors.orange.shade800
                                            : f.isPaid && f.isReceivable
                                            ? Colors.green.shade700
                                            : Colors.grey.shade700,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${f.methodLabel} · ${f.fundsLabel}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            _open(FeeDetailScreen(fee: f)),
                                        child: const Text('Chi tiết'),
                                      ),
                                      if (f.canConfirmSettlement ||
                                          f.studentEvidence != null)
                                        FilledButton(
                                          onPressed: () => _open(
                                            SettlementReviewScreen(feeId: f.id),
                                          ),
                                          child: Text(
                                            f.canConfirmSettlement
                                                ? 'Đối soát'
                                                : 'Kiểm tra',
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            if (pageCount > 0)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Trang trước',
                    onPressed: page == 0
                        ? null
                        : () => setState(() => _page = page - 1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Trang ${page + 1}/$pageCount'),
                  IconButton(
                    tooltip: 'Trang sau',
                    onPressed: page + 1 >= pageCount
                        ? null
                        : () => setState(() => _page = page + 1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _metric(String label, double value, double width) => SizedBox(
    width: width,
    child: Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 8),
            Text(
              fmtMoney(value),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    ),
  );
}

class FeeDetailScreen extends StatefulWidget {
  final FeeItem fee;
  const FeeDetailScreen({super.key, required this.fee});
  @override
  State<FeeDetailScreen> createState() => _FeeDetailScreenState();
}

class _FeeDetailScreenState extends State<FeeDetailScreen> {
  late FeeItem _fee = widget.fee;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refreshFee();
  }

  Future<void> _refreshFee() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _fetchFee();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fetchFee() async {
    final fresh = await SchoolApi.instance.feeById(_fee.id);
    if (mounted) setState(() => _fee = fresh);
  }

  Future<void> _confirmCash() async {
    if (_busy) return;
    setState(() => _busy = true);
    final v = await showFormSheet(
      context,
      title: 'Xác nhận thu tiền mặt',
      note:
          'Chỉ xác nhận sau khi đã nhận đủ ${fmtMoney(_fee.totalAmount)}. Sinh viên: ${_fee.studentName ?? _fee.studentId}. Không chuyển tiền qua ngân hàng.',
      submitText: 'Ghi nhận đã thu',
      fields: const [
        FieldSpec('reference', 'Mã phiếu thu thực tế'),
        FieldSpec(
          'amount',
          'Số tiền đã nhận (VNĐ)',
          kind: FieldKind.decimal,
          min: 1,
        ),
      ],
      validate: (v) {
        if ((v['reference'] as String).length > 80)
          return 'Mã phiếu thu tối đa 80 ký tự.';
        if (v['amount'] != _fee.totalAmount)
          return 'Số tiền phải bằng tổng học phí.';
        return null;
      },
    );
    if (!mounted) return;
    if (v == null) {
      setState(() => _busy = false);
      return;
    }
    try {
      await SchoolApi.instance.confirmCashFee(
        _fee.id,
        amount: v['amount'] as num,
        reference: v['reference'] as String,
      );
      if (mounted) showSnack(context, 'Đã ghi nhận thu tiền mặt.');
    } catch (e) {
      if (mounted) {
        showSnack(context, e is ApiException ? e.message : '$e', error: true);
      }
    } finally {
      // Always refresh, including HTTP 409 or an uncertain network response.
      try {
        await _fetchFee();
      } catch (e) {
        if (mounted)
          showSnack(context, 'Không tải được trạng thái mới: $e', error: true);
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reviewSettlement() async {
    if (_busy) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SettlementReviewScreen(feeId: _fee.id)),
    );
    if (!mounted) return;
    try {
      final fresh = await SchoolApi.instance.feeById(_fee.id);
      if (mounted) setState(() => _fee = fresh);
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }

  Future<void> _editDue() async {
    final now = DateTime.now();
    final initial = _fee.dueDate.isAfter(now)
        ? _fee.dueDate
        : now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (date == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await SchoolApi.instance.updateFee(
        _fee,
        status: _fee.status,
        dueDate: DateTime(date.year, date.month, date.day, 23, 59, 59),
      );
      final fresh = await SchoolApi.instance.feeById(_fee.id);
      if (mounted) setState(() => _fee = fresh);
    } catch (e) {
      if (mounted)
        showSnack(context, e is ApiException ? e.message : '$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _row(String key, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(key, style: const TextStyle(color: Colors.black54)),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _section(String title, List<Widget> widgets) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const Divider(),
          ...widgets,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final f = _fee;
    final canEditDue =
        f.status == 'Unpaid' &&
        f.fundsStatus == 'NotReceived' &&
        f.paymentStartDate == null;
    return Scaffold(
      appBar: AppBar(
        title: Text('Chi tiết khoản phí #${f.id}'),
        actions: [
          IconButton(
            tooltip: 'Tải lại dữ liệu',
            onPressed: _busy ? null : _refreshFee,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('Thông tin đăng ký', [
            _row('Sinh viên', f.studentName ?? '#${f.studentId}'),
            _row('Môn học', f.subjectName),
            _row('Học kỳ', f.sessionName ?? '#${f.sessionId}'),
          ]),
          _section('Số tiền và thời hạn', [
            _row('Tín chỉ', '${f.credits}'),
            _row('Đơn giá / tín chỉ', fmtMoney(f.pricePerCredit)),
            _row('Học phí gốc', fmtMoney(f.amount)),
            _row('Phí trễ hạn', fmtMoney(f.lateFee)),
            _row('Tổng học phí', fmtMoney(f.totalAmount)),
            _row(
              'Mở thu',
              f.paymentStartDate == null
                  ? 'Chưa mở'
                  : fmtDateTime(f.paymentStartDate!),
            ),
            _row('Hạn đóng', fmtDateTime(f.dueDate)),
            if (canEditDue)
              OutlinedButton(
                onPressed: _busy ? null : _editDue,
                child: const Text('Sửa hạn dự kiến trước khi mở thu'),
              ),
          ]),
          if (f.adminActions.isNotEmpty)
            _section('Lịch sử xử lý của Admin', [
              for (final action in f.adminActions)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history),
                  title: Text(action.label),
                  subtitle: Text(
                    '${action.actorLabel} • ${action.createdAt == null ? "—" : fmtDateTime(action.createdAt!)}'
                    '${action.paymentId == null ? "" : " • GD #${action.paymentId}"}',
                  ),
                ),
            ]),
          _section('Thanh toán và dòng tiền', [
            if (f.studentEvidence != null)
              _row('Minh chứng sinh viên', f.studentEvidence!.fileName),
            _row('Trạng thái', f.statusLabel),
            _row('Dòng tiền', f.fundsLabel),
            _row('Phương thức', f.methodLabel),
            _row('Mã thu / giao dịch', f.transactionId ?? '—'),
            _row('Ngày thu', f.paidAt == null ? '—' : fmtDateTime(f.paidAt!)),
            _row(
              'Ngày hoàn',
              f.refundedAt == null ? '—' : fmtDateTime(f.refundedAt!),
            ),
            _row(
              'Ngày đối soát',
              f.transferredAt == null ? '—' : fmtDateTime(f.transferredAt!),
            ),
            if (f.transferredAt != null || f.settlementCode != null) ...[
              _row(
                'Mã phiếu đối soát',
                f.settlementCode ?? 'Chưa cấp (dữ liệu cũ)',
              ),
              if (f.settlementGatewayReference != null)
                _row(
                  'Mã giao dịch SePay đã đối chiếu',
                  f.settlementGatewayReference!,
                ),
              _row(
                'Mã chứng từ ngân hàng / phiếu thu',
                f.settlementReference ?? '—',
              ),
            ],
            if (f.paymentMethod == 'CASH' && f.paidAt != null)
              _row(
                'Người thu tiền',
                f.latestAction('CashCollection')?.actorLabel ??
                    'Chưa có thông tin',
              ),
            if (f.transferredAt != null)
              _row(
                'Người đối soát',
                f.latestAction('Settlement')?.actorLabel ?? 'Chưa có thông tin',
              ),
            FilledButton.icon(
              onPressed: _busy ? null : _reviewSettlement,
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(
                f.canConfirmSettlement
                    ? 'Kiểm tra giao dịch và đối soát'
                    : 'Xem giao dịch và chứng từ',
              ),
            ),
            if (f.canPay)
              FilledButton.icon(
                onPressed: _busy ? null : _confirmCash,
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Xác nhận thu tiền mặt'),
              ),
            if (f.awaitingRefund)
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RefundsScreen(),
                          ),
                        );
                        if (!mounted) return;
                        try {
                          final fresh = await SchoolApi.instance.feeById(f.id);
                          if (mounted) setState(() => _fee = fresh);
                        } catch (e) {
                          if (mounted) showSnack(context, '$e', error: true);
                        }
                      },
                child: const Text('Mở danh sách hoàn tiền'),
              ),
            if (_busy) const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text(
              'Trạng thái được cập nhật qua xác nhận thanh toán hoặc quy trình lớp học phần. Không sửa hay xóa chứng từ tài chính trực tiếp.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ]),
        ],
      ),
    );
  }
}

// ======================= THÊM KHOẢN PHÍ =======================
class CreateFeeScreen extends StatefulWidget {
  const CreateFeeScreen({super.key});

  @override
  State<CreateFeeScreen> createState() => _CreateFeeScreenState();
}

class _CreateFeeScreenState extends State<CreateFeeScreen> {
  late Future<List<List<dynamic>>> _lookups;
  StudentRow? _student;
  SubjectItem? _subject;
  SessionItem? _session;
  DateTime _due = DateTime.now().add(const Duration(days: 14));
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _lookups = Future.wait<List<dynamic>>([
      SchoolApi.instance.subjects(),
      SchoolApi.instance.sessions(),
    ]);
  }

  Future<void> _pickStudent() async {
    final s = await showDialog<StudentRow>(
      context: context,
      builder: (_) => const _StudentPickerDialog(),
    );
    if (s != null) setState(() => _student = s);
  }

  Future<void> _save() async {
    if (_student == null || _subject == null || _session == null) {
      showSnack(
        context,
        'Vui lòng chọn đủ sinh viên, môn học và học kỳ',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await SchoolApi.instance.createFee(
        studentId: _student!.id,
        subjectId: _subject!.id,
        sessionId: _session!.id,
        dueDate: _due,
      );
      if (!mounted) return;
      showSnack(context, 'Đã tạo khoản phí');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thêm khoản phí')),
      body: FutureBuilder<List<List<dynamic>>>(
        future: _lookups,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorView(
              message: '${snap.error}',
              onRetry: () => setState(() {
                _lookups = Future.wait<List<dynamic>>([
                  SchoolApi.instance.subjects(),
                  SchoolApi.instance.sessions(),
                ]);
              }),
            );
          }
          final subjects = snap.data![0].cast<SubjectItem>();
          final sessions = snap.data![1].cast<SessionItem>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.person_search),
                label: Text(
                  _student == null
                      ? 'Chọn sinh viên'
                      : '${_student!.fullName}${_student!.keyId != null ? ' (${_student!.keyId})' : ''}',
                ),
                onPressed: _pickStudent,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SubjectItem>(
                value: _subject,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Môn học'),
                items: [
                  for (final s in subjects)
                    DropdownMenuItem(
                      value: s,
                      child: Text(
                        '${s.name} (${s.credits} TC)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _subject = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SessionItem>(
                value: _session,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Học kỳ'),
                items: [
                  for (final s in sessions)
                    DropdownMenuItem(
                      value: s,
                      child: Text(
                        '${s.name} – ${s.academicYear}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _session = v),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text('Hạn đóng: ${fmtDate(_due)}'),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _due,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 30),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                  );
                  if (d != null) setState(() => _due = d);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Số tiền được backend tự tính = số tín chỉ × đơn giá của học kỳ đã chọn '
                '(cần đã khai báo "Đơn giá tín chỉ" cho học kỳ đó).',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).hintColor,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Tạo khoản phí'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StudentPickerDialog extends StatefulWidget {
  const _StudentPickerDialog();

  @override
  State<_StudentPickerDialog> createState() => _StudentPickerDialogState();
}

class _StudentPickerDialogState extends State<_StudentPickerDialog> {
  final _ctrl = TextEditingController();
  List<StudentRow> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await SchoolApi.instance.students(size: 30, search: _ctrl.text);
      setState(() => _results = r.items);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Chọn sinh viên'),
      content: SizedBox(
        width: double.maxFinite,
        height: 380,
        child: Column(
          children: [
            TextField(
              controller: _ctrl,
              decoration: InputDecoration(
                hintText: 'Tìm theo tên / mã SV',
                isDense: true,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: _results.length,
                itemBuilder: (context, i) {
                  final s = _results[i];
                  return ListTile(
                    title: Text(s.fullName),
                    subtitle: Text(
                      '${s.keyId ?? 'ID ${s.id}'}${s.majorName != null ? ' • ${s.majorName}' : ''}',
                    ),
                    onTap: () => Navigator.pop(context, s),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}
