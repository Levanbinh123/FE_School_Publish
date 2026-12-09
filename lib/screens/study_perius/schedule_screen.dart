import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/study_period/schedule.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';
import 'package:school_ma/data/models/major/major_subject_model.dart';

import 'package:school_ma/screens/study_perius/component/schedule_create_form.dart';
import 'package:school_ma/screens/study_perius/component/schedule_detail_sheet.dart';
import 'package:school_ma/screens/study_perius/component/weekly_timetable.dart';

import 'package:school_ma/viewmodels/class/class_session_cubit.dart';
import 'package:school_ma/viewmodels/class/class_session_state.dart';

import 'package:school_ma/viewmodels/study_period/schedule_cubit.dart';
import 'package:school_ma/viewmodels/study_period/schedule_state.dart';

import 'package:school_ma/viewmodels/major/major_subject_cubit.dart';
import 'package:school_ma/viewmodels/major/major_subject_state.dart';

import 'utils/schedule_time_utils.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const Color backgroundColor = Color(0xFFF5F7FB);
  static const Color primaryColor = Color(0xFF315D96);
  static const Color textColor = Color(0xFF172B4D);

  static const Map<int, String> days = {
    1: 'Thứ 2',
    2: 'Thứ 3',
    3: 'Thứ 4',
    4: 'Thứ 5',
    5: 'Thứ 6',
    6: 'Thứ 7',
    0: 'Chủ nhật',
  };

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<ScheduleCubit>().loadData();
      context.read<ClassSessionCubit>().loadInitial();
      context.read<MajorSubjectCubit>().loadAll();
    });
  }

  // =========================================================
  // GET CLASS SESSIONS
  // =========================================================

  List<ClassSessionModel> _getClassSessions(ClassSessionState state) {
    if (state is ClassSessionLoaded) {
      return state.sessions;
    }

    if (state is ClassSessionActionSuccess) {
      return state.sessions;
    }

    return [];
  }

  // =========================================================
  // GET MAJOR SUBJECTS
  // =========================================================

  List<MajorSubjectModel> _getMajorSubjects(MajorSubjectState state) {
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

  // =========================================================
  // FIND CLASS SESSION
  // =========================================================

  ClassSessionModel? _findClassSession(
    int classSessionId,
    List<ClassSessionModel> classSessions,
  ) {
    for (final item in classSessions) {
      if (item.id == classSessionId) {
        return item;
      }
    }

    return null;
  }

  // =========================================================
  // FIND MAJOR SUBJECT
  // =========================================================

  MajorSubjectModel? _findMajorSubject(
    int subjectId,
    List<MajorSubjectModel> majorSubjects,
  ) {
    for (final item in majorSubjects) {
      if (item.subjectId == subjectId) {
        return item;
      }
    }

    return null;
  }

  // =========================================================
  // REFRESH
  // =========================================================

  Future<void> _refreshData() async {
    await Future.wait([
      context.read<ScheduleCubit>().loadData(),
      context.read<ClassSessionCubit>().loadInitial(),
      context.read<MajorSubjectCubit>().loadAll(),
    ]);
  }

  // =========================================================
  // CREATE FORM
  // =========================================================

  void _openCreateForm(
    List<ClassSessionModel> classSessions,
    List<StudyPeriod> periods,
  ) {
    if (classSessions.isEmpty) {
      _showMessage('Chưa có lớp học phần. Vui lòng tạo lớp học phần trước.');
      return;
    }

    final activePeriods = periods.where((p) => p.isActive).toList();

    if (activePeriods.isEmpty) {
      _showMessage('Chưa có tiết học hoạt động.');
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ScheduleCreateForm(
            classSessions: classSessions,
            periods: activePeriods,
            onSubmit: _createSchedule,
          ),
        );
      },
    );
  }

  // =========================================================
  // CREATE SCHEDULE
  // =========================================================

  Future<bool> _createSchedule(
    int classSessionId,
    int day,
    int startPeriodId,
    int endPeriodId,
  ) async {
    final periods = context.read<ScheduleCubit>().state.studyPeriods;

    StudyPeriod? startPeriod;
    StudyPeriod? endPeriod;

    for (final period in periods) {
      if (period.id == startPeriodId) {
        startPeriod = period;
      }

      if (period.id == endPeriodId) {
        endPeriod = period;
      }
    }

    if (startPeriod == null || endPeriod == null) {
      _showMessage('Không tìm thấy tiết học đã chọn.');
      return false;
    }

    final start = ScheduleTimeUtils.toMinutes(startPeriod.startTime);

    final end = ScheduleTimeUtils.toMinutes(endPeriod.endTime);

    if (start >= end) {
      _showMessage('Tiết bắt đầu không được sau tiết kết thúc.');
      return false;
    }

    return context.read<ScheduleCubit>().createSchedule(
      classSessionId: classSessionId,
      day: day,
      startPeriodId: startPeriodId,
      endPeriodId: endPeriodId,
    );
  }

  // =========================================================
  // DETAIL
  // =========================================================

  void _showScheduleDetail(Schedule schedule, ClassSessionModel? classSession) {
    ScheduleDetailSheet.show(
      context: context,
      schedule: schedule,
      classSession: classSession,
      dayName: days[schedule.day] ?? 'Không xác định',
      onDelete: () async {
        await context.read<ScheduleCubit>().deleteSchedule(schedule.id);
      },
    );
  }

  // =========================================================
  // MESSAGE
  // =========================================================

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  // =========================================================
  // FORMAT DATE
  // =========================================================

  String _formatDate(DateTime? date) {
    if (date == null) return 'Chưa có';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScheduleCubit, ScheduleState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        _showMessage(state.message!);
      },
      builder: (context, state) {
        return BlocBuilder<ClassSessionCubit, ClassSessionState>(
          builder: (context, classState) {
            final classSessions = _getClassSessions(classState);

            return BlocBuilder<MajorSubjectCubit, MajorSubjectState>(
              builder: (context, majorState) {
                final majorSubjects = _getMajorSubjects(majorState);

                return Scaffold(
                  backgroundColor: backgroundColor,
                  appBar: AppBar(
                    backgroundColor: Colors.white,
                    surfaceTintColor: Colors.white,
                    elevation: 0,
                    title: const Text(
                      'Thời khóa biểu',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    actions: [
                      IconButton(
                        tooltip: 'Tải lại',
                        onPressed: _refreshData,
                        icon: const Icon(Icons.refresh, color: primaryColor),
                      ),
                      const SizedBox(width: 12),
                    ],
                  ),
                  body: _buildBody(
                    state,
                    classState,
                    classSessions,
                    majorState,
                    majorSubjects,
                  ),
                  floatingActionButton: FloatingActionButton.extended(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    tooltip: 'Tạo lịch học',
                    onPressed:
                        state.status == ScheduleStatus.submitting ||
                            classState is ClassSessionLoading
                        ? null
                        : () {
                            _openCreateForm(classSessions, state.studyPeriods);
                          },
                    icon: const Icon(Icons.add),
                    label: const Text('Tạo lịch học'),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // =========================================================
  // BODY
  // =========================================================

  Widget _buildBody(
    ScheduleState state,
    ClassSessionState classState,
    List<ClassSessionModel> classSessions,
    MajorSubjectState majorState,
    List<MajorSubjectModel> majorSubjects,
  ) {
    if (state.status == ScheduleStatus.loading && state.schedules.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: primaryColor),
      );
    }

    if (classState is ClassSessionLoading && classSessions.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: primaryColor),
      );
    }

    if (state.status == ScheduleStatus.failure && state.schedules.isEmpty) {
      return _buildError(state.message);
    }

    return RefreshIndicator(
      color: primaryColor,
      onRefresh: _refreshData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          _buildHeader(state.schedules.length),

          const SizedBox(height: 22),

          _buildSectionTitle(
            'Thời khóa biểu theo tuần',
            Icons.calendar_view_week,
          ),

          const SizedBox(height: 12),

          WeeklyTimetable(
            schedules: state.schedules,
            periods: state.studyPeriods,
            classSessions: classSessions,
            days: days,
            onScheduleTap: _showScheduleDetail,
          ),

          const SizedBox(height: 26),

          _buildSectionTitle(
            'Danh sách lịch học theo ngành',
            Icons.account_tree_outlined,
          ),

          const SizedBox(height: 12),

          if (state.schedules.isEmpty)
            _buildEmptyState()
          else if (majorState is MajorSubjectLoading && majorSubjects.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: primaryColor),
              ),
            )
          else if (majorState is MajorSubjectError && majorSubjects.isEmpty)
            Text(
              'Không tải được danh sách ngành: ${majorState.message}',
              style: const TextStyle(color: Colors.red),
            )
          else
            _buildSchedulesByMajor(
              state.schedules,
              classSessions,
              majorSubjects,
            ),

          if (state.status == ScheduleStatus.failure)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                state.message ?? 'Không tải được dữ liệu.',
                style: const TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader(int total) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: primaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quản lý thời khóa biểu',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Theo dõi và sắp xếp lịch học trong tuần.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                '$total',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const Text(
                'Lịch học',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================
  // SECTION TITLE
  // =========================================================

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: primaryColor, size: 21),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // GROUP SCHEDULES BY MAJOR
  // =========================================================

  Map<String, List<Schedule>> _groupSchedulesByMajor({
    required List<Schedule> schedules,
    required List<ClassSessionModel> classSessions,
    required List<MajorSubjectModel> majorSubjects,
  }) {
    final Map<String, List<Schedule>> grouped = {};

    for (final schedule in schedules) {
      final classSession = _findClassSession(
        schedule.classSessionId,
        classSessions,
      );

      if (classSession == null) {
        grouped.putIfAbsent('Chưa xác định ngành', () => []);

        grouped['Chưa xác định ngành']!.add(schedule);
        continue;
      }

      final matchedMajor = _findMajorSubject(
        classSession.subjectId,
        majorSubjects,
      );

      final majorName =
          matchedMajor != null && matchedMajor.majorName.trim().isNotEmpty
          ? matchedMajor.majorName
          : 'Chưa xác định ngành';

      grouped.putIfAbsent(majorName, () => []);
      grouped[majorName]!.add(schedule);
    }

    return grouped;
  }

  // =========================================================
  // SCHEDULES BY MAJOR
  // =========================================================

  Widget _buildSchedulesByMajor(
    List<Schedule> schedules,
    List<ClassSessionModel> classSessions,
    List<MajorSubjectModel> majorSubjects,
  ) {
    final grouped = _groupSchedulesByMajor(
      schedules: schedules,
      classSessions: classSessions,
      majorSubjects: majorSubjects,
    );

    if (grouped.isEmpty) {
      return _buildEmptyState();
    }

    final majorNames = grouped.keys.toList()..sort();

    return Column(
      children: majorNames.map((majorName) {
        final majorSchedules = List<Schedule>.from(grouped[majorName]!);

        majorSchedules.sort((a, b) {
          final dayCompare = a.day.compareTo(b.day);

          if (dayCompare != 0) return dayCompare;

          return a.startTime.compareTo(b.startTime);
        });

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE6EBF2)),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: true,
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 5,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.school_outlined, color: primaryColor),
              ),
              title: Text(
                majorName,
                style: const TextStyle(
                  color: textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${majorSchedules.length} lịch học',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              children: majorSchedules.map((schedule) {
                final classSession = _findClassSession(
                  schedule.classSessionId,
                  classSessions,
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildScheduleCard(schedule, classSession),
                );
              }).toList(),
            ),
          ),
        );
      }).toList(),
    );
  }

  // =========================================================
  // SCHEDULE CARD
  // =========================================================

  Widget _buildScheduleCard(
    Schedule schedule,
    ClassSessionModel? classSession,
  ) {
    final subjectName =
        classSession?.subjectName ??
        'Môn học #${classSession?.subjectId ?? schedule.classSessionId}';

    final className =
        classSession?.className ?? 'Lớp học phần #${schedule.classSessionId}';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          _showScheduleDetail(schedule, classSession);
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE6EBF2)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TIME
              Container(
                width: 82,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 7,
                ),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: primaryColor,
                      size: 19,
                    ),
                    const SizedBox(height: 7),
                    Text(
                      schedule.startTime,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 3),
                      child: Text('-', style: TextStyle(color: Colors.grey)),
                    ),
                    Text(
                      schedule.endTime,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // INFORMATION
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subjectName,
                      style: const TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),

                    _smallInfo(Icons.groups_outlined, className),

                    const SizedBox(height: 6),

                    _smallInfo(
                      Icons.calendar_today_outlined,
                      days[schedule.day] ?? 'Không xác định',
                    ),

                    const SizedBox(height: 6),

                    _smallInfo(
                      Icons.date_range_outlined,
                      '${_formatDate(classSession?.start)}'
                      ' - ${_formatDate(classSession?.end)}',
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 4),

              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // SMALL INFO
  // =========================================================

  Widget _smallInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 15, color: Colors.grey.shade600),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // EMPTY
  // =========================================================

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 45,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          const Text(
            'Chưa có lịch học nào.',
            style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
          ),
          const SizedBox(height: 5),
          Text(
            'Nhấn nút Tạo lịch học để thêm lịch mới.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // ERROR
  // =========================================================

  Widget _buildError(String? message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(
              message ?? 'Không tải được thời khóa biểu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: _refreshData,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
