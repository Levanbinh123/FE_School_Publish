import 'dart:typed_data';

import 'package:excel/excel.dart'
    show Excel, CellValue, IntCellValue, TextCellValue;
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';

class StudyLevelScreen extends StatefulWidget {
  const StudyLevelScreen({super.key});
  @override
  State<StudyLevelScreen> createState() => _StudyLevelScreenState();
}

class _StudyLevelScreenState extends State<StudyLevelScreen> {
  final _api = ApiClient.instance;
  final _search = TextEditingController();
  List<SessionItem> _sessions = [];
  Map<String, dynamic>? _data;
  int? _session, _faculty, _major;
  String? _result, _error, _notice;
  String _appliedSearch = '';
  int _page = 1, _size = 25;
  bool _busy = false, _initialized = false;

  static const labels = {
    'up': 'Tăng năm',
    'down': 'Giảm năm',
    'same': 'Giữ nguyên',
    'excluded': 'Không xét',
    'review': 'Cần kiểm tra',
  };
  List<Map<String, dynamic>> _list(dynamic v) => (v as List? ?? [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
  Map<String, dynamic> _map(dynamic v) =>
      Map<String, dynamic>.from(v as Map? ?? {});
  int _num(dynamic v) => (v as num?)?.toInt() ?? 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted)
        setState(() {
          _error = '$e';
          _data = null;
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _initialize() => _run(() async {
    final list =
        (await SchoolApi.instance.sessions())
            .where((s) => s.status == 2)
            .toList()
          ..sort((a, b) {
            final byEnd = b.end.compareTo(a.end);
            return byEnd == 0 ? b.id.compareTo(a.id) : byEnd;
          });
    if (!mounted) return;
    setState(() {
      _sessions = list.take(1).toList();
      _faculty = null;
      _major = null;
      _result = null;
      _page = 1;
      _session = list.isEmpty ? null : list.first.id;
      _data = null;
      _initialized = true;
      _search.clear();
      _appliedSearch = '';
      _notice = null;
    });
    await _fetch();
  });

  Map<String, dynamic> _query(int page, int size) => {
    'page': page,
    'pageSize': size,
    if (_faculty != null) 'facultyId': _faculty,
    if (_major != null) 'majorId': _major,
    if (_result != null) 'result': _result,
    if (_appliedSearch.isNotEmpty) 'search': _appliedSearch,
  };

  Future<Map<String, dynamic>> _getPage(int page, int size) async => _map(
    await _api.get(
      '/api/admin/study-levels/$_session/preview',
      query: _query(page, size),
    ),
  );

  Future<void> _fetch() async {
    if (_session == null) return;
    var data = await _getPage(_page, _size);
    if (!mounted) return;
    final fs = _list(data['faculties']);
    final ms = _list(data['majors']);
    bool reset = false;
    if (_faculty != null && !fs.any((f) => f['facultyId'] == _faculty)) {
      _faculty = null;
      _major = null;
      reset = true;
    }
    if (_major != null &&
        !ms.any(
          (m) =>
              m['majorId'] == _major &&
              (_faculty == null || m['facultyId'] == _faculty),
        )) {
      _major = null;
      reset = true;
    }
    if (reset) {
      _page = 1;
      data = await _getPage(_page, _size);
    }
    if (!mounted) return;
    setState(() {
      _data = data;
      _page = _num(data['page']);
    });
  }

  Future<void> _refresh({bool resetPage = true}) => _run(() async {
    if (resetPage) {
      _page = 1;
      _appliedSearch = _search.text.trim();
    }
    _notice = null;
    await _fetch();
  });

  Future<void> _confirm() async {
    final original = _data;
    if (_busy || original == null || !_canConfirm(original)) return;
    final summary = _map(original['summary']);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xét trình độ'),
        content: Text(
          'Áp dụng cho toàn trường, không chỉ danh sách đang lọc.\n\n'
          'Tăng năm: ${summary['up']} • Giảm năm: ${summary['down']}\n'
          'Giữ nguyên: ${summary['same']}\n'
          'Bỏ qua ${summary['review']} cần kiểm tra và ${summary['excluded']} không xét.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận toàn trường'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await _run(() async {
      final response = _map(
        await _api.post(
          '/api/admin/study-levels/$_session/confirm',
          body: {'previewToken': original['previewToken'], 'confirmAll': true},
        ),
      );
      if (!mounted) return;
      setState(() {
        _notice = '${response['message']}';
        _data = null;
      });
      await _fetch();
    });
  }

  // Load the entire filtered export in one request and verify snapshot consistency.
  Future<void> _export() => _run(() async {
    final origin = _data;
    if (origin == null) return;
    final first = _map(
      await _api.get(
        '/api/admin/study-levels/$_session/preview',
        query: {..._query(1, 100), 'exportAll': true},
      ),
    );
    if (first['previewToken'] != origin['previewToken']) {
      throw StateError('Dữ liệu thay đổi. Hãy tải lại.');
    }
    final rows = _list(first['rows']);
    if (!mounted) return;
    final excel = Excel.createExcel();
    final sheet = excel['SinhVien'];
    List<CellValue> cells(List<Object?> values) => values
        .map<CellValue>(
          (v) =>
              v is int ? IntCellValue(v) : TextCellValue(v?.toString() ?? ''),
        )
        .toList();
    sheet.appendRow(
      cells([
        'ID',
        'Họ tên',
        'Khoa',
        'Ngành',
        'Phiên bản CTĐT',
        'Trình độ cũ',
        'Tích lũy',
        'Trình độ dự kiến',
        'Kết quả',
        'Lý do',
      ]),
    );
    for (final r in rows) {
      sheet.appendRow(
        cells([
          r['studentId'],
          r['name'],
          r['facultyName'],
          r['majorName'],
          r['curriculumVersion'],
          r['currentLevel'],
          r['credits'],
          r['proposedLevel'],
          labels[r['result']],
          r['reason'],
        ]),
      );
    }
    for (final kind in ['faculties', 'majors']) {
      final report = excel[kind == 'faculties' ? 'TheoKhoa' : 'TheoNganh'];
      report.appendRow(
        cells([
          'Khoa',
          'Ngành',
          'Tổng',
          'Tăng',
          'Giảm',
          'Giữ nguyên',
          'Không xét',
          'Cần kiểm tra',
        ]),
      );
      for (final g in _list(first[kind])) {
        final s = _map(g['summary']);
        report.appendRow(
          cells([
            kind == 'faculties' ? g['name'] : g['facultyName'],
            kind == 'majors' ? g['name'] : '',
            s['total'],
            s['up'],
            s['down'],
            s['same'],
            s['excluded'],
            s['review'],
          ]),
        );
      }
    }
    final bytes = excel.encode();
    if (bytes == null) throw StateError('Không tạo được Excel.');
    await FileSaver.instance.saveFile(
      name: 'XetTrinhDo_HK_$_session',
      bytes: Uint8List.fromList(bytes),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  });

  bool _canConfirm(Map<String, dynamic> data) {
    final summary = _map(data['summary']);
    final total = _num(summary['total']);
    final review = _num(summary['review']);
    final changed = _num(summary['up']) + _num(summary['down']);
    final eligible = changed + _num(summary['same']);
    // A fully excluded batch can still be completed. An all-review batch cannot.
    if (total == 0) return false;
    if (eligible == 0 && review > 0 && data['isPromoted'] != true) return false;
    return data['isPromoted'] != true || changed > 0 || review > 0;
  }

  String _date(dynamic value, {bool time = false}) {
    final parsed = value is DateTime ? value : DateTime.tryParse('$value');
    if (parsed == null) return '—';
    final d = parsed.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final date = '${two(d.day)}/${two(d.month)}/${d.year}';
    return time ? '$date • ${two(d.hour)}:${two(d.minute)}' : date;
  }

  static const _ink = Color(0xFF242424);
  static const _muted = Color(0xFF666666);
  static const _line = Color(0xFFE4E4E4);

  Color _resultColor(String? result) => switch (result) {
    'up' => const Color(0xFF25623D),
    'down' => const Color(0xFF9A4D12),
    'review' => const Color(0xFFA04E00),
    _ => _muted,
  };

  Widget _panel({required Widget child, EdgeInsetsGeometry? padding}) =>
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(10),
        ),
        padding: padding,
        child: child,
      );

  Widget _dropdown<T>(
    String label,
    T value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> onChanged,
  ) => DropdownButtonFormField<T>(
    key: ValueKey('$label:$value'),
    value: value,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      isDense: true,
    ),
    items: items,
    onChanged: _busy ? null : onChanged,
  );

  Widget _filters(Map<String, dynamic> data) {
    final faculties = _list(data['faculties']);
    final majors = _list(data['majors']);
    final active = _faculty != null || _major != null;
    return _panel(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final wide = width >= 540;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: wide ? width - 210 : width,
                    child: TextField(
                      controller: _search,
                      enabled: !_busy,
                      maxLength: 100,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _refresh(),
                      decoration: InputDecoration(
                        labelText: 'Tìm tên hoặc ID sinh viên',
                        counterText: '',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: IconButton(
                          tooltip: 'Tìm kiếm',
                          onPressed: _busy ? null : () => _refresh(),
                          icon: const Icon(Icons.arrow_forward),
                        ),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: wide ? 200 : width,
                    child: _dropdown<String>(
                      'Kết quả',
                      _result ?? '',
                      [
                        const DropdownMenuItem(value: '', child: Text('Tất cả kết quả')),
                        for (final e in labels.entries)
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ],
                      (value) {
                        setState(() => _result = value == null || value.isEmpty ? null : value);
                        _refresh();
                      },
                    ),
                  ),
                ],
              );
            },
          ),
          ExpansionTile(
            key: const PageStorageKey('study-level-advanced-filters'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 4),
            dense: true,
            initiallyExpanded: active,
            title: Text(active ? 'Lọc khoa / ngành (đang áp dụng)' : 'Lọc khoa / ngành'),
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth >= 540
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: width,
                        child: _dropdown<int>(
                          'Khoa',
                          _faculty ?? -1,
                          [
                            const DropdownMenuItem(value: -1, child: Text('Tất cả khoa')),
                            for (final f in faculties)
                              DropdownMenuItem(
                                value: _num(f['facultyId']),
                                child: Text('${f['name']}', overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          (value) {
                            setState(() {
                              _faculty = value == -1 ? null : value;
                              _major = null;
                            });
                            _refresh();
                          },
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _dropdown<int>(
                          'Ngành',
                          _major ?? -1,
                          [
                            const DropdownMenuItem(value: -1, child: Text('Tất cả ngành')),
                            for (final m in majors.where((m) => _faculty == null || m['facultyId'] == _faculty))
                              DropdownMenuItem(
                                value: _num(m['majorId']),
                                child: Text('${m['name']}', overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          (value) {
                            setState(() => _major = value == -1 ? null : value);
                            _refresh();
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          if (active || _result != null || _appliedSearch.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() {
                          _faculty = null;
                          _major = null;
                          _result = null;
                          _search.clear();
                        });
                        _refresh();
                      },
                icon: const Icon(Icons.clear, size: 16),
                label: const Text('Bỏ bộ lọc'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showDetails(Map<String, dynamic> row) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('${row['name']}'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in <String, Object?>{
                'ID sinh viên': row['studentId'],
                'Khoa': row['facultyName'],
                'Ngành': row['majorName'],
                'Chương trình đào tạo': row['curriculumVersion'],
                'Thời gian đào tạo': '${row['duration'] ?? '—'} năm',
                'Tín chỉ tích lũy': '${row['credits']}/${row['requiredCredits']}',
                'Năm hiện tại': row['currentLevel'],
                'Năm dự kiến': row['proposedLevel'],
                'Kết quả': labels[row['result']],
                'Lý do': row['reason'],
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.key, style: const TextStyle(fontSize: 12, color: _muted)),
                      const SizedBox(height: 3),
                      Text('${entry.value ?? '—'}'),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
      ],
    ),
  );

  Widget _studentName(Map<String, dynamic> row) => InkWell(
    onTap: () => _showDetails(row),
    borderRadius: BorderRadius.circular(4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${row['name']}',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ),
        const SizedBox(height: 3),
        Text('ID: ${row['studentId']}', style: const TextStyle(fontSize: 12, color: _muted)),
        if ((row['majorName'] ?? '').toString().isNotEmpty)
          Text('${row['majorName']}', style: const TextStyle(fontSize: 12, color: _muted)),
      ],
    ),
  );

  Widget _yearChange(Map<String, dynamic> row) => Text(
    '${row['currentLevel']}  →  ${row['proposedLevel'] ?? '—'}',
    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
  );

  Widget _resultCell(Map<String, dynamic> row) {
    final result = row['result'] as String?;
    final reason = (row['reason'] ?? '').toString();
    final color = _resultColor(result);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withAlpha(16),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            labels[result] ?? '—',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ),
        if ((result == 'review' || result == 'excluded') && reason.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(reason, style: const TextStyle(fontSize: 12, color: _muted)),
        ],
      ],
    );
  }

  Widget _cell(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    child: child,
  );

  Widget _results(List<Map<String, dynamic>> rows) => _panel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        if (rows.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: Text('Không có sinh viên phù hợp.')),
          );
        }
        if (constraints.maxWidth < 690) {
          return Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: _line),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _studentName(rows[i]),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 20,
                        runSpacing: 8,
                        children: [
                          Text('Tín chỉ: ${rows[i]['credits']}/${rows[i]['requiredCredits']}'),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Năm: '),
                              _yearChange(rows[i]),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _resultCell(rows[i]),
                    ],
                  ),
                ),
              ],
            ],
          );
        }
        return Table(
          columnWidths: const {
            0: FlexColumnWidth(2.6),
            1: FlexColumnWidth(1),
            2: FlexColumnWidth(1.25),
            3: FlexColumnWidth(2.35),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: const TableBorder(horizontalInside: BorderSide(color: _line)),
          children: [
            TableRow(
              decoration: const BoxDecoration(
                color: Color(0xFFF4F4F4),
                borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
              ),
              children: [
                for (final label in ['Sinh viên', 'Tín chỉ', 'Năm cũ → mới', 'Kết quả'])
                  _cell(Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
              ],
            ),
            for (final row in rows)
              TableRow(
                children: [
                  _cell(_studentName(row)),
                  _cell(Text('${row['credits']}/${row['requiredCredits']}', style: const TextStyle(fontWeight: FontWeight.w600))),
                  _cell(_yearChange(row)),
                  _cell(_resultCell(row)),
                ],
              ),
          ],
        );
      },
    ),
  );

  Widget _pagination(Map<String, dynamic> data) {
    final pages = _num(data['pages']);
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${data['total']} sinh viên', style: const TextStyle(color: _muted)),
        IconButton(
          tooltip: 'Trang trước',
          onPressed: _busy || _page <= 1
              ? null
              : () {
                  _page--;
                  _refresh(resetPage: false);
                },
          icon: const Icon(Icons.chevron_left),
        ),
        Text('Trang $_page / $pages'),
        IconButton(
          tooltip: 'Trang sau',
          onPressed: _busy || _page >= pages
              ? null
              : () {
                  _page++;
                  _refresh(resetPage: false);
                },
          icon: const Icon(Icons.chevron_right),
        ),
        DropdownButton<int>(
          value: _size,
          items: [
            for (final size in [25, 50, 100])
              DropdownMenuItem(value: size, child: Text('$size dòng/trang')),
          ],
          onChanged: _busy
              ? null
              : (value) {
                  if (value == null) return;
                  setState(() => _size = value);
                  _refresh();
                },
        ),
      ],
    );
  }

  Widget _message(String message, {required bool error}) => _panel(
    padding: const EdgeInsets.all(12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            color: error ? const Color(0xFFAC2929) : const Color(0xFF25623D)),
        const SizedBox(width: 10),
        Expanded(child: SelectableText(message)),
      ],
    ),
  );

  Widget _footer(Map<String, dynamic> data) {
    final stats = _map(data['summary']);
    final changed = _num(stats['up']) + _num(stats['down']);
    final review = _num(stats['review']);
    final canConfirm = _canConfirm(data);
    final done = data['isPromoted'] == true && changed == 0 && review == 0;
    final message = done
        ? 'Đã hoàn tất xét trình độ'
        : _num(stats['total']) == 0
        ? 'Không có sinh viên để xét.'
        : !canConfirm
        ? 'Cần kiểm tra dữ liệu trước khi xác nhận.'
        : '$changed sinh viên thay đổi năm học • Áp dụng toàn trường';
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: _line))),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final text = Text(message, style: const TextStyle(fontSize: 13, color: _muted));
              final action = FilledButton.icon(
                onPressed: _busy || !canConfirm ? null : _confirm,
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Xác nhận xét trình độ'),
              );
              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [text, const SizedBox(height: 6), action],
                );
              }
              return Row(children: [Expanded(child: text), const SizedBox(width: 12), action]);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final session = _sessions.isEmpty ? null : _sessions.first;
    return Column(
      children: [
        if (_busy) const LinearProgressIndicator(minHeight: 3),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text('Xét trình độ', style: Theme.of(context).textTheme.headlineSmall),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _initialize,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Làm mới'),
                      ),
                      if (data != null)
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _export,
                          icon: const Icon(Icons.download, size: 18),
                          label: const Text('Excel'),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (session != null)
                _panel(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${session.name} • ${session.academicYear}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('Kết thúc: ${_date(session.end)}', style: const TextStyle(color: _muted, fontSize: 13)),
                        ],
                      ),
                      if (data != null)
                        Text(
                          data['isPromoted'] == true
                              ? 'Đã xét: ${_date(data['promotedAt'], time: true)}'
                              : 'Chưa hoàn tất xét',
                          style: TextStyle(
                            color: data['isPromoted'] == true ? _resultColor('up') : _muted,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
              if (_notice != null) ...[
                const SizedBox(height: 10),
                _message(_notice!, error: false),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                _message(_error!, error: true),
              ],
              if (!_busy && _initialized && _sessions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: Text('Chưa có học kỳ đã hoàn thành.')),
                ),
              if (data != null) ...[
                const SizedBox(height: 12),
                _filters(data),
                const SizedBox(height: 12),
                const Text('Danh sách sinh viên', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                _results(_list(data['rows'])),
                _pagination(data),
              ] else if (_busy && !_initialized)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: Text('Đang tải dữ liệu...')),
                ),
            ],
          ),
        ),
        if (data != null) _footer(data),
      ],
    );
  }
}
