import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/screens/teacher/teacher_form_dialog.dart';
import 'package:school_ma/screens/teacher/teacher_header.dart';
import 'package:school_ma/screens/teacher/teacher_list.dart';
import 'package:school_ma/screens/teacher/teacher_search_bar.dart';
import 'package:school_ma/screens/teacher/teacher_stats.dart';
import 'package:school_ma/viewmodels/teacher/teacher_cubit.dart';
import 'package:school_ma/viewmodels/teacher/teacher_state.dart';

class TeacherScreenView extends StatefulWidget {
  const TeacherScreenView({super.key});

  @override
  State<TeacherScreenView> createState() => _TeacherScreenViewState();
}

class _TeacherScreenViewState extends State<TeacherScreenView> {
  static const Color backgroundColor = Color(0xFFF5F7FB);
  static const Color primaryColor = Color(0xFF315D96);
  static const Color textColor = Color(0xFF172B4D);

  String _searchQuery = '';

  void _showAddTeacherDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider.value(
        value: context.read<TeacherCubit>(),
        child: const TeacherFormDialog(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Quản lý giáo viên',
          style: TextStyle(
            color: textColor,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: () {
              context.read<TeacherCubit>().loadTeachers();
            },
            icon: const Icon(Icons.refresh, color: primaryColor),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<TeacherCubit, TeacherState>(
          builder: (context, state) {
            final filteredTeachers = state.teachers.where((teacher) {
              final fullName = '${teacher.firstName} ${teacher.lastName}'
                  .toLowerCase();

              return fullName.contains(_searchQuery.trim().toLowerCase());
            }).toList();

            final totalTeachers = state.totalTeachers > 0
                ? state.totalTeachers
                : state.teachers.length;

            return RefreshIndicator(
              color: primaryColor,
              onRefresh: () async {
                await context.read<TeacherCubit>().loadTeachers();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TeacherHeader(onAddPressed: _showAddTeacherDialog),

                        const SizedBox(height: 22),

                        TeacherStats(
                          totalTeachers: totalTeachers,
                          filteredTeachers: filteredTeachers.length,
                        ),

                        const SizedBox(height: 22),

                        TeacherSearchBar(
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                        ),

                        const SizedBox(height: 20),

                        Row(
                          children: [
                            const Icon(
                              Icons.people_alt_outlined,
                              color: primaryColor,
                              size: 21,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Danh sách giáo viên',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              '${filteredTeachers.length} kết quả',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        if (state.status == TeacherStatus.loading &&
                            state.teachers.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: primaryColor,
                              ),
                            ),
                          )
                        else if (state.status == TeacherStatus.failure &&
                            state.teachers.isEmpty)
                          _buildError(state.errorMessage)
                        else
                          TeacherList(teachers: filteredTeachers),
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

  Widget _buildError(String message) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 45),
          const SizedBox(height: 12),
          Text(
            message.isNotEmpty
                ? message
                : 'Không tải được danh sách giáo viên.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: textColor),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              context.read<TeacherCubit>().loadTeachers();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}
