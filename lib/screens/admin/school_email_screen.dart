import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../widgets/common.dart';

/// Admin-only delivery log. Provider acceptance is not a delivery receipt.
class SchoolEmailScreen extends StatefulWidget {
  final int? classSessionId;
  final String? eventType;
  const SchoolEmailScreen({super.key, this.classSessionId, this.eventType});

  @override
  State<SchoolEmailScreen> createState() => _SchoolEmailScreenState();
}

class _SchoolEmailScreenState extends State<SchoolEmailScreen> {
  static const _base = '/api/admin/school-email';
  Map<String, dynamic>? _data;
  String? _error;
  bool _busy = false;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? retryId}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? retryError;
    if (retryId != null) {
      try {
        await ApiClient.instance.post('$_base/$retryId/retry');
        if (mounted) showSnack(context, 'Đã đưa email vào hàng đợi gửi lại.');
      } catch (e) {
        retryError = '$e';
      }
    }
    try {
      final query = Uri(queryParameters: {
        'page': '$_page',
        if (widget.classSessionId != null)
          'classSessionId': '${widget.classSessionId}',
        if (widget.eventType != null) 'eventType': widget.eventType!,
      }).query;
      final response = await ApiClient.instance.get('$_base?$query');
      if (mounted) {
        setState(() {
          _data = Map<String, dynamic>.from(response as Map);
          _error = retryError;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _data = null;
          _error = retryError == null ? '$e' : '$retryError\n$e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _label(String status) => switch (status) {
    'Pending' => 'Chờ gửi',
    'Sending' => 'Đang gửi',
    'Sent' => 'Đã tiếp nhận gửi',
    'Failed' => 'Gửi thất bại',
    'MissingEmail' => 'Thiếu email',
    'Unknown' => 'Cần kiểm tra',
    _ => status,
  };

  Color _color(String status) => switch (status) {
    'Sent' => Colors.green.shade800,
    'Failed' || 'MissingEmail' => Colors.red.shade700,
    'Unknown' => Colors.orange.shade800,
    _ => Colors.grey.shade700,
  };

  String _time(dynamic value) {
    if (value == null) return '—';
    // The database stores UTC datetime(6); MySQL may return it without a Z suffix.
    final raw = '$value';
    final parsed = DateTime.tryParse(raw.endsWith('Z') ||
            RegExp(r'[+-]\d\d:\d\d$').hasMatch(raw) ? raw : '${raw}Z');
    return parsed == null ? '—' : fmtDateTime(parsed.toLocal());
  }

  Widget _item(Map<String, dynamic> row) {
    final status = '${row['status']}';
    final retryable = status == 'Failed' || status == 'MissingEmail';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${row['recipientName'] ?? '—'}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                StatusChip(_label(status), _color(status)),
              ],
            ),
            const SizedBox(height: 6),
            Text('${row['recipientKind'] == 'Teacher' ? 'Giảng viên' : 'Sinh viên'} '
                '#${row['recipientId']} · ${row['recipientEmail'] ?? 'Chưa có email hợp lệ'}'),
            const SizedBox(height: 4),
            Text('${row['subject'] ?? ''}'),
            Text('Tạo: ${_time(row['createdAtUtc'])} · Lượt gửi: ${row['attempts'] ?? 0}'),
            if (row['sentAtUtc'] != null)
              Text('Nhà cung cấp tiếp nhận: ${_time(row['sentAtUtc'])}'),
            if (row['providerId'] != null)
              SelectableText('Mã email: ${row['providerId']}'),
            if (row['error'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${row['error']}', style: TextStyle(color: _color(status))),
              ),
            if (retryable)
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: _busy || _data?['configured'] != true
                      ? null
                      : () => _load(retryId: '${row['id']}'),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Gửi lại'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final counts = <String, int>{
      for (final c in (data?['counts'] as List? ?? []))
        '${c['status']}': (c['count'] as num).toInt()
    };
    final rows = (data?['rows'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final cancellation = data?['cancellation'] as Map?;
    final total = (data?['total'] as num?)?.toInt() ?? 0;
    final pageSize = (data?['pageSize'] as num?)?.toInt() ?? 50;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.classSessionId == null
            ? 'Email xác nhận hoàn tiền'
            : 'Thông báo hủy lớp #${widget.classSessionId}'),
        actions: [
          IconButton(tooltip: 'Làm mới', onPressed: _busy ? null : () => _load(),
              icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              if (data != null) ...[
                if (cancellation != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Thông tin hủy lớp', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('Lý do: ${cancellation['cancellationReason'] ?? 'Không có (dữ liệu cũ)'}'),
                          Text('Người hủy: ${cancellation['cancelledByName'] ?? '—'}'),
                          Text('Thời điểm: ${_time(cancellation['cancelledAtUtc'])}'),
                        ],
                      ),
                    ),
                  ),
                if (data['configured'] != true)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('Chưa cấu hình dịch vụ email. Thông báo được lưu, chưa gửi ra ngoài.'),
                    ),
                  ),
                const SizedBox(height: 12),
                Text('Tổng cộng $total thông báo', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final s in ['Pending', 'Sending', 'Sent', 'Failed', 'MissingEmail', 'Unknown'])
                      Chip(label: Text('${_label(s)}: ${counts[s] ?? 0}')),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Đã tiếp nhận gửi chỉ xác nhận nhà cung cấp đã nhận yêu cầu; không xác nhận người nhận đã đọc email. Nếu kết quả không rõ, kiểm tra nhật ký nhà cung cấp để tránh gửi trùng.'),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('Không có thông báo email.', textAlign: TextAlign.center),
                  ),
                for (final row in rows) _item(row),
                if (total > pageSize)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Trang trước',
                        onPressed: _busy || _page <= 1 ? null : () {
                          setState(() => _page--);
                          _load();
                        },
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text('Trang $_page / ${(total / pageSize).ceil()}'),
                      IconButton(
                        tooltip: 'Trang sau',
                        onPressed: _busy || _page * pageSize >= total ? null : () {
                          setState(() => _page++);
                          _load();
                        },
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
