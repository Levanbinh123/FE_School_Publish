import 'package:flutter/material.dart';

import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/study_period/schedule.dart';

import '../utils/schedule_time_utils.dart';

class ScheduleDetailSheet {
  static void show({
    required BuildContext context,
    required Schedule schedule,
    required ClassSessionModel? classSession,
    required String dayName,
    required Future<void> Function() onDelete,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                classSession?.subjectName ?? 'Môn học',
                style: Theme.of(context).textTheme.titleLarge,
              ),

              const SizedBox(height: 16),

              _detailRow(Icons.calendar_today, 'Ngày học', dayName),

              _detailRow(
                Icons.access_time,
                'Thời gian',
                '${ScheduleTimeUtils.format(schedule.startTime)}'
                    ' - '
                    '${ScheduleTimeUtils.format(schedule.endTime)}',
              ),

              _detailRow(
                Icons.class_,
                'Lớp',
                classSession?.className ??
                    'Lớp học phần ${schedule.classSessionId}',
              ),

              _detailRow(
                Icons.book,
                'Môn học',
                classSession?.subjectName ??
                    'Môn học ID: ${schedule.subjectId ?? "Chưa có"}',
              ),

              _detailRow(
                Icons.person,
                'Giáo viên',
                classSession?.homeroomTeacherName ?? 'Chưa có thông tin',
              ),

              _detailRow(
                Icons.confirmation_number,
                'Lớp học phần ID',
                '${schedule.classSessionId}',
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Xóa lịch học'),
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: sheetContext,
                      builder: (dialogContext) {
                        return AlertDialog(
                          title: const Text('Xóa lịch học?'),
                          content: const Text(
                            'Bạn có chắc muốn xóa lịch học này?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(dialogContext, false);
                              },
                              child: const Text('Hủy'),
                            ),
                            FilledButton(
                              onPressed: () {
                                Navigator.pop(dialogContext, true);
                              },
                              child: const Text('Xóa'),
                            ),
                          ],
                        );
                      },
                    );

                    if (confirmed != true) return;

                    if (sheetContext.mounted) {
                      Navigator.pop(sheetContext);
                    }

                    await onDelete();
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _detailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 12),
          Text('$title: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
