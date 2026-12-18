import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

/// Server-side search and pagination; IDs are carried internally only.
class StudentSelectScreen extends StatefulWidget {
  final int? majorId;
  final bool onlyUnassigned;

  const StudentSelectScreen({
    super.key,
    this.majorId,
    this.onlyUnassigned = false,
  });

  @override
  State<StudentSelectScreen> createState() => _StudentSelectScreenState();
}

class _StudentSelectScreenState extends State<StudentSelectScreen> {
  final _search = TextEditingController();
  static const _size = 40;
  List<StudentRow> _rows = [];
  int _page = 1, _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await SchoolApi.instance.students(
        page: page,
        size: _size,
        search: _search.text,
      );
      if (!mounted) return;
      setState(() {
        _rows = result.items.where((s) =>
          widget.majorId == null || s.majorId == widget.majorId).toList();
        _page = page;
        _total = result.totalItems;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _selectable(StudentRow s) => !widget.onlyUnassigned ||
      (s.curriculumId == null && s.status != 4 && s.status != 5);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chọn sinh viên')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _search,
          enabled: !_loading,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(1),
          decoration: InputDecoration(
            labelText: 'Tìm theo họ tên',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Tìm kiếm',
              onPressed: _loading ? null : () => _load(1),
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
      ),
      if (widget.majorId != null)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('Chỉ hiện sinh viên cùng ngành trên từng trang.'),
        ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorView(message: _error!, onRetry: () => _load(_page))
                : _rows.isEmpty
                    ? const EmptyView('Không có sinh viên phù hợp trên trang này.')
                    : ListView.builder(
                        itemCount: _rows.length,
                        itemBuilder: (context, i) {
                          final s = _rows[i];
                          final enabled = _selectable(s);
                          return ListTile(
                            enabled: enabled,
                            leading: const Icon(Icons.person_outline),
                            title: Text(s.fullName),
                            subtitle: Text([
                              'SV #${s.id}',
                              if (s.majorName != null) s.majorName!,
                              'Năm ${s.yearLevel}',
                              if (widget.onlyUnassigned && s.curriculumId != null)
                                'Đã có chương trình',
                              if (widget.onlyUnassigned && (s.status == 4 || s.status == 5))
                                'Không còn học',
                            ].join(' • ')),
                            trailing: enabled ? const Icon(Icons.chevron_right) : null,
                            onTap: enabled ? () => Navigator.pop(context, s) : null,
                          );
                        },
                      ),
      ),
      SafeArea(
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextButton(onPressed: _loading || _page <= 1 ? null : () => _load(_page - 1), child: const Text('Trước')),
          Text('Trang $_page'),
          TextButton(onPressed: _loading || _page * _size >= _total ? null : () => _load(_page + 1), child: const Text('Sau')),
        ]),
      ),
    ]),
  );
}
