import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';

class OrganizationScreen extends StatelessWidget {
  const OrganizationScreen({super.key});
  static const _path = '/api/admin/organization';

  Future<Map<String, dynamic>> _load() async =>
      Map<String, dynamic>.from(await ApiClient.instance.get(_path) as Map);

  Future<void> _catalog(
    BuildContext context,
    Future<void> Function() reload,
    String kind,
    List<Map<String, dynamic>> faculties,
    Map<String, dynamic>? item,
  ) async {
    final isDepartment = kind == 'departments';
    final v = await showFormSheet(
      context,
      title:
          '${item == null ? 'Thêm' : 'Sửa'} ${isDepartment ? 'bộ môn' : 'khoa'}',
      fields: [
        FieldSpec('name', 'Tên', initial: item?['name']),
        if (isDepartment)
          FieldSpec(
            'facultyId',
            'Khoa',
            kind: FieldKind.dropdown,
            initial: item?['facultyId'],
            options: faculties
                .map((f) => Opt(f['id'], '${f['name']}'))
                .toList(),
          ),
      ],
      validate: (v) =>
          (v['name'] as String).trim().isEmpty ||
              (v['name'] as String).length > 150
          ? 'Tên phải từ 1 đến 150 ký tự.'
          : null,
    );
    if (v == null || !context.mounted) return;
    try {
      if (item == null) {
        await ApiClient.instance.post('$_path/$kind', body: v);
      } else {
        await ApiClient.instance.put('$_path/$kind/${item['id']}', body: v);
      }
      if (context.mounted) {
        showSnack(context, 'Đã lưu danh mục.');
        await reload();
      }
    } catch (e) {
      if (context.mounted) showSnack(context, '$e', error: true);
    }
  }

  Future<void> _delete(
    BuildContext context,
    Future<void> Function() reload,
    String kind,
    Map<String, dynamic> row,
  ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa danh mục?'),
        content: Text(
          'Xóa "${row['name']}"? Chỉ xóa được nếu không còn liên kết.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    try {
      await ApiClient.instance.delete('$_path/$kind/${row['id']}');
      if (context.mounted) {
        showSnack(context, 'Đã xóa.');
        await reload();
      }
    } catch (e) {
      if (context.mounted) showSnack(context, '$e', error: true);
    }
  }

  Future<void> _assign(
    BuildContext context,
    Future<void> Function() reload,
    String kind,
    Map<String, dynamic> row,
    List<Map<String, dynamic>> units,
  ) async {
    final major = kind == 'majors';
    final v = await showFormSheet(
      context,
      title: 'Gán ${major ? 'khoa' : 'bộ môn'} • ${row['name']}',
      fields: [
        FieldSpec(
          'unitId',
          major ? 'Khoa' : 'Bộ môn',
          kind: FieldKind.dropdown,
          initial: row[major ? 'facultyId' : 'departmentId'] ?? 0,
          options: [
            const Opt(0, 'Chưa gán'),
            ...units.map((u) => Opt(u['id'], '${u['name']}')),
          ],
        ),
      ],
    );
    if (v == null || !context.mounted) return;
    try {
      await ApiClient.instance.put(
        '$_path/$kind/${row['id']}',
        body: {'unitId': v['unitId'] == 0 ? null : v['unitId']},
      );
      if (context.mounted) {
        showSnack(context, 'Đã cập nhật liên kết.');
        await reload();
      }
    } catch (e) {
      if (context.mounted) showSnack(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Khoa và bộ môn')),
    body: AsyncBody<Map<String, dynamic>>(
      load: _load,
      builder: (context, data, reload) {
        final faculties = asList(data['faculties']);
        final departments = asList(data['departments']);
        final facultyNames = {for (final f in faculties) f['id']: f['name']};
        final departmentNames = {
          for (final d in departments) d['id']: d['name'],
        };
        final majorRows = asList(data['majors']);
        final teacherRows = asList(data['teachers']);
        Widget header(String title, int count, [VoidCallback? add]) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$title ($count)',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              if (add != null)
                OutlinedButton.icon(
                  onPressed: add,
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm'),
                ),
            ],
          ),
        );
        Widget catalog(String kind, Map<String, dynamic> row) => Card(
          child: ListTile(
            title: Text('${row['name']}'),
            subtitle: kind == 'departments'
                ? Text('Khoa: ${facultyNames[row['facultyId']] ?? '—'}')
                : null,
            trailing: Wrap(
              children: [
                IconButton(
                  tooltip: 'Sửa',
                  onPressed: () =>
                      _catalog(context, reload, kind, faculties, row),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Xóa',
                  onPressed: () => _delete(context, reload, kind, row),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        );
        Widget assignment(String kind, Map<String, dynamic> row) => Card(
          child: ListTile(
            title: Text('${row['name']}'),
            subtitle: Text(
              kind == 'majors'
                  ? 'Khoa: ${facultyNames[row['facultyId']] ?? 'Chưa gán'}'
                  : 'Bộ môn: ${departmentNames[row['departmentId']] ?? 'Chưa gán'}',
            ),
            trailing: TextButton(
              onPressed: () => _assign(
                context,
                reload,
                kind,
                row,
                kind == 'majors' ? faculties : departments,
              ),
              child: const Text('Gán'),
            ),
          ),
        );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Quản lý cơ cấu đào tạo. Ngành thuộc khoa, bộ môn thuộc khoa và giảng viên thuộc bộ môn.',
            ),
            header(
              'Khoa',
              faculties.length,
              () => _catalog(context, reload, 'faculties', faculties, null),
            ),
            if (faculties.isEmpty) const Text('Chưa có khoa.'),
            ...faculties.map((row) => catalog('faculties', row)),
            header(
              'Bộ môn',
              departments.length,
              faculties.isEmpty
                  ? null
                  : () => _catalog(
                      context,
                      reload,
                      'departments',
                      faculties,
                      null,
                    ),
            ),
            if (departments.isEmpty) const Text('Chưa có bộ môn.'),
            ...departments.map((row) => catalog('departments', row)),
            header('Ngành đào tạo', majorRows.length),
            ...majorRows.map((row) => assignment('majors', row)),
            header('Giảng viên', teacherRows.length),
            ...teacherRows.map((row) => assignment('teachers', row)),
          ],
        );
      },
    ),
  );
}
