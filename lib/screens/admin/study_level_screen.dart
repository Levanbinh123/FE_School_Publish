import 'dart:typed_data';

import 'package:excel/excel.dart';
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
  bool _busy = false, _ack = false, _initialized = false;

  static const labels = {
    'up': 'Tăng trình độ',
    'down': 'Giảm trình độ',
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
      _ack = false;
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
      _initialized = true;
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
    if (_busy || !_ack || original == null) return;
    final summary = _map(original['summary']);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận toàn bộ danh sách hợp lệ'),
        content: Text(
          'Áp dụng toàn trường, không giới hạn bộ lọc hoặc trang hiện tại.\n'
          'Tăng: ${summary['up']} • Giảm: ${summary['down']}\n'
          'Bỏ qua ${summary['review']} trường hợp cần kiểm tra và ${summary['excluded']} trường hợp không xét.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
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

  Widget _dropdown<T>(
    String label,
    T? value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> onChanged,
  ) => SizedBox(
    width: 240,
    child: DropdownButtonFormField<T>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: items,
      onChanged: _busy ? null : onChanged,
    ),
  );

  Widget _report(
    String title,
    List<Map<String, dynamic>> groups, {
    required bool faculty,
  }) => ExpansionTile(
    title: Text(title),
    initiallyExpanded: faculty,
    children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Tên')),
            DataColumn(label: Text('Tổng')),
            DataColumn(label: Text('Tăng')),
            DataColumn(label: Text('Giảm')),
            DataColumn(label: Text('Giữ')),
            DataColumn(label: Text('Không xét')),
            DataColumn(label: Text('Kiểm tra')),
          ],
          rows: groups.map((g) {
            final s = _map(g['summary']);
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    faculty
                        ? '${g['name']}'
                        : '${g['facultyName']} / ${g['name']}',
                  ),
                  onTap: _busy
                      ? null
                      : () {
                          setState(() {
                            _faculty = _num(g['facultyId']);
                            _major = faculty ? null : _num(g['majorId']);
                          });
                          _refresh();
                        },
                ),
                for (final key in [
                  'total',
                  'up',
                  'down',
                  'same',
                  'excluded',
                  'review',
                ])
                  DataCell(Text('${s[key]}')),
              ],
            );
          }).toList(),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final summary = _map(data?['summary']);
    final faculties = _list(data?['faculties']);
    final majors = _list(data?['majors']);
    final rows = _list(data?['rows']);
    final pages = _num(data?['pages']);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Xét trình độ năm đào tạo',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 6),
        const Text(
          'Tính theo tín chỉ tích lũy đến học kỳ đã hoàn thành mới nhất. Xác nhận cập nhật toàn trường, không phụ thuộc bộ lọc.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _dropdown<int>(
              'Học kỳ',
              _session,
              [
                for (final s in _sessions)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      '${s.name} • ${s.academicYear}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              (v) {
                setState(() {
                  _session = v;
                  _faculty = null;
                  _major = null;
                  _result = null;
                  _data = null;
                });
                _refresh();
              },
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _initialize,
              icon: const Icon(Icons.refresh),
              label: const Text('Tải lại'),
            ),
            if (data != null)
              OutlinedButton.icon(
                onPressed: _busy ? null : _export,
                icon: const Icon(Icons.download),
                label: const Text('Xuất Excel'),
              ),
          ],
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: LinearProgressIndicator(),
          ),
        if (_notice != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(_notice!)),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        if (!_busy && _initialized && _sessions.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Chưa có học kỳ đã hoàn thành.'),
          ),
        if (data != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in {
                'total': 'Tổng sinh viên',
                ...labels,
              }.entries)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.value),
                        Text(
                          '${summary[entry.key] ?? 0}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Text(
            data['isPromoted'] == true
                ? 'Đã hoàn tất xét • ${data['promotedAt'] ?? ''}'
                : 'Chưa hoàn tất xét hoặc còn trường hợp cần kiểm tra',
          ),
          Card(
            child: Column(
              children: [
                _report(
                  'Thống kê theo khoa (toàn trường)',
                  faculties,
                  faculty: true,
                ),
                _report(
                  'Thống kê theo ngành (toàn trường)',
                  majors,
                  faculty: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _dropdown<int>(
                'Khoa',
                _faculty,
                [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Tất cả khoa'),
                  ),
                  for (final f in faculties)
                    DropdownMenuItem(
                      value: _num(f['facultyId']),
                      child: Text(
                        '${f['name']}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                (v) {
                  setState(() {
                    _faculty = v;
                    _major = null;
                  });
                  _refresh();
                },
              ),
              _dropdown<int>(
                'Ngành',
                _major,
                [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Tất cả ngành'),
                  ),
                  for (final m in majors.where(
                    (m) => _faculty == null || m['facultyId'] == _faculty,
                  ))
                    DropdownMenuItem(
                      value: _num(m['majorId']),
                      child: Text(
                        '${m['name']}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                (v) {
                  setState(() => _major = v);
                  _refresh();
                },
              ),
              _dropdown<String>(
                'Kết quả',
                _result,
                [
                  const DropdownMenuItem(value: null, child: Text('Tất cả')),
                  for (final e in labels.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                (v) {
                  setState(() => _result = v);
                  _refresh();
                },
              ),
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _search,
                  enabled: !_busy,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Tên hoặc ID sinh viên',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() => _ack = false),
                  onSubmitted: (_) => _refresh(),
                ),
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _refresh(),
                child: const Text('Tìm'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Kết quả lọc: ${data['total']} sinh viên'),
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('ID')),
                  DataColumn(label: Text('Họ tên')),
                  DataColumn(label: Text('Khoa/ngành')),
                  DataColumn(label: Text('CTĐT')),
                  DataColumn(label: Text('Năm cũ')),
                  DataColumn(label: Text('TC tích lũy')),
                  DataColumn(label: Text('Năm mới')),
                  DataColumn(label: Text('Kết quả')),
                  DataColumn(label: Text('Lý do')),
                ],
                rows: rows
                    .map(
                      (r) => DataRow(
                        cells: [
                          DataCell(Text('${r['studentId']}')),
                          DataCell(Text('${r['name']}')),
                          DataCell(
                            Text('${r['facultyName']} / ${r['majorName']}'),
                          ),
                          DataCell(Text('${r['curriculumVersion']}')),
                          DataCell(Text('${r['currentLevel']}')),
                          DataCell(
                            Text('${r['credits']}/${r['requiredCredits']}'),
                          ),
                          DataCell(Text('${r['proposedLevel'] ?? '—'}')),
                          DataCell(Text(labels[r['result']] ?? '—')),
                          DataCell(Text('${r['reason']}')),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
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
                    DropdownMenuItem(
                      value: size,
                      child: Text('$size dòng/trang'),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _size = v);
                          _refresh();
                        }
                      },
              ),
            ],
          ),
          const Divider(),
          CheckboxListTile(
            value: _ack,
            onChanged: _busy ? null : (v) => setState(() => _ack = v == true),
            title: const Text(
              'Đã kiểm tra và đồng ý cập nhật tất cả trường hợp hợp lệ trên toàn trường.',
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _busy || !_ack || _num(summary['total']) == 0
                  ? null
                  : _confirm,
              icon: const Icon(Icons.check),
              label: const Text('Xác nhận hàng loạt'),
            ),
          ),
        ],
      ],
    );
  }
}
