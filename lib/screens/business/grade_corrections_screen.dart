import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';

class GradeCorrectionsScreen extends StatefulWidget {
  final bool isAdmin;
  const GradeCorrectionsScreen({super.key, required this.isAdmin});

  @override
  State<GradeCorrectionsScreen> createState() => _GradeCorrectionsScreenState();
}

class _GradeCorrectionsScreenState extends State<GradeCorrectionsScreen> {
  bool _history = false, _busy = false;
  int _page = 1;
  static const _size = 30;
  String? _error;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _history = !widget.isAdmin;
    _load();
  }

  Future<void> _fetch() async {
    final path = _history ? '/api/grade-corrections/history?page=$_page&pageSize=$_size' : '/api/grade-corrections/pending';
    final response = unwrapData(await ApiClient.instance.get(path));
    if (response is! List) throw const FormatException('Danh sách yêu cầu không hợp lệ.');
    if (mounted) setState(() => _rows = asList(response));
  }

  Future<void> _load() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; _rows = []; });
    try { await _fetch(); }
    catch (e) { if (mounted) setState(() => _error = '$e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _decide(Map<String, dynamic> r, bool approve) async {
    if (_busy || !widget.isAdmin || r['status'] != 'Pending') return;
    final values = await showFormSheet(context,
      title: approve ? 'Duyệt yêu cầu sửa điểm' : 'Từ chối yêu cầu sửa điểm',
      note: approve ? 'Điểm sẽ được tính lại theo cấu hình lớp sau khi duyệt thành công.' : null,
      submitText: approve ? 'Duyệt' : 'Từ chối',
      fields: const [FieldSpec('reason', 'Lý do', maxLines: 3)],
      validate: (v) => (v['reason'] as String).length > 1000 ? 'Lý do tối đa 1000 ký tự.' : null,
    );
    if (values == null || !mounted) return;
    setState(() { _busy = true; _error = null; });
    try {
      await ApiClient.instance.post('/api/grade-corrections/${r['id']}/${approve ? "approve" : "reject"}', body: {'reason': values['reason']});
      if (!mounted) return;
      showSnack(context, approve ? 'Đã duyệt sửa điểm.' : 'Đã từ chối.');
      // Remove old data immediately; a failed refresh must not expose stale actions.
      setState(() => _rows = []);
      await _fetch();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _score(dynamic v) => v is num ? v.toStringAsFixed(2) : '—';
  String _date(dynamic value) {
    final parsed = DateTime.tryParse('$value');
    return parsed == null ? '—' : fmtDateTime(parsed.toLocal());
  }
  String _status(dynamic s) => switch (s) {
    'Pending' => 'Chờ duyệt',
    'Approved' => 'Đã duyệt',
    'Rejected' => 'Đã từ chối',
    _ => 'Không rõ',
  };

  Widget _request(Map<String, dynamic> r) {
    final name = r['studentName'] ?? 'Bản ghi điểm #${r['studentScoreId']}';
    final cls = r['subjectName'] == null ? 'Lớp học phần #${r['classSessionId']}' : '${r['subjectName']} • ${r['className'] ?? ""}';
    return Card(child: ExpansionTile(
      title: Text('$name'),
      subtitle: Text('$cls • ${_status(r['status'])}'),
      leading: Icon(r['status'] == 'Approved' ? Icons.check_circle_outline : r['status'] == 'Rejected' ? Icons.cancel_outlined : Icons.pending_outlined),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        if (r['studentId'] != null) Align(alignment: Alignment.centerLeft, child: Text('Sinh viên #${r['studentId']}')),
        if (r['requesterName'] != null) Align(alignment: Alignment.centerLeft, child: Text('Giáo viên: ${r['requesterName']}')),
        Align(alignment: Alignment.centerLeft, child: Text('Gửi lúc: ${_date(r['createdAt'])}')),
        Align(alignment: Alignment.centerLeft, child: Text('Lý do: ${r['reason'] ?? "—"}')),
        const SizedBox(height: 8),
        Table(
          columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(), 2: FlexColumnWidth()},
          border: TableBorder(horizontalInside: BorderSide(color: Colors.black12)),
          children: [
            const TableRow(children: [
              Padding(padding: EdgeInsets.all(6), child: Text('Thành phần', style: TextStyle(fontWeight: FontWeight.bold))),
              Padding(padding: EdgeInsets.all(6), child: Text('Cũ', style: TextStyle(fontWeight: FontWeight.bold))),
              Padding(padding: EdgeInsets.all(6), child: Text('Đề xuất', style: TextStyle(fontWeight: FontWeight.bold))),
            ]),
            for (final e in const {'Điểm danh':'Attendance', 'Bài tập':'Quiz', 'Giữa kỳ':'Midterm', 'Cuối kỳ':'Final'}.entries)
              TableRow(children: [
                Padding(padding: const EdgeInsets.all(6), child: Text(e.key)),
                Padding(padding: const EdgeInsets.all(6), child: Text(_score(r['old${e.value}']))),
                Padding(padding: const EdgeInsets.all(6), child: Text(_score(r['proposed${e.value}']))),
              ]),
          ],
        ),
        const Divider(),
        Align(alignment: Alignment.centerLeft, child: Text('Điểm tổng kết cũ: ${_score(r['oldTotal'])}')),
        if (r['approvedTotal'] != null) Align(alignment: Alignment.centerLeft, child: Text('Điểm sau duyệt: ${_score(r['approvedTotal'])}')),
        if (r['reviewedAt'] != null) Align(alignment: Alignment.centerLeft, child: Text('Ngày xử lý: ${_date(r['reviewedAt'])}')),
        if (r['reviewReason'] != null) Align(alignment: Alignment.centerLeft, child: Text('Lý do xử lý: ${r['reviewReason']}')),
        if (widget.isAdmin && r['status'] == 'Pending')
          Wrap(spacing: 8, children: [
            FilledButton(onPressed: _busy ? null : () => _decide(r, true), child: const Text('Duyệt')),
            OutlinedButton(onPressed: _busy ? null : () => _decide(r, false), child: const Text('Từ chối')),
          ]),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Yêu cầu sửa điểm'), actions: [
      IconButton(tooltip: 'Làm mới', onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
    ]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      if (widget.isAdmin) SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('Chờ duyệt'), icon: Icon(Icons.pending_outlined)),
          ButtonSegment(value: true, label: Text('Lịch sử'), icon: Icon(Icons.history)),
        ],
        selected: {_history},
        onSelectionChanged: _busy ? null : (values) {
          setState(() { _history = values.first; _page = 1; }); _load();
        },
      ) else const Text('Lịch sử yêu cầu của bạn. Gửi yêu cầu mới từ bảng điểm của lớp học phần.'),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (!_busy && _rows.isEmpty && _error == null) const Padding(padding: EdgeInsets.all(20), child: Text('Không có yêu cầu.')),
      if (!_history && _rows.length == 100) const Text('Hiển thị tối đa 100 yêu cầu chờ duyệt.'),
      for (final r in _rows) _request(r),
      if (_history) Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        TextButton(onPressed: _busy || _page <= 1 ? null : () { setState(() => _page--); _load(); }, child: const Text('Trước')),
        Text('Trang $_page'),
        TextButton(onPressed: _busy || _rows.length < _size ? null : () { setState(() => _page++); _load(); }, child: const Text('Sau')),
      ]),
    ]),
  );
}
