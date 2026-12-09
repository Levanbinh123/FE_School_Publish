import 'package:flutter/material.dart';
import 'package:school_app_admin/widgets/crud.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';

class SessionsScreen extends StatefulWidget {
  final bool canManage;
  final bool embedded;

  const SessionsScreen({
    super.key,
    required this.canManage,
    this.embedded = false,
  });

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  final GlobalKey<AsyncBodyState<List<SessionItem>>> _key = GlobalKey();

  Future<void> _reload() async {
    await _key.currentState?.reload();
  }

  String? _validateDates(Map<String, dynamic> v) {
    final s = v['start'] as DateTime;
    final e = v['end'] as DateTime;

    if (!e.isAfter(s)) {
      return 'Ngày kết thúc phải sau ngày bắt đầu.';
    }

    return null;
  }

  Future<void> _create() async {
    List<AcademicYearItem> years;

    try {
      years = await SchoolApi.instance.academicYears();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
      return;
    }

    if (!mounted) return;

    if (years.isEmpty) {
      showSnack(context, 'Hãy tạo năm học trước khi tạo học kỳ.', error: true);
      return;
    }

    final v = await showFormSheet(
      context,
      title: 'Thêm học kỳ',
      fields: [
        const FieldSpec('name', 'Tên học kỳ'),
        FieldSpec(
          'year',
          'Năm học',
          kind: FieldKind.dropdown,
          initial: years.first.id,
          options: [for (final y in years) Opt(y.id, y.displayName)],
        ),
        const FieldSpec(
          'sem',
          'Học kỳ số',
          kind: FieldKind.integer,
          initial: 1,
          min: 1,
          max: 20,
        ),
        const FieldSpec('start', 'Ngày bắt đầu', kind: FieldKind.date),
        const FieldSpec(
          'end',
          'Ngày kết thúc',
          kind: FieldKind.date,
          endOfDay: true,
        ),
        const FieldSpec(
          'max',
          'Số tín chỉ tối đa',
          kind: FieldKind.integer,
          initial: 30,
          min: 1,
          max: 100,
        ),
        const FieldSpec(
          'final',
          'Là học kỳ cuối của năm học',
          kind: FieldKind.switchBox,
          initial: false,
          required: false,
        ),
      ],
      validate: _validateDates,
    );

    if (v == null || !mounted) return;

    final ok = await runAction(
      context,
      () => SchoolApi.instance.createSession(
        name: v['name'],
        start: v['start'],
        end: v['end'],
        maxCredits: v['max'],
        academicYearId: v['year'],
        semesterNumber: v['sem'],
        isFinalSemester: v['final'],
      ),
      success: 'Đã tạo học kỳ.',
    );

    if (ok) await _reload();
  }

  Future<void> _edit(SessionItem s) async {
    final v = await showFormSheet(
      context,
      title: 'Sửa học kỳ',
      fields: [
        FieldSpec('name', 'Tên học kỳ', initial: s.name),
        FieldSpec(
          'sem',
          'Học kỳ số',
          kind: FieldKind.integer,
          initial: s.semesterNumber,
          min: 1,
          max: 20,
        ),
        FieldSpec(
          'start',
          'Ngày bắt đầu',
          kind: FieldKind.date,
          initial: s.start,
        ),
        FieldSpec(
          'end',
          'Ngày kết thúc',
          kind: FieldKind.date,
          initial: s.end,
          endOfDay: true,
        ),
        FieldSpec(
          'max',
          'Số tín chỉ tối đa',
          kind: FieldKind.integer,
          initial: s.maxCredits,
          min: 1,
          max: 100,
        ),
        FieldSpec(
          'final',
          'Là học kỳ cuối của năm học',
          kind: FieldKind.switchBox,
          initial: s.isFinalSemester,
          required: false,
        ),
      ],
      validate: _validateDates,
    );

    if (v == null || !mounted) return;

    final ok = await runAction(
      context,
      () => SchoolApi.instance.updateSession(
        s.id,
        name: v['name'],
        start: v['start'],
        end: v['end'],
        maxCredits: v['max'],
        semesterNumber: v['sem'],
        isFinalSemester: v['final'],
      ),
      success: 'Đã cập nhật học kỳ.',
    );

    if (ok) await _reload();
  }

  Future<void> _delete(SessionItem s) async {
    final confirmed = await confirmDialog(
      context,
      'Xoá học kỳ',
      'Xoá "${s.name}"? Không xoá được nếu học kỳ đã có dữ liệu liên quan.',
      okText: 'Xoá',
    );

    if (!confirmed || !mounted) return;

    final ok = await runAction(
      context,
      () => SchoolApi.instance.deleteSession(s.id),
      success: 'Đã xoá học kỳ.',
    );

    if (ok) await _reload();
  }

  Future<void> _change(SessionItem s, bool activate) async {
    final confirmed = await confirmDialog(
      context,
      activate ? 'Kích hoạt học kỳ' : 'Kết thúc học kỳ',
      '${activate ? 'Kích hoạt' : 'Kết thúc'} "${s.name}"?',
    );

    if (!confirmed || !mounted) return;

    final done = await runAction(
      context,
      () => SchoolApi.instance.setSessionState(s.id, activate: activate),
      success: activate ? 'Đã kích hoạt học kỳ' : 'Đã kết thúc học kỳ',
    );

    if (done) await _reload();
  }

  Color _statusColor(int status) {
    switch (status) {
      case 1:
        return const Color(0xFF39805A);
      case 2:
        return const Color(0xFF474747);
      default:
        return const Color(0xFFAE7833);
    }
  }

  Widget _buildSessionCard(SessionItem s) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFEAEAEA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D1D1D),
                    ),
                  ),
                ),
                StatusChip(s.statusName, _statusColor(s.status)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${s.academicYear} • Học kỳ ${s.semesterNumber}',
              style: const TextStyle(color: Color(0xFF424242), fontSize: 13),
            ),
            const SizedBox(height: 5),
            Text(
              '${fmtDate(s.start)} → ${fmtDate(s.end)}',
              style: const TextStyle(color: Color(0xFF424242), fontSize: 13),
            ),
            const SizedBox(height: 5),
            Text(
              'Tối đa ${s.maxCredits} tín chỉ • ID ${s.id}',
              style: const TextStyle(color: Color(0xFF696969), fontSize: 12),
            ),
            if (widget.canManage) ...[
              const Divider(height: 22),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (s.status == 0)
                    OutlinedButton.icon(
                      onPressed: () => _edit(s),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Sửa'),
                    ),
                  if (s.status == 0)
                    OutlinedButton.icon(
                      onPressed: () => _delete(s),
                      icon: const Icon(Icons.delete_outline, size: 17),
                      label: const Text('Xoá'),
                    ),
                  if (s.status == 0)
                    FilledButton.tonal(
                      onPressed: () => _change(s, true),
                      child: const Text('Kích hoạt'),
                    ),
                  if (s.status == 1)
                    FilledButton.tonal(
                      onPressed: () => _change(s, false),
                      child: const Text('Kết thúc'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: widget.embedded ? null : AppBar(title: const Text('Học kỳ')),
      floatingActionButton: widget.canManage
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF343434),
              foregroundColor: Colors.white,
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Thêm học kỳ'),
            )
          : null,
      body: AsyncBody<List<SessionItem>>(
        key: _key,
        load: () async {
          final l = await SchoolApi.instance.sessions();
          l.sort((a, b) => b.start.compareTo(a.start));
          return l;
        },
        builder: (context, items, reload) {
          if (items.isEmpty) {
            return const EmptyView('Chưa có học kỳ nào');
          }

          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                12,
                12,
                12,
                widget.canManage ? 88 : 12,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) {
                return _buildSessionCard(items[i]);
              },
            ),
          );
        },
      ),
    );
  }
}
