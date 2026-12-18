import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/models.dart';
import '../core/school_api.dart';
import '../widgets/common.dart';
import '../widgets/form_sheet.dart';
import 'business/graduation_policy_screen.dart';
import 'business/student_select_screen.dart';

class CurriculumScreen extends StatefulWidget {
  const CurriculumScreen({super.key});
  @override
  State<CurriculumScreen> createState() => _CurriculumScreenState();
}

class _CurriculumScreenState extends State<CurriculumScreen> {
  static const _base = '/api/admin/curricula';
  final _api = ApiClient.instance;
  List<Map<String, dynamic>> _rows = [];
  List<MajorItem> _majors = [];
  List<SubjectItem> _subjects = [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run(_load);
  }

  Future<void> _load() async {
    final data = unwrapData(await _api.get(_base));
    if (data is! List) throw const FormatException('Danh sách chương trình không hợp lệ.');
    final majors = await SchoolApi.instance.majors();
    final subjects = await SchoolApi.instance.subjects();
    if (mounted) setState(() { _rows = asList(data); _majors = majors; _subjects = subjects; });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (!mounted || _busy) return;
    setState(() { _busy = true; _error = null; });
    try { await action(); }
    catch (e) { if (mounted) setState(() => _error = '$e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  String _majorName(dynamic id) {
    for (final m in _majors) { if (m.id == id) return m.name; }
    return 'Ngành #$id';
  }

  String _subjectName(dynamic id) {
    for (final s in _subjects) { if (s.id == id) return s.name; }
    return 'Môn #$id';
  }

  Future<void> _save(Future<dynamic> Function() action) => _run(() async {
    await action();
    if (!mounted) return;
    showSnack(context, 'Đã cập nhật chương trình.');
    // Avoid showing obsolete edit controls if the following refresh fails.
    setState(() => _rows = []);
    await _load();
  });

  Future<void> _create() async {
    final v = await showFormSheet(context,
      title: 'Tạo phiên bản chương trình',
      note: 'Chương trình sao chép danh mục môn và chính sách tốt nghiệp gốc của ngành. Hãy cấu hình chính sách và phân loại tất cả môn trước.',
      fields: [
        FieldSpec('major', 'Ngành đào tạo', kind: FieldKind.dropdown,
          options: [for (final m in _majors) Opt(m.id, m.name)]),
        const FieldSpec('version', 'Tên phiên bản / khóa tuyển sinh', hint: 'VD: K2026'),
      ],
      validate: (v) => (v['version'] as String).length > 80 ? 'Tên phiên bản tối đa 80 ký tự.' : null,
    );
    if (v == null || !mounted) return;
    await _save(() => _api.post(_base, body: {'majorId': v['major'], 'version': v['version']}));
  }

  Future<void> _policy(Map<String, dynamic> c) async {
    final v = await showFormSheet(context,
      title: 'Chính sách của phiên bản',
      fields: [
        FieldSpec('credits', 'Tín chỉ yêu cầu', kind: FieldKind.integer, initial: c['requiredCredits'], min: 1),
        FieldSpec('gpa', 'GPA tối thiểu (hệ 4)', kind: FieldKind.decimal, initial: c['minimumGraduationGpa'], min: 0, max: 4),
      ],
    );
    if (v == null || !mounted) return;
    await _save(() => _api.put('$_base/${c['id']}/policy', body: {'requiredCredits': v['credits'], 'minimumGraduationGpa': v['gpa']}));
  }

  Future<void> _subject(Map<String, dynamic> c, [Map<String, dynamic>? item]) async {
    final existing = asList(c['subjects']).map((s) => s['subjectId']).toSet();
    final choices = _subjects.where((s) => item == null ? !existing.contains(s.id) : s.id == item['subjectId']).toList();
    if (choices.isEmpty) {
      showSnack(context, 'Không còn môn học phù hợp để thêm.', error: true);
      return;
    }
    final v = await showFormSheet(context,
      title: item == null ? 'Thêm môn vào chương trình' : 'Sửa môn trong chương trình',
      fields: [
        FieldSpec('subject', 'Môn học', kind: FieldKind.dropdown, initial: item?['subjectId'],
          enabled: item == null, options: [for (final s in choices) Opt(s.id, '${s.name} (${s.credits} TC)')]),
        FieldSpec('year', 'Năm đào tạo', kind: FieldKind.integer, initial: item?['yearLevel'] ?? 1, min: 1),
        FieldSpec('required', 'Loại môn', kind: FieldKind.dropdown, initial: item?['isRequired'] ?? true,
          options: const [Opt(true, 'Bắt buộc'), Opt(false, 'Tự chọn')]),
      ],
    );
    if (v == null || !mounted) return;
    await _save(() => _api.put('$_base/${c['id']}/subjects/${v['subject']}', body: {'yearLevel': v['year'], 'isRequired': v['required']}));
  }

  Future<void> _confirm(String title, String message, Future<dynamic> Function() action) async {
    final ok = await confirmDialog(context, title, message, okText: 'Xác nhận');
    if (ok && mounted) await _save(action);
  }

  Future<void> _assign(Map<String, dynamic> c) async {
    final student = await Navigator.push<StudentRow>(context, MaterialPageRoute(
      builder: (_) => StudentSelectScreen(majorId: (c['majorId'] as num).toInt(), onlyUnassigned: true),
    ));
    if (student == null || !mounted) return;
    await _confirm(
      'Gán chương trình đào tạo',
      'Gán ${student.fullName} vào phiên bản ${c['version']}? Chỉ sinh viên chưa có lịch sử đăng ký và chưa được gán chương trình mới đủ điều kiện. Không thể đổi lại qua chức năng này.',
      () => _api.put('$_base/${c['id']}/students/${student.id}'),
    );
  }

  Widget _card(Map<String, dynamic> c) {
    final list = asList(c['subjects']);
    final total = list.fold<int>(0, (sum, m) => sum + ((m['credits'] as num?)?.toInt() ?? 0));
    final required = list.where((m) => m['isRequired'] == true).fold<int>(0, (sum, m) => sum + ((m['credits'] as num?)?.toInt() ?? 0));
    final target = (c['requiredCredits'] as num?)?.toInt() ?? 0;
    final published = c['isPublished'] == true;
    final archived = c['isArchived'] == true;
    final draft = !published && !archived;
    final valid = target > 0 && list.isNotEmpty && total >= target && required <= target &&
        list.every((m) => ((m['credits'] as num?) ?? 0) > 0 && ((m['yearLevel'] as num?) ?? 0) > 0);
    return Card(child: ExpansionTile(
      key: ValueKey(c['id']),
      title: Text('${c['version']} — ${_majorName(c['majorId'])}'),
      subtitle: Text('${archived ? "Lưu trữ" : published ? "Đã công bố" : "Bản nháp"} • $target TC • GPA ${c['minimumGraduationGpa']}'),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Align(alignment: Alignment.centerLeft, child: Text('Tổng danh mục: $total TC · Bắt buộc: $required TC · Tự chọn: ${total - required} TC')),
        if (draft && !valid) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Chưa thể công bố: kiểm tra tổng tín chỉ và số tín chỉ bắt buộc.')),
        const Divider(),
        for (final m in list)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_subjectName(m['subjectId'])),
            subtitle: Text('${m['credits']} TC • Năm ${m['yearLevel']} • ${m['isRequired'] == true ? "Bắt buộc" : "Tự chọn"}'),
            trailing: draft ? Wrap(children: [
              IconButton(tooltip: 'Sửa môn', onPressed: _busy ? null : () => _subject(c, m), icon: const Icon(Icons.edit_outlined)),
              IconButton(tooltip: 'Xóa môn', onPressed: _busy ? null : () => _confirm('Xóa môn', 'Xóa ${_subjectName(m['subjectId'])} khỏi bản nháp?', () => _api.delete('$_base/${c['id']}/subjects/${m['subjectId']}')), icon: const Icon(Icons.delete_outline)),
            ]) : null,
          ),
        if (list.isEmpty) const Text('Chưa có môn học.'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (draft) ...[
            OutlinedButton(onPressed: _busy ? null : () => _policy(c), child: const Text('Chính sách')),
            OutlinedButton(onPressed: _busy ? null : () => _subject(c), child: const Text('Thêm môn')),
            FilledButton(onPressed: _busy || !valid ? null : () => _confirm('Công bố chương trình', 'Phiên bản sẽ được khóa chỉnh sửa sau khi công bố.', () => _api.post('$_base/${c['id']}/publish')), child: const Text('Công bố')),
          ] else if (!archived) ...[
            FilledButton(onPressed: _busy ? null : () => _assign(c), child: const Text('Gán sinh viên')),
            OutlinedButton(onPressed: _busy ? null : () => _confirm('Lưu trữ phiên bản', 'Phiên bản không nhận sinh viên mới. Sinh viên đã gán vẫn tiếp tục theo chương trình này.', () => _api.post('$_base/${c['id']}/archive')), child: const Text('Lưu trữ')),
          ],
        ]),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chương trình đào tạo'), actions: [
      IconButton(tooltip: 'Làm mới', onPressed: _busy ? null : () => _run(_load), icon: const Icon(Icons.refresh)),
    ]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Cấu hình chính sách ngành → Tạo phiên bản → Công bố → Gán sinh viên.'),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(onPressed: _busy || _majors.isEmpty ? null : _create, icon: const Icon(Icons.add), label: const Text('Tạo phiên bản')),
        OutlinedButton(onPressed: _busy ? null : () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const GraduationPolicyScreen()));
          if (mounted) await _run(_load);
        }, child: const Text('Chính sách ngành')),
      ]),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null) Text(_error == 'Configure graduation policy first.' ? 'Hãy cấu hình GPA và phân loại toàn bộ môn học của ngành trước.' : _error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (!_busy && _rows.isEmpty && _error == null) const Padding(padding: EdgeInsets.all(20), child: Text('Chưa có chương trình đào tạo.')),
      for (final c in _rows) _card(c),
    ]),
  );
}
