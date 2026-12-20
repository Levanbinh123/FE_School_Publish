import 'package:flutter/material.dart';
import 'package:school_app_admin/widgets/common.dart';

import '../../core/models.dart';
import 'teacher_assignments_screen.dart';
import 'teacher_attendance_screen.dart';

class TeacherClassLearningScreen extends StatefulWidget {
  final ScheduleItem schedule;

  const TeacherClassLearningScreen({super.key, required this.schedule});

  @override
  State<TeacherClassLearningScreen> createState() =>
      _TeacherClassLearningScreenState();
}

class _TeacherClassLearningScreenState extends State<TeacherClassLearningScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  ScheduleItem get schedule => widget.schedule;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        // THÔNG TIN LỚP HỌC PHẦN
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(bottom: BorderSide(color: colors.outlineVariant)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.menu_book_outlined,
                      color: colors.primary,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          schedule.subjectName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          schedule.className,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 10,
                children: [
                  _info(Icons.calendar_today_outlined, schedule.dayName),
                  _info(
                    Icons.access_time,
                    '${schedule.startTime} - ${schedule.endTime}',
                  ),
                  _info(
                    Icons.date_range_outlined,
                    '${fmtDate(schedule.startDate)} - '
                    '${fmtDate(schedule.endDate)}',
                  ),
                ],
              ),
            ],
          ),
        ),

        // TAB BÀI TẬP VÀ ĐIỂM DANH
        Material(
          color: colors.surface,
          child: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(icon: Icon(Icons.assignment_outlined), text: 'Bài tập'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Điểm danh'),
            ],
          ),
        ),

        // NỘI DUNG
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              TeacherAssignmentsScreen(
                key: ValueKey('assignments_${schedule.classSessionId}'),
                classSessionId: schedule.classSessionId,
              ),
              TeacherAttendanceScreen(
                key: ValueKey('attendance_${schedule.id}'),
                schedule: schedule,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _info(IconData icon, String value) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colors.primary),
        const SizedBox(width: 6),
        Text(
          value,
          style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}
