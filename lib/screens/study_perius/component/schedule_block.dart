import 'package:flutter/material.dart';

import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/study_period/schedule.dart';

import '../utils/schedule_time_utils.dart';

class ScheduleBlock extends StatelessWidget {
  final Schedule schedule;
  final ClassSessionModel? classSession;
  final VoidCallback onTap;

  const ScheduleBlock({
    super.key,
    required this.schedule,
    required this.classSession,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.blue.shade100,
      Colors.green.shade100,
      Colors.orange.shade100,
      Colors.purple.shade100,
      Colors.teal.shade100,
      Colors.pink.shade100,
    ];

    final color = colors[schedule.classSessionId % colors.length];

    final subjectName = classSession?.subjectName?.isNotEmpty == true
        ? classSession!.subjectName!
        : 'Môn ${schedule.subjectId ?? ""}';

    final className =
        classSession?.className ?? 'Lớp ${schedule.classSessionId}';

    final teacherName = classSession?.homeroomTeacherName;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subjectName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  className,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                ),

                Text(
                  '${ScheduleTimeUtils.format(schedule.startTime)}'
                  ' - '
                  '${ScheduleTimeUtils.format(schedule.endTime)}',
                  maxLines: 1,
                  style: const TextStyle(fontSize: 10),
                ),

                if (teacherName != null && teacherName.isNotEmpty)
                  Text(
                    teacherName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
