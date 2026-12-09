import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/subject/subject.dart';
import 'package:school_ma/data/models/subject/subject_viewmodel.dart';

import 'package:school_ma/screens/subject/subject_delete_dialog.dart';
import 'package:school_ma/screens/subject/subject_empty_view.dart';
import 'package:school_ma/screens/subject/subject_form_dialog.dart';
import 'package:school_ma/screens/subject/subject_item_card.dart';
import 'package:school_ma/screens/subject/subject_summary_card.dart';

import 'package:school_ma/viewmodels/subject/subject_cubit.dart';
import 'package:school_ma/viewmodels/subject/subject_state.dart';

class SubjectScreen extends StatefulWidget {
  const SubjectScreen({super.key});

  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> {
  String searchQuery = '';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SubjectCubit>().loadSubjects();
      }
    });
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
              child: BlocConsumer<SubjectCubit, SubjectState>(
                listener: (context, state) {
                  if (state is SubjectSuccess) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }

                  if (state is SubjectError) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  if (state is SubjectLoading || state is SubjectInitial) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state is SubjectError) {
                    return _buildError(state.message);
                  }

                  List<Subject> subjects = [];

                  if (state is SubjectLoaded) {
                    subjects = state.subjects;
                  } else if (state is SubjectSuccess) {
                    subjects = state.subjects;
                  }

                  final filteredSubjects = subjects.where((subject) {
                    return subject.name.toLowerCase().contains(
                      searchQuery.toLowerCase(),
                    );
                  }).toList();

                  return _buildContent(subjects, filteredSubjects);
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addSubject(context),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Thêm môn học'),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      color: Colors.white,
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quản lý môn học',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Quản lý danh sách và thông tin môn học',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tải lại',
            onPressed: () {
              context.read<SubjectCubit>().loadSubjects();
            },
            icon: const Icon(Icons.refresh, color: Color(0xFF2563EB)),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(List<Subject> subjects, List<Subject> filteredSubjects) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SubjectSummaryCard(total: subjects.length),
        const SizedBox(height: 20),

        _buildSearchBar(),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Danh sách môn học',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            Text(
              '${filteredSubjects.length} môn học',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (subjects.isEmpty)
          const SubjectEmptyView()
        else if (filteredSubjects.isEmpty)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: Text('Không tìm thấy môn học phù hợp')),
          )
        else
          ...filteredSubjects.map(
            (subject) => SubjectItemCard(
              subject: subject,
              onEdit: () => _editSubject(subject),
              onDelete: () => _deleteSubject(subject),
            ),
          ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      onChanged: (value) {
        setState(() {
          searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Tìm kiếm môn học...',
        prefixIcon: const Icon(Icons.search),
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

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 45),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                context.read<SubjectCubit>().loadSubjects();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addSubject(BuildContext context) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const SubjectFormDialog(),
    );

    if (result == null || !mounted) return;

    await context.read<SubjectCubit>().addSubject(
      SubjectViewModel(
        name: result['name'] as String,
        credits: result['credits'] as int,
      ),
    );
  }

  Future<void> _editSubject(Subject subject) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => SubjectFormDialog(subject: subject),
    );

    if (result == null || !mounted) return;

    await context.read<SubjectCubit>().updateSubject(
      subject.id,
      SubjectViewModel(
        name: result['name'] as String,
        credits: result['credits'] as int,
      ),
    );
  }

  Future<void> _deleteSubject(Subject subject) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => SubjectDeleteDialog(subject: subject),
    );

    if (confirmed != true || !mounted) return;

    await context.read<SubjectCubit>().deleteSubject(subject.id);
  }
}
