import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/student/student_model.dart';
import '../../data/models/student/create_student_request.dart';

import '../../viewmodels/student/student_cubit.dart';
import '../../viewmodels/student/student_state.dart';

import '../../viewmodels/major/major_cubit.dart';
import '../../viewmodels/major/major_state.dart';

import 'components/student_header.dart';
import 'components/student_stats.dart';
import 'components/student_search_bar.dart';
import 'components/student_list.dart';
import 'components/student_form_dialog.dart';

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const Color backgroundColor = Color(0xFFF5F7FB);
  static const Color primaryColor = Color(0xFF315D96);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<StudentCubit>().loadStudents();

      final majorCubit = context.read<MajorCubit>();

      if (majorCubit.state is! MajorLoaded) {
        majorCubit.getAllMajors();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    context.read<StudentCubit>().loadStudents(
      pageNumber: 1,
      pageSize: 10,
      search: _searchController.text.trim(),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    _search();
  }

  Future<void> _openForm({StudentModel? student}) async {
    final majorCubit = context.read<MajorCubit>();

    if (majorCubit.state is! MajorLoaded) {
      await majorCubit.getAllMajors();
    }

    if (!mounted) return;

    final majorState = majorCubit.state;

    if (majorState is! MajorLoaded || majorState.majors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            majorState is MajorError
                ? 'Không tải được danh sách ngành: ${majorState.message}'
                : 'Chưa có ngành học. Vui lòng tạo ngành học trước.',
          ),
        ),
      );
      return;
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StudentFormDialog(
          student: student,
          majors: majorState.majors,
          onSubmit: (request) {
            return _saveStudent(request, student: student);
          },
        );
      },
    );
  }

  Future<bool> _saveStudent(
    CreateStudentRequest request, {
    StudentModel? student,
  }) async {
    final cubit = context.read<StudentCubit>();

    if (student == null) {
      await cubit.addStudent(request);
    } else {
      await cubit.updateStudent(student.id, request);
    }

    if (!mounted) return false;

    // Tải lại theo từ khóa hiện tại sau khi thêm hoặc sửa.
    await cubit.loadStudents(
      pageNumber: 1,
      pageSize: cubit.state.pageSize,
      search: _searchController.text.trim(),
    );

    if (!mounted) return false;

    final success = cubit.state.status == StudentStatus.success;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            student == null
                ? 'Thêm học sinh thành công'
                : 'Cập nhật học sinh thành công',
          ),
          backgroundColor: Colors.green.shade700,
        ),
      );
    }

    return success;
  }

  Future<void> _deleteStudent(StudentModel student) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xác nhận xóa'),
          content: Text(
            'Bạn có chắc chắn muốn xóa học sinh '
            '"${student.fullName}" không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    final cubit = context.read<StudentCubit>();

    await cubit.deleteStudent(student.id);

    if (!mounted) return;

    await cubit.loadStudents(
      pageNumber: cubit.state.pageNumber,
      pageSize: cubit.state.pageSize,
      search: _searchController.text.trim(),
    );

    if (!mounted) return;

    if (cubit.state.status == StudentStatus.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Xóa học sinh thành công'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cubit.state.errorMessage ?? 'Không thể xóa học sinh'),
        ),
      );
    }
  }

  void _changePage(int page) {
    final state = context.read<StudentCubit>().state;

    if (page < 1) return;

    final totalPages = (state.totalItems / state.pageSize).ceil();

    if (page > totalPages) return;

    context.read<StudentCubit>().loadStudents(
      pageNumber: page,
      pageSize: state.pageSize,
      search: _searchController.text.trim(),
    );
  }

  Widget _buildPagination(StudentState state) {
    final totalPages = state.pageSize <= 0
        ? 0
        : (state.totalItems / state.pageSize).ceil();

    if (totalPages <= 1) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Trang trước',
            onPressed: state.pageNumber > 1
                ? () => _changePage(state.pageNumber - 1)
                : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            'Trang ${state.pageNumber} / $totalPages',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF172B4D),
            ),
          ),
          IconButton(
            tooltip: 'Trang sau',
            onPressed: state.pageNumber < totalPages
                ? () => _changePage(state.pageNumber + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(StudentState state) {
    if (state.status == StudentStatus.loading && state.students.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(60),
        child: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    if (state.status == StudentStatus.failure && state.students.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(35),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 50,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 12),
            const Text(
              'Không thể tải danh sách học sinh',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              state.errorMessage ?? 'Đã xảy ra lỗi',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () {
                context.read<StudentCubit>().loadStudents(
                  search: _searchController.text.trim(),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        if (state.status == StudentStatus.loading)
          const LinearProgressIndicator(color: primaryColor, minHeight: 2),

        if (state.status == StudentStatus.failure && state.errorMessage != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              state.errorMessage!,
              style: TextStyle(color: Colors.red.shade700, fontSize: 12),
            ),
          ),

        StudentList(
          students: state.students,
          onEdit: (student) => _openForm(student: student),
          onDelete: _deleteStudent,
        ),

        const SizedBox(height: 15),

        _buildPagination(state),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: BlocBuilder<StudentCubit, StudentState>(
          builder: (context, state) {
            return RefreshIndicator(
              color: primaryColor,
              onRefresh: () async {
                await context.read<StudentCubit>().loadStudents(
                  pageNumber: state.pageNumber,
                  pageSize: state.pageSize,
                  search: _searchController.text.trim(),
                );
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1400),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StudentHeader(onAdd: () => _openForm()),

                        const SizedBox(height: 25),

                        StudentStats(
                          totalStudents: state.totalStudents,
                          totalItems: state.totalItems,
                          displayedStudents: state.students.length,
                        ),

                        const SizedBox(height: 25),

                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Danh sách học sinh',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF172B4D),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tải lại',
                              onPressed: () {
                                context.read<StudentCubit>().loadStudents(
                                  pageNumber: state.pageNumber,
                                  pageSize: state.pageSize,
                                  search: _searchController.text.trim(),
                                );
                              },
                              icon: const Icon(
                                Icons.refresh,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        StudentSearchBar(
                          controller: _searchController,
                          onSearch: _search,
                          onClear: _clearSearch,
                        ),

                        const SizedBox(height: 18),

                        _buildContent(state),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
