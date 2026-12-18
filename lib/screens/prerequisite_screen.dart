import 'package:flutter/material.dart';
import '../core/api_client.dart';

class PrerequisiteScreen extends StatefulWidget {
  const PrerequisiteScreen({super.key});
  @override
  State<PrerequisiteScreen> createState() => _PrerequisiteScreenState();
}

class _PrerequisiteScreenState extends State<PrerequisiteScreen> {
  final api = ApiClient.instance;
  Map<int, String> subjects = {};
  Set<int> required = {};
  int? subject, candidate;
  bool busy = false, loaded = false;
  String? error;
  @override
  void initState() { super.initState(); refresh(); }
  Future<void> run(Future<void> Function() action) async {
    if (busy || !mounted) return;
    setState(() { busy = true; error = null; });
    try { await action(); }
    catch (e) {
      if (mounted) setState(() => error = switch ('$e') {
        'Circular prerequisite.' => 'Không thể thêm vì tạo vòng lặp tiên quyết.',
        'A subject cannot require itself.' => 'Môn học không thể tiên quyết cho chính nó.',
        'Subject already has enrollment history; curriculum versioning is required.' ||
        'Subject already has enrollment history.' => 'Môn đã có lịch sử đăng ký, không thể thay đổi điều kiện tiên quyết.',
        _ => '$e',
      });
    }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> refresh() => run(() async {
    final rows = asList(unwrapData(await api.get('/api/admin/Subjects')));
    final result = <int,String>{};
    for (final row in rows) {
      final id = int.tryParse('${row['id']}');
      if (id != null) result[id] = '${row['name'] ?? id}';
    }
    if (!mounted) return;
    setState(() { subjects = result; subject = result.containsKey(subject) ? subject : null; candidate = null; loaded = false; required = {}; });
    if (subject != null) await fetch();
  });
  String get path => '/api/admin/subjects/$subject/prerequisites';
  Future<void> fetch() async {
    final rows = asList(unwrapData(await api.get(path)));
    final ids = rows.map((r) => int.tryParse('${r['requiredSubjectId']}')).whereType<int>().toSet();
    if (mounted) setState(() { required = ids; candidate = null; loaded = true; });
  }
  Future<void> change(int id, bool remove) async {
    if (busy || !loaded || subject == null) return;
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(remove ? 'Xóa môn tiên quyết?' : 'Thêm môn tiên quyết?'),
      content: Text(subjects[id] ?? '#$id'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xác nhận'))],
    ));
    if (ok != true || !mounted) return;
    await run(() async {
      if (remove) { await api.delete('$path/$id'); } else { await api.put('$path/$id'); }
      if (!mounted) return;
      setState(() => loaded = false);
      await fetch();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã cập nhật môn tiên quyết')));
    });
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Môn học tiên quyết'), actions: [IconButton(onPressed: busy ? null : refresh, icon: const Icon(Icons.refresh))]),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      DropdownButtonFormField<int>(key: ValueKey(subject), value: subject, isExpanded: true, decoration: const InputDecoration(labelText: 'Môn học'), items: [for (final e in subjects.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))], onChanged: busy ? null : (v) { setState(() { subject = v; candidate = null; required = {}; loaded = false; }); if (v != null) run(fetch); }),
      if (loaded) ...[
        const SizedBox(height: 20), const Text('Các môn bắt buộc phải đạt trước'),
        if (required.isEmpty) const Text('Chưa có môn tiên quyết'),
        for (final id in required) ListTile(title: Text(subjects[id] ?? '#$id'), trailing: IconButton(tooltip: 'Xóa', onPressed: busy ? null : () => change(id, true), icon: const Icon(Icons.delete_outline))),
        DropdownButtonFormField<int>(key: ValueKey('$subject-${required.join(',')}'), value: candidate, isExpanded: true, decoration: const InputDecoration(labelText: 'Thêm môn tiên quyết'), items: [for (final e in subjects.entries) if (e.key != subject && !required.contains(e.key)) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))], onChanged: busy ? null : (v) => setState(() => candidate = v)),
        FilledButton(onPressed: busy || candidate == null ? null : () => change(candidate!, false), child: const Text('Thêm')),
      ],
    ]),
  );
}
