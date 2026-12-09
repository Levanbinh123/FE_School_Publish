import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/session/session_model.dart';
import 'package:school_ma/data/models/subject/subject.dart';
import 'package:school_ma/data/models/teacher/teacher_model.dart';

import 'package:school_ma/data/repositories/class_session_repository.dart';
import 'package:school_ma/data/services/class_session_service.dart';

import 'package:school_ma/screens/class_session/class_session_form_dialog.dart';

import 'package:school_ma/viewmodels/class/class_cubit.dart';
import 'package:school_ma/viewmodels/class/class_state.dart';
import 'package:school_ma/viewmodels/class/class_session_cubit.dart';
import 'package:school_ma/viewmodels/class/class_session_state.dart';

import 'package:school_ma/viewmodels/session/session_cubit.dart';
import 'package:school_ma/viewmodels/session/session_state.dart';

import 'package:school_ma/viewmodels/subject/subject_cubit.dart';
import 'package:school_ma/viewmodels/subject/subject_state.dart';

import 'package:school_ma/viewmodels/teacher/teacher_cubit.dart';
import 'package:school_ma/viewmodels/teacher/teacher_state.dart';

class ClassSessionScreen extends StatelessWidget {
  const ClassSessionScreen({super.key});

  static const Color primary = Color(0xFF315D96);
  static const Color background = Color(0xFFF5F7FB);
  static const Color heading = Color(0xFF172B4D);

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ClassSessionCubit>(
      create: (_) => ClassSessionCubit(
        ClassSessionRepository(
          ClassSessionService(baseUrl: 'http://192.168.10.7:5000'),
        ),
      )..loadInitial(),
      child: const _ClassSessionView(),
    );
  }
}

class _ClassSessionView extends StatefulWidget {
  const _ClassSessionView();

  @override
  State<_ClassSessionView> createState() => _ClassSessionViewState();
}

class _ClassSessionViewState extends State<_ClassSessionView> {
  bool _openingDialog = false;

  static const Color primary = Color(0xFF315D96);
  static const Color background = Color(0xFFF5F7FB);
  static const Color heading = Color(0xFF172B4D);

  // =========================================================
  // CREATE
  // =========================================================

  Future<void> _showCreateDialog() async {
    if (_openingDialog) return;

    setState(() => _openingDialog = true);

    try {
      final classCubit = context.read<ClassCubit>();
      final sessionCubit = context.read<SessionCubit>();
      final subjectCubit = context.read<SubjectCubit>();
      final teacherCubit = context.read<TeacherCubit>();

      if (classCubit.state.classes.isEmpty ||
          classCubit.state.status == ClassStatus.initial) {
        await classCubit.getClasses();
      }

      if (sessionCubit.state is SessionInitial ||
          sessionCubit.state is SessionError) {
        await sessionCubit.getAllSessions();
      }

      final subjectState = subjectCubit.state;

      if (subjectState is SubjectInitial || subjectState is SubjectError) {
        await subjectCubit.loadSubjects();
      }

      if (teacherCubit.state.teachers.isEmpty ||
          teacherCubit.state.status == TeacherStatus.initial) {
        await teacherCubit.loadTeachers();
      }

      if (!mounted) return;

      final classState = classCubit.state;
      final sessionState = sessionCubit.state;
      final currentSubjectState = subjectCubit.state;
      final teacherState = teacherCubit.state;

      final List<ClassModel> classes = classState.status == ClassStatus.success
          ? classState.classes
          : [];

      final List<SessionModel> sessions = sessionState is SessionLoaded
          ? sessionState.sessions
          : [];

      List<Subject> subjects = [];

      if (currentSubjectState is SubjectLoaded) {
        subjects = currentSubjectState.subjects;
      } else if (currentSubjectState is SubjectSuccess) {
        subjects = currentSubjectState.subjects;
      }

      final List<TeacherModel> teachers =
          teacherState.status == TeacherStatus.success
          ? teacherState.teachers
          : [];

      if (classes.isEmpty || subjects.isEmpty || sessions.isEmpty) {
        final messages = <String>[];

        if (classes.isEmpty) messages.add('lớp học');
        if (subjects.isEmpty) messages.add('môn học');
        if (sessions.isEmpty) messages.add('học kỳ');

        _showMessage(
          'Chưa tải được danh sách ${messages.join(', ')}. '
          'Vui lòng kiểm tra API và thử lại.',
        );

        return;
      }

      final result = await showDialog<CreateClassSessionData>(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          return ClassSessionFormDialog(
            classes: classes,
            subjects: subjects,
            sessions: sessions,
            teachers: teachers,
            selectedClassId: _selectedClassId(),
          );
        },
      );

      if (!mounted || result == null) return;

      await context.read<ClassSessionCubit>().createClassSession(
        classId: result.classId,
        subjectId: result.subjectId,
        sessionId: result.sessionId,
        homeroomTeacherId: result.homeroomTeacherId,
        hasAttendance: result.hasAttendance,
        totalSessions: result.totalSessions,
        minStudents: result.minStudents,
        maxStudents: result.maxStudents,
        start: result.start,
        end: result.end,
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Không thể tạo lớp học phần: $e');
    } finally {
      if (mounted) {
        setState(() => _openingDialog = false);
      }
    }
  }

  int? _selectedClassId() {
    final state = context.read<ClassSessionCubit>().state;

    if (state is ClassSessionLoaded) {
      return state.selectedClassId;
    }

    if (state is ClassSessionActionSuccess) {
      return state.selectedClassId;
    }

    return null;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: heading,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClassSessionCubit, ClassSessionState>(
      listener: (context, state) {
        if (state is ClassSessionError) {
          _showMessage(state.message);
        }

        if (state is ClassSessionActionSuccess) {
          _showMessage(state.message);
        }
      },
      builder: (context, state) {
        final List<ClassSessionModel> sessions;

        if (state is ClassSessionLoaded) {
          sessions = state.sessions;
        } else if (state is ClassSessionActionSuccess) {
          sessions = state.sessions;
        } else {
          sessions = [];
        }

        final isLoading =
            state is ClassSessionLoading || state is ClassSessionActionLoading;

        return Scaffold(
          backgroundColor: background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: heading,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Quản lý lớp học phần',
              style: TextStyle(
                color: heading,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Tải lại',
                onPressed: isLoading
                    ? null
                    : () {
                        context.read<ClassSessionCubit>().loadInitial();
                      },
                icon: const Icon(Icons.refresh),
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            elevation: 3,
            onPressed: _openingDialog || isLoading ? null : _showCreateDialog,
            icon: const Icon(Icons.add),
            label: const Text(
              'Tạo lớp học phần',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          body: _buildBody(context, state, sessions, isLoading),
        );
      },
    );
  }

  // =========================================================
  // BODY
  // =========================================================

  Widget _buildBody(
    BuildContext context,
    ClassSessionState state,
    List<ClassSessionModel> sessions,
    bool isLoading,
  ) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: primary));
    }

    if (state is ClassSessionError) {
      return _buildError(state.message);
    }

    return RefreshIndicator(
      color: primary,
      onRefresh: () async {
        await context.read<ClassSessionCubit>().loadInitial();
      },
      child: sessions.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [const SizedBox(height: 100), _buildEmpty()],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
              children: [
                _buildSummary(sessions.length),
                const SizedBox(height: 24),
                const Text(
                  'Danh sách lớp học phần',
                  style: TextStyle(
                    color: heading,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                ...sessions.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildClassSessionCard(
                      context,
                      entry.value,
                      entry.key + 1,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // =========================================================
  // SUMMARY
  // =========================================================

  Widget _buildSummary(int count) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.15),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.school_outlined,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng số lớp học phần',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                SizedBox(height: 5),
                Text(
                  'Quản lý và theo dõi lớp học phần',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // EMPTY
  // =========================================================

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.school_outlined,
                size: 46,
                color: primary,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Chưa có lớp học phần',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: heading,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nhấn nút bên dưới để tạo lớp học phần mới.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // ERROR
  // =========================================================

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 54, color: Colors.redAccent),
            const SizedBox(height: 14),
            const Text(
              'Không thể tải dữ liệu',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: heading,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                context.read<ClassSessionCubit>().loadInitial();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // CLASS SESSION CARD
  // =========================================================

  Widget _buildClassSessionCard(
    BuildContext context,
    ClassSessionModel item,
    int index,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EDF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.menu_book_outlined, color: primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.subjectName ?? 'Môn học #${item.subjectId}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: heading,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lớp học phần $index',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusBadge(item.hasAttendance),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1, color: Color(0xFFE8EDF5)),
            ),
            _infoRow(
              Icons.groups_outlined,
              'Lớp',
              item.className ?? 'Lớp #${item.classId}',
            ),
            _infoRow(
              Icons.calendar_month_outlined,
              'Học kỳ',
              'Học kỳ #${item.sessionId}',
            ),
            _infoRow(
              Icons.event_available_outlined,
              'Ngày bắt đầu',
              item.start != null ? _formatDate(item.start!) : 'Chưa có dữ liệu',
            ),
            _infoRow(
              Icons.event_busy_outlined,
              'Ngày kết thúc',
              item.end != null ? _formatDate(item.end!) : 'Chưa có dữ liệu',
            ),
            _infoRow(
              Icons.person_outline,
              'Giáo viên',
              item.homeroomTeacherName ?? 'Chưa phân công',
            ),
            _infoRow(
              Icons.event_note_outlined,
              'Tổng số buổi',
              '${item.totalSessions}',
            ),
            _infoRow(
              Icons.people_outline,
              'Sinh viên tối thiểu',
              '${item.minStudents}',
            ),
            _infoRow(
              Icons.groups_2_outlined,
              'Sinh viên tối đa',
              '${item.maxStudents}',
            ),
            _infoRow(
              Icons.fact_check_outlined,
              'Điểm danh',
              item.hasAttendance ? 'Có' : 'Không',
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(bool hasAttendance) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: hasAttendance
            ? const Color(0xFFE7F5ED)
            : const Color(0xFFF1F2F4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        hasAttendance ? 'Có điểm danh' : 'Không điểm danh',
        style: TextStyle(
          color: hasAttendance ? const Color(0xFF278653) : Colors.grey.shade700,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: heading,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
