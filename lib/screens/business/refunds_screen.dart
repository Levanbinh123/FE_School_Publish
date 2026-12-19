import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';
import '../admin/school_email_screen.dart';

class RefundsScreen extends StatefulWidget {
  const RefundsScreen({super.key});

  @override
  State<RefundsScreen> createState() => _RefundsScreenState();
}

class _RefundsScreenState extends State<RefundsScreen> {
  static const _base = '/api/admin/refunds';
  static const _size = 30;
  List<Map<String, dynamic>> _rows = [];
  bool _history = false, _busy = false;
  int _page = 1;
  String _provider = 'sepay';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _fetch() async {
    final data = unwrapData(
      await ApiClient.instance.get(
        _history
            ? '$_base/history?provider=$_provider&page=$_page&pageSize=$_size'
            : '$_base/pending',
      ),
    );
    late final List<Map<String, dynamic>> rows;
    if (_history && data is List) {
      rows = [
        for (final r in asList(data)) {...r, 'provider': _provider},
      ];
    } else if (!_history && data is Map) {
      rows = [
        for (final p in ['sepay', 'vnpay', 'cash'])
          for (final r in asList(data[p])) {...r, 'provider': p},
      ];
    } else {
      throw const FormatException('Danh sách giao dịch không hợp lệ.');
    }
    if (mounted) setState(() => _rows = rows);
  }

  Future<void> _load() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _rows = [];
    });
    try {
      await _fetch();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm(Map<String, dynamic> r) async {
    if (_busy || _history) return;
    setState(() => _busy = true);
    final v = await showFormSheet(
      context,
      title: 'Xác nhận đã hoàn tiền',
      note:
          'Kiểm tra với người xử lý khác và sao kê để tránh chuyển hoàn trùng. Chỉ xác nhận khi đã hoàn thực tế ${_money(r['amount'])}. Hệ thống không tự chuyển tiền.',
      submitText: 'Ghi nhận hoàn tiền',
      fields: const [FieldSpec('reference', 'Mã chứng từ hoàn tiền thực tế')],
      validate: (v) => (v['reference'] as String).length > 100
          ? 'Mã giao dịch tối đa 100 ký tự.'
          : null,
    );
    if (!mounted) return;
    if (v == null) {
      setState(() => _busy = false);
      return;
    }
    setState(() => _error = null);
    try {
      await ApiClient.instance.post(
        '$_base/${r['provider']}/${r['feeId']}/${r['id']}/confirm',
        body: {'reference': v['reference'], 'amount': r['amount']},
      );
      if (!mounted) return;
      showSnack(context, 'Đã ghi nhận hoàn tiền và tạo thông báo email.');
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      // Do not leave a stale pending row after another admin has confirmed.
      if (mounted) {
        setState(() => _rows = []);
        try {
          await _fetch();
        } catch (e) {
          if (mounted)
            setState(
              () => _error = '${_error ?? ""} Không tải được dữ liệu mới: $e',
            );
        }
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  String _actor(Map<String, dynamic> row) {
    final raw = row['confirmedBy'];
    return raw is Map
        ? FeeOperationItem.fromJson(Map<String, dynamic>.from(raw)).actorLabel
        : 'Chưa có thông tin (dữ liệu cũ)';
  }

  String _money(dynamic value) => value is num ? fmtMoney(value) : '—';
  String _date(dynamic value) {
    final date = DateTime.tryParse('$value');
    return date == null ? '—' : fmtDateTime(date.toLocal());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Hoàn tiền học phí'),
      actions: [
        IconButton(
          tooltip: 'Email xác nhận hoàn tiền',
          onPressed: _busy ? null : () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const SchoolEmailScreen(eventType: 'RefundConfirmed'))),
          icon: const Icon(Icons.mail_outline),
        ),
        IconButton(
          tooltip: 'Làm mới',
          onPressed: _busy ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Chờ hoàn tiền')),
            ButtonSegment(value: true, label: Text('Lịch sử')),
          ],
          selected: {_history},
          onSelectionChanged: _busy
              ? null
              : (values) {
                  setState(() {
                    _history = values.first;
                    _page = 1;
                  });
                  _load();
                },
        ),
        if (_history)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: DropdownButtonFormField<String>(
              value: _provider,
              decoration: const InputDecoration(
                labelText: 'Phương thức thanh toán',
              ),
              items: const [
                DropdownMenuItem(value: 'sepay', child: Text('SePay')),
                DropdownMenuItem(value: 'vnpay', child: Text('VNPay')),
                DropdownMenuItem(value: 'cash', child: Text('Tiền mặt')),
              ],
              onChanged: _busy
                  ? null
                  : (v) {
                      if (v == null) return;
                      setState(() {
                        _provider = v;
                        _page = 1;
                      });
                      _load();
                    },
            ),
          ),
        if (_busy) const LinearProgressIndicator(),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (!_busy && _rows.isEmpty && _error == null)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Không có giao dịch.'),
          ),
        for (final r in _rows)
          Card(
            child: ExpansionTile(
              title: Text(
                _money(r['amount']),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${r['provider'] == "cash"
                    ? "Tiền mặt"
                    : r['provider'] == "sepay"
                    ? "SePay"
                    : "VNPay"} • Hóa đơn #${r['feeId']} • ${_history ? "Đã hoàn" : "Chờ hoàn"}',
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                ListTile(
                  dense: true,
                  title: const Text('Sinh viên'),
                  trailing: Text('#${r['studentId']}'),
                ),
                ListTile(
                  dense: true,
                  title: const Text('Mã giao dịch thu'),
                  subtitle: Text('${r['reference'] ?? "—"}'),
                ),
                ListTile(
                  dense: true,
                  title: const Text('Ngày thanh toán'),
                  subtitle: Text(_date(r['paidAt'])),
                ),
                if (_history) ...[
                  ListTile(
                    dense: true,
                    title: const Text('Ngày hoàn tiền'),
                    subtitle: Text(_date(r['refundedAt'])),
                  ),
                  ListTile(
                    dense: true,
                    title: const Text('Người xác nhận hoàn tiền'),
                    subtitle: Text(_actor(r)),
                  ),
                  ListTile(
                    dense: true,
                    title: const Text('Mã chứng từ hoàn tiền'),
                    subtitle: Text(
                      '${r['refundTransactionNo'] ?? (r['provider'] == "cash" ? "Lưu trong nhật ký thao tác" : "—")}',
                    ),
                  ),
                ] else
                  FilledButton(
                    onPressed: _busy ? null : () => _confirm(r),
                    child: const Text('Xác nhận đã hoàn tiền'),
                  ),
              ],
            ),
          ),
        if (_history)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: _busy || _page <= 1
                    ? null
                    : () {
                        setState(() => _page--);
                        _load();
                      },
                child: const Text('Trước'),
              ),
              Text('Trang $_page'),
              TextButton(
                onPressed: _busy || _rows.length < _size
                    ? null
                    : () {
                        setState(() => _page++);
                        _load();
                      },
                child: const Text('Sau'),
              ),
            ],
          ),
      ],
    ),
  );
}
