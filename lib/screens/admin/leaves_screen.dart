import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

class LeavesScreen extends StatefulWidget {
  const LeavesScreen({super.key});

  @override
  State<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends State<LeavesScreen> {
  int? _status; // null = tất cả

  Future<String?> _askNote(String title) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Ghi chú (tuỳ chọn)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xác nhận')),
        ],
      ),
    );
    if (ok != true) return null;
    return ctrl.text.trim();
  }

  Future<void> _run(Future<String> Function() action,
      Future<void> Function() reload) async {
    try {
      final msg = await action();
      if (mounted) showSnack(context, msg);
      reload();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  Color _color(int s) => switch (s) {
        1 => Colors.orange.shade800,
        2 => Colors.green.shade700,
        3 => Colors.red.shade700,
        _ => Colors.grey.shade700,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đơn bảo lưu')),
      body: Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(children: [
            for (final e in const {
              null: 'Tất cả',
              1: 'Chờ duyệt',
              2: 'Đã duyệt',
              3: 'Từ chối',
              4: 'Đã kết thúc',
            }.entries)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: _status == e.key,
                  onSelected: (_) => setState(() => _status = e.key),
                ),
              ),
          ]),
        ),
        Expanded(
          child: AsyncBody<List<LeaveItem>>(
            load: () async {
              final l = await SchoolApi.instance.leaves();
              l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              return l;
            },
            builder: (context, all, reload) {
              final items =
                  all.where((l) => _status == null || l.status == _status).toList();
              if (items.isEmpty) return const EmptyView('Không có đơn nào');
              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final l = items[i];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(l.studentName,
                                style: Theme.of(context).textTheme.titleMedium),
                          ),
                          StatusChip(l.statusName, _color(l.status)),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                            'Từ ${fmtDate(l.startDate)} đến ${fmtDate(l.expectedReturnDate)}'),
                        if (l.actualReturnDate != null)
                          Text('Quay lại thực tế: ${fmtDate(l.actualReturnDate!)}'),
                        const SizedBox(height: 4),
                        Text('Lý do: ${l.reason}'),
                        if ((l.adminNote ?? '').isNotEmpty)
                          Text('Ghi chú: ${l.adminNote}',
                              style: const TextStyle(fontStyle: FontStyle.italic)),
                        if (l.status == 1 || l.status == 2) const SizedBox(height: 8),
                        if (l.status == 1)
                          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                            OutlinedButton(
                              onPressed: () async {
                                final note = await _askNote('Từ chối đơn bảo lưu');
                                if (note == null) return;
                                _run(() => SchoolApi.instance.rejectLeave(l.id, note), reload);
                              },
                              child: const Text('Từ chối'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () async {
                                final note = await _askNote('Duyệt đơn bảo lưu');
                                if (note == null) return;
                                _run(() => SchoolApi.instance.approveLeave(l.id, note), reload);
                              },
                              child: const Text('Duyệt'),
                            ),
                          ]),
                        if (l.status == 2)
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.tonal(
                              onPressed: () async {
                                if (!await confirmDialog(
                                    context,
                                    'Xác nhận quay lại',
                                    'Xác nhận ${l.studentName} quay lại học?')) {
                                  return;
                                }
                                _run(() => SchoolApi.instance.returnFromLeave(l.id), reload);
                              },
                              child: const Text('Xác nhận quay lại học'),
                            ),
                          ),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
