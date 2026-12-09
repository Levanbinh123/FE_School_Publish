import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/crud.dart';
import '../../widgets/form_sheet.dart';

// ============================ NGÀNH HỌC ============================

class MajorsScreen extends StatelessWidget {
  const MajorsScreen({super.key});

  Future<bool?> _form(BuildContext context, {MajorItem? major}) async {
    final v = await showFormSheet(
      context,
      title: major == null ? 'Thêm ngành học' : 'Sửa ngành học',
      fields: [
        FieldSpec('name', 'Tên ngành', initial: major?.name),
        FieldSpec('credits', 'Tổng tín chỉ yêu cầu',
            kind: FieldKind.integer,
            initial: major?.requiredCredits ?? 120,
            min: 1,
            max: 300),
      ],
    );
    if (v == null) return false;
    return runAction(
      context,
      () => major == null
          ? SchoolApi.instance.createMajor(v['name'], v['credits'])
          : SchoolApi.instance.updateMajor(major.id, v['name'], v['credits']),
      success: major == null ? 'Đã thêm ngành học.' : 'Đã cập nhật ngành học.',
    );
  }

  @override
  Widget build(BuildContext context) => CrudListScreen<MajorItem>(
        title: 'Ngành học',
        load: SchoolApi.instance.majors,
        searchText: (m) => m.name,
        rowOf: (m) => RowView(m.name,
            subtitle: 'Yêu cầu ${m.requiredCredits} tín chỉ',
            icon: Icons.school),
        onAdd: (c) => _form(c),
        onTap: (c, m) async {
          await Navigator.push(
              c, MaterialPageRoute(builder: (_) => MajorSubjectsScreen(major: m)));
          return false;
        },
        actions: [
          RowAction<MajorItem>('Môn học của ngành', Icons.menu_book,
              (c, m) async {
            await Navigator.push(c,
                MaterialPageRoute(builder: (_) => MajorSubjectsScreen(major: m)));
            return false;
          }),
          RowAction<MajorItem>('Sửa', Icons.edit, (c, m) => _form(c, major: m)),
          RowAction<MajorItem>('Xoá', Icons.delete, (c, m) async {
            if (!await confirmDialog(c, 'Xoá ngành học',
                'Xoá ngành "${m.name}"? Không xoá được nếu đã có sinh viên thuộc ngành.',
                okText: 'Xoá')) {
              return false;
            }
            if (!c.mounted) return false;
            return runAction(c, () => SchoolApi.instance.deleteMajor(m.id),
                success: 'Đã xoá ngành học.');
          }, danger: true),
        ],
      );
}

// ============================ MÔN HỌC ============================

class SubjectsScreen extends StatelessWidget {
  /// Admin: thêm/sửa/xoá. Kế toán: chỉ xem.
  final bool canManage;
  const SubjectsScreen({super.key, required this.canManage});

  Future<bool?> _form(BuildContext context, {SubjectItem? s}) async {
    final v = await showFormSheet(
      context,
      title: s == null ? 'Thêm môn học' : 'Sửa môn học',
      fields: [
        FieldSpec('name', 'Tên môn học', initial: s?.name),
        FieldSpec('credits', 'Số tín chỉ',
            kind: FieldKind.integer,
            initial: s?.credits ?? 3,
            min: 1,
            max: 10),
      ],
    );
    if (v == null) return false;
    return runAction(
      context,
      () => s == null
          ? SchoolApi.instance.createSubject(v['name'], v['credits'])
          : SchoolApi.instance.updateSubject(s.id, v['name'], v['credits']),
      success: s == null ? 'Đã thêm môn học.' : 'Đã cập nhật môn học.',
    );
  }

  @override
  Widget build(BuildContext context) => CrudListScreen<SubjectItem>(
        title: 'Môn học',
        load: SchoolApi.instance.subjects,
        searchText: (s) => s.name,
        rowOf: (s) => RowView(s.name,
            subtitle: '${s.credits} tín chỉ', icon: Icons.menu_book),
        onAdd: canManage ? (c) => _form(c) : null,
        actions: canManage
            ? [
                RowAction<SubjectItem>('Sửa', Icons.edit, (c, s) => _form(c, s: s)),
                RowAction<SubjectItem>('Xoá', Icons.delete, (c, s) async {
                  if (!await confirmDialog(c, 'Xoá môn học',
                      'Xoá môn "${s.name}"? Không xoá được nếu môn đã được dùng.',
                      okText: 'Xoá')) {
                    return false;
                  }
                  if (!c.mounted) return false;
                  return runAction(
                      c, () => SchoolApi.instance.deleteSubject(s.id),
                      success: 'Đã xoá môn học.');
                }, danger: true),
              ]
            : const [],
      );
}

// ============================ MÔN HỌC THEO NGÀNH ============================

class MajorSubjectsScreen extends StatelessWidget {
  final MajorItem major;
  const MajorSubjectsScreen({super.key, required this.major});

  Future<bool?> _add(BuildContext context) async {
    List<SubjectItem> all;
    try {
      all = await SchoolApi.instance.subjects();
    } catch (e) {
      if (context.mounted) showSnack(context, '$e', error: true);
      return false;
    }
    if (!context.mounted) return false;
    if (all.isEmpty) {
      showSnack(context, 'Chưa có môn học nào. Hãy tạo môn học trước.',
          error: true);
      return false;
    }
    final v = await showFormSheet(
      context,
      title: 'Thêm môn vào ${major.name}',
      fields: [
        FieldSpec('subjectId', 'Môn học',
            kind: FieldKind.dropdown,
            options: [
              for (final s in all) Opt(s.id, '${s.name} (${s.credits} TC)')
            ]),
        const FieldSpec('year', 'Năm học (1-4)',
            kind: FieldKind.integer, initial: 1, min: 1, max: 4),
      ],
    );
    if (v == null) return false;
    if (!context.mounted) return false;
    return runAction(
      context,
      () => SchoolApi.instance
          .assignSubjectToMajor(major.id, v['subjectId'], v['year']),
      success: 'Đã thêm môn vào ngành.',
    );
  }

  @override
  Widget build(BuildContext context) => CrudListScreen<MajorSubjectItem>(
        title: 'Môn của ${major.name}',
        load: () async {
          final list = await SchoolApi.instance.majorSubjects(major.id);
          list.sort((a, b) => a.yearLevel.compareTo(b.yearLevel));
          return list;
        },
        emptyText: 'Ngành này chưa có môn học',
        rowOf: (ms) => RowView(ms.subjectName,
            subtitle: 'Năm ${ms.yearLevel}', icon: Icons.book),
        onAdd: (c) => _add(c),
        actions: [
          RowAction<MajorSubjectItem>('Gỡ khỏi ngành', Icons.link_off,
              (c, ms) async {
            if (!await confirmDialog(c, 'Gỡ môn học',
                'Gỡ "${ms.subjectName}" khỏi ngành ${major.name}?',
                okText: 'Gỡ')) {
              return false;
            }
            if (!c.mounted) return false;
            return runAction(
                c,
                () => SchoolApi.instance
                    .removeSubjectFromMajor(ms.majorId, ms.subjectId),
                success: 'Đã gỡ môn khỏi ngành.');
          }, danger: true),
        ],
      );
}
