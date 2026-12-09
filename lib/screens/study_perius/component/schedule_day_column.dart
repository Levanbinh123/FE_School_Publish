import 'package:flutter/material.dart';

import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/study_period/schedule.dart';
import 'package:school_ma/screens/study_perius/component/schedule_block.dart';

import '../utils/schedule_time_utils.dart';

class ScheduleDayColumn extends StatelessWidget {
  final int day;
  final List<Schedule> schedules;
  final List<ClassSessionModel> classSessions;

  final int startMinutes;
  final int totalHours;
  final double hourHeight;
  final double dayColumnWidth;

  final Function(Schedule schedule, ClassSessionModel? classSession)
  onScheduleTap;

  const ScheduleDayColumn({
    super.key,
    required this.day,
    required this.schedules,
    required this.classSessions,
    required this.startMinutes,
    required this.totalHours,
    required this.hourHeight,
    required this.dayColumnWidth,
    required this.onScheduleTap,
  });

  ClassSessionModel? _findClassSession(int id) {
    for (final item in classSessions) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final daySchedules = schedules
        .where((schedule) => schedule.day == day)
        .toList();

    return SizedBox(
      width: dayColumnWidth,
      height: totalHours * hourHeight,
      child: Stack(
        children: [
          // Đường kẻ ngang theo giờ.
          Column(
            children: List.generate(totalHours, (index) {
              return Container(
                height: hourHeight,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade300),
                    left: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
              );
            }),
          ),

          // Các lịch học trong ngày.
          ...daySchedules.map((schedule) {
            final start = ScheduleTimeUtils.toMinutes(schedule.startTime);

            final end = ScheduleTimeUtils.toMinutes(schedule.endTime);

            final top = (start - startMinutes) / 60 * hourHeight;

            final height = (end - start) / 60 * hourHeight;

            final classSession = _findClassSession(schedule.classSessionId);

            return Positioned(
              top: top,
              left: 3,
              right: 3,
              height: height > 24 ? height : 24,
              child: ScheduleBlock(
                schedule: schedule,
                classSession: classSession,
                onTap: () {
                  onScheduleTap(schedule, classSession);
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
