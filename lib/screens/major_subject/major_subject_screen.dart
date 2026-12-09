import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/major/major_model.dart';
import 'package:school_ma/data/models/major/major_subject_model.dart';
import 'package:school_ma/data/models/subject/subject.dart';

import 'package:school_ma/data/repositories/major_subject_repository.dart';
import 'package:school_ma/data/services/major_subject_service.dart';

import 'package:school_ma/screens/major_subject/major_subject_card.dart';
import 'package:school_ma/screens/major_subject/major_subject_form_dialog.dart';
import 'package:school_ma/screens/major_subject/major_subject_stats.dart';

import 'package:school_ma/viewmodels/major/major_cubit.dart';
import 'package:school_ma/viewmodels/major/major_state.dart';
import 'package:school_ma/viewmodels/major/major_subject_cubit.dart';
import 'package:school_ma/viewmodels/major/major_subject_state.dart';
import 'package:school_ma/viewmodels/subject/subject_cubit.dart';
import 'package:school_ma/viewmodels/subject/subject_state.dart';

class MajorSubjectScreen extends StatelessWidget {
  const MajorSubjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MajorSubjectCubit(
        repository: MajorSubjectRepository(service: MajorSubjectService()),
      )..loadAll(),
      child: const _MajorSubjectView(),
    );
  }
}

class _MajorSubjectView extends StatefulWidget {
  const _MajorSubjectView();

  @override
  State<_MajorSubjectView> createState() => _MajorSubjectViewState();
}

class _MajorSubjectViewState extends State<_MajorSubjectView> {
  final TextEditingController _searchController = TextEditingController();

  String _keyword = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MajorSubjectModel> _getSubjects(MajorSubjectState state) {
    if (state is MajorSubjectLoaded) {
      return state.subjects;
    }

    if (state is MajorSubjectActionLoading) {
      return state.subjects;
    }

    if (state is MajorSubjectActionSuccess) {
      return state.subjects;
    }

    return [];
  }

  List<MajorSubjectModel> _filter(List<MajorSubjectModel> subjects) {
    final keyword = _keyword.trim().toLowerCase();

    if (keyword.isEmpty) return subjects;

    return subjects.where((item) {
      return item.majorName.toLowerCase().contains(keyword) ||
          item.subjectName.toLowerCase().contains(keyword) ||
          item.majorId.toString().contains(keyword) ||
          item.subjectId.toString().contains(keyword) ||
          item.yearLevel.toString().contains(keyword);
    }).toList();
  }

  // Nhóm môn học theo ngành.
  Map<int, List<MajorSubjectModel>> _groupByMajor(
    List<MajorSubjectModel> subjects,
  ) {
    final Map<int, List<MajorSubjectModel>> grouped = {};

    for (final item in subjects) {
      grouped.putIfAbsent(item.majorId, () => []);
      grouped[item.majorId]!.add(item);
    }

    return grouped;
  }

  // Gán môn học vào ngành.
  Future<void> _showAssignDialog() async {
    final majorCubit = context.read<MajorCubit>();
    final subjectCubit = context.read<SubjectCubit>();

    if (majorCubit.state is! MajorLoaded) {
      await majorCubit.getAllMajors();
    }

    if (subjectCubit.state is! SubjectLoaded &&
        subjectCubit.state is! SubjectSuccess) {
      await subjectCubit.loadSubjects();
    }

    if (!mounted) return;

    final majorState = majorCubit.state;
    final subjectState = subjectCubit.state;

    List<MajorModel> majors = [];
    List<Subject> subjects = [];

    if (majorState is MajorLoaded) {
      majors = majorState.majors;
    }

    if (subjectState is SubjectLoaded) {
      subjects = subjectState.subjects;
    } else if (subjectState is SubjectSuccess) {
      subjects = subjectState.subjects;
    }

    if (majors.isEmpty || subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            majors.isEmpty
                ? 'Không tải được danh sách ngành học.'
                : 'Không tải được danh sách môn học.',
          ),
        ),
      );
      return;
    }

    final result = await showDialog<AssignMajorSubjectData>(
      context: context,
      builder: (_) =>
          MajorSubjectFormDialog(majors: majors, subjects: subjects),
    );

    if (!mounted || result == null) return;

    await context.read<MajorSubjectCubit>().assignSubject(
      majorId: result.majorId,
      subjectId: result.subjectId,
      yearLevel: result.yearLevel,
    );
  }

  // Gỡ môn khỏi ngành.
  Future<void> _confirmDelete(MajorSubjectModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xác nhận gỡ môn học'),
        content: Text(
          'Bạn có chắc muốn gỡ "${item.subjectName}" '
          'khỏi ngành "${item.majorName}" không?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Hủy'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Gỡ môn'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true) return;

    await context.read<MajorSubjectCubit>().removeSubject(
      majorId: item.majorId,
      subjectId: item.subjectId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            Expanded(
              child: BlocConsumer<MajorSubjectCubit, MajorSubjectState>(
                listener: (context, state) {
                  if (state is MajorSubjectError) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }

                  if (state is MajorSubjectActionSuccess) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  if (state is MajorSubjectLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state is MajorSubjectError) {
                    return _buildError(state.message);
                  }

                  final allSubjects = _getSubjects(state);
                  final filteredSubjects = _filter(allSubjects);

                  final totalMajors = allSubjects
                      .map((item) => item.majorId)
                      .toSet()
                      .length;

                  final totalYears = allSubjects
                      .map((item) => item.yearLevel)
                      .toSet()
                      .length;

                  return Stack(
                    children: [
                      RefreshIndicator(
                        onRefresh: () {
                          return context.read<MajorSubjectCubit>().loadAll();
                        },
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            MajorSubjectStats(
                              totalAssignments: allSubjects.length,
                              totalMajors: totalMajors,
                              totalYearLevels: totalYears,
                            ),

                            const SizedBox(height: 22),

                            _buildSearchBar(),

                            const SizedBox(height: 22),

                            _buildListTitle(filteredSubjects.length),

                            const SizedBox(height: 14),

                            if (allSubjects.isEmpty)
                              _buildEmpty()
                            else if (filteredSubjects.isEmpty)
                              _buildNoSearchResult()
                            else
                              _buildGroupedList(filteredSubjects),
                          ],
                        ),
                      ),

                      if (state is MajorSubjectActionLoading)
                        const Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: LinearProgressIndicator(),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAssignDialog,
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Gán môn học'),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chương trình đào tạo',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Quản lý môn học theo từng ngành và năm học',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tải lại',
            onPressed: () {
              context.read<MajorSubjectCubit>().loadAll();
            },
            icon: const Icon(Icons.refresh, color: Color(0xFF2563EB)),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _keyword = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Tìm theo ngành, môn học hoặc năm học...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _keyword.isNotEmpty
            ? IconButton(
                tooltip: 'Xóa tìm kiếm',
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _keyword = '';
                  });
                },
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildListTitle(int count) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Môn học theo ngành',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
        Text(
          '$count môn học',
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  // Hiển thị danh sách đã được nhóm theo ngành và năm học.
  Widget _buildGroupedList(List<MajorSubjectModel> subjects) {
    final grouped = _groupByMajor(subjects);

    final majorEntries = grouped.entries.toList()
      ..sort((a, b) {
        return a.value.first.majorName.compareTo(b.value.first.majorName);
      });

    return Column(
      children: majorEntries.map((entry) {
        final majorSubjects = entry.value;

        final majorName = majorSubjects.first.majorName;
        final majorId = majorSubjects.first.majorId;

        final Map<int, List<MajorSubjectModel>> groupedByYear = {};

        for (final item in majorSubjects) {
          groupedByYear.putIfAbsent(item.yearLevel, () => []);
          groupedByYear[item.yearLevel]!.add(item);
        }

        final yearEntries = groupedByYear.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: true,
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 8,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              leading: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.school_outlined,
                  color: Color(0xFF2563EB),
                ),
              ),
              title: Text(
                majorName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  'Mã ngành: $majorId  •  '
                  '${majorSubjects.length} môn học',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
              children: [
                const Divider(height: 1),
                const SizedBox(height: 12),

                ...yearEntries.map((yearEntry) {
                  final yearSubjects = yearEntry.value
                    ..sort((a, b) {
                      return a.subjectName.compareTo(b.subjectName);
                    });

                  return _buildYearGroup(yearEntry.key, yearSubjects);
                }),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildYearGroup(int yearLevel, List<MajorSubjectModel> subjects) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Năm $yearLevel',
                  style: const TextStyle(
                    color: Color(0xFF1D4ED8),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${subjects.length} môn',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ...subjects.map(
            (item) => MajorSubjectCard(
              key: ValueKey('${item.majorId}_${item.subjectId}'),
              item: item,
              onDelete: () => _confirmDelete(item),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 55),
      child: Column(
        children: [
          const Icon(
            Icons.menu_book_outlined,
            size: 64,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 12),
          const Text(
            'Chưa có môn học nào được gán vào ngành',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _showAssignDialog,
            icon: const Icon(Icons.add),
            label: const Text('Gán môn học đầu tiên'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResult() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 50),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 55, color: Color(0xFF94A3B8)),
          SizedBox(height: 12),
          Text(
            'Không tìm thấy kết quả phù hợp',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Không thể tải chương trình đào tạo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SelectableText(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                context.read<MajorSubjectCubit>().loadAll();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
