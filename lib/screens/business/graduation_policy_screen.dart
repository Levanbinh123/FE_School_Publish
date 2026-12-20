import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/crud.dart';
import '../../widgets/form_sheet.dart';

class GraduationPolicyScreen extends StatelessWidget {
  const GraduationPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) => CrudListScreen<MajorItem>(
    title: 'Chính sách tốt nghiệp',
    load: SchoolApi.instance.majors,
    searchText: (m) => m.name,
    rowOf: (m) => RowView(
      m.name,
      subtitle: '${m.requiredCredits} tín chỉ • GPA ${m.minimumGraduationGpa?.toStringAsFixed(2) ?? "chưa cấu hình"}',
      icon: Icons.school_outlined,
    ),
    onTap: (context, major) async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => _MajorPolicyScreen(major: major)));
      return true;
    },
  );
}

class _MajorPolicyScreen extends StatefulWidget {
  final MajorItem major;
  const _MajorPolicyScreen({required this.major});

  @override
  State<_MajorPolicyScreen> createState() => _MajorPolicyScreenState();
}

class _MajorPolicyScreenState extends State<_MajorPolicyScreen> {
  List<MajorSubjectItem> _subjects = [];
  double? _gpa;
  bool _busy = true;
  String? _error;
  String get _base => '/api/admin/majors/${widget.major.id}/graduation-policy';

  @override
  void initState() {
    super.initState();
    _gpa = widget.major.minimumGraduationGpa;
    _load();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    try {
      final majors = await SchoolApi.instance.majors();
      final subjects = await SchoolApi.instance.majorSubjects(widget.major.id);
      if (!mounted) return;
      setState(() {
        _subjects = subjects;
        for (final m in majors) {
          if (m.id == widget.major.id) _gpa = m.minimumGraduationGpa;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(Future<dynamic> Function() action) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      await action();
      if (!mounted) return;
      showSnack(context, 'Đã cập nhật chính sách.');
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editGpa() async {
    final v = await showFormSheet(context,
      title: 'GPA tối thiểu của ngành',
      fields: [FieldSpec('gpa', 'GPA hệ 4', kind: FieldKind.decimal, initial: _gpa, min: 0, max: 4)],
    );
    if (v == null || !mounted) return;
    await _save(() => ApiClient.instance.put('$_base/gpa', body: {'minimumGpa': v['gpa']}));
  }

  Future<void> _classify(MajorSubjectItem s) async {
    final v = await showFormSheet(context,
      title: s.subjectName,
      fields: [
        FieldSpec('required', 'Loại môn', kind: FieldKind.dropdown, initial: s.isRequired,
          options: const [Opt(true, 'Bắt buộc'), Opt(false, 'Tự chọn')]),
      ],
    );
    if (v == null || !mounted) return;
    await _save(() => ApiClient.instance.put('$_base/subjects/${s.subjectId}', body: {'isRequired': v['required']}));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.major.name), actions: [
      IconButton(tooltip: 'Làm mới', onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
    ]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Đây là chính sách gốc dùng để tạo phiên bản chương trình. Phiên bản đã công bố không bị thay đổi theo chính sách này.'),
      const SizedBox(height: 8),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      Card(child: ListTile(
        title: Text('GPA tối thiểu: ${_gpa?.toStringAsFixed(2) ?? "Chưa cấu hình"}'),
        subtitle: Text('Tổng tín chỉ yêu cầu: ${widget.major.requiredCredits}'),
        trailing: OutlinedButton(onPressed: _busy ? null : _editGpa, child: const Text('Cấu hình')),
      )),
      const SizedBox(height: 12),
      Text('Môn học của ngành', style: Theme.of(context).textTheme.titleLarge),
      if (_subjects.isEmpty && !_busy)
        const Padding(padding: EdgeInsets.all(12), child: Text('Chưa có môn. Hãy gán môn tại Quản lý → Ngành học và môn học trước.')),
      for (final s in _subjects)
        Card(child: ListTile(
          title: Text(s.subjectName),
          subtitle: Text('Năm ${s.yearLevel} • ${s.isRequired == null ? "Chưa phân loại" : s.isRequired! ? "Bắt buộc" : "Tự chọn"}'),
          trailing: IconButton(tooltip: 'Phân loại', onPressed: _busy ? null : () => _classify(s), icon: const Icon(Icons.edit_outlined)),
        )),
    ]),
  );
}
