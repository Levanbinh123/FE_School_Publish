import 'package:flutter/material.dart';

import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';
import 'package:school_ma/data/models/study_period/schedule.dart';

import 'package:school_ma/screens/study_perius/component/schedule_day_column.dart';

import '../utils/schedule_time_utils.dart';

class WeeklyTimetable extends StatefulWidget {
  final List<Schedule> schedules;
  final List<StudyPeriod> periods;
  final List<ClassSessionModel> classSessions;
  final Map<int, String> days;

  final Function(Schedule schedule, ClassSessionModel? classSession)
  onScheduleTap;

  const WeeklyTimetable({
    super.key,
    required this.schedules,
    required this.periods,
    required this.classSessions,
    required this.days,
    required this.onScheduleTap,
  });

  @override
  State<WeeklyTimetable> createState() => _WeeklyTimetableState();
}

class _WeeklyTimetableState extends State<WeeklyTimetable> {
  static const double hourHeight = 80;
  static const double timeColumnWidth = 65;
  static const double dayColumnWidth = 125;

  static const Color primaryColor = Color(0xFF315D96);

  late DateTime selectedDate;

  @override
  void initState() {
    super.initState();
    selectedDate = DateUtils.dateOnly(DateTime.now());
  }

  DateTime get weekStart {
    return DateUtils.dateOnly(
      selectedDate.subtract(
        Duration(days: selectedDate.weekday - DateTime.monday),
      ),
    );
  }

  DateTime get weekEnd {
    return weekStart.add(const Duration(days: 6));
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String get monthTitle {
    if (weekStart.month == weekEnd.month && weekStart.year == weekEnd.year) {
      return 'Tháng ${weekStart.month}/${weekStart.year}';
    }

    return '${weekStart.month}/${weekStart.year} - '
        '${weekEnd.month}/${weekEnd.year}';
  }

  void _changeWeek(int amount) {
    setState(() {
      selectedDate = selectedDate.add(Duration(days: amount * 7));
    });
  }

  void _goToday() {
    setState(() {
      selectedDate = DateUtils.dateOnly(DateTime.now());
    });
  }

  ClassSessionModel? _findClassSession(int id) {
    for (final item in widget.classSessions) {
      if (item.id == id) return item;
    }
    return null;
  }

  bool _isSessionActiveOnDate(DateTime date, ClassSessionModel? session) {
    if (session == null || session.start == null || session.end == null) {
      return false;
    }

    final currentDate = DateUtils.dateOnly(date);
    final startDate = DateUtils.dateOnly(session.start!);
    final endDate = DateUtils.dateOnly(session.end!);

    return !currentDate.isBefore(startDate) && !currentDate.isAfter(endDate);
  }

  List<Schedule> _getSchedulesForDay(int day) {
    final date = weekStart.add(Duration(days: day == 0 ? 6 : day - 1));

    return widget.schedules.where((schedule) {
      if (schedule.day != day) return false;

      final session = _findClassSession(schedule.classSessionId);

      return _isSessionActiveOnDate(date, session);
    }).toList()..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  int get startMinutes {
    return ScheduleTimeUtils.getStartMinutes(widget.schedules, widget.periods);
  }

  int get endMinutes {
    return ScheduleTimeUtils.getEndMinutes(widget.schedules, widget.periods);
  }

  int get totalHours {
    final difference = endMinutes - startMinutes;

    return (difference / 60).ceil().clamp(1, 24);
  }

  Widget _buildWeekHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      color: Colors.white,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Tuần trước',
            onPressed: () => _changeWeek(-1),
            icon: const Icon(Icons.chevron_left),
            color: primaryColor,
          ),

          Expanded(
            child: Column(
              children: [
                Text(
                  monthTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF172B4D),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatDate(weekStart)} - ${_formatDate(weekEnd)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Tuần sau',
            onPressed: () => _changeWeek(1),
            icon: const Icon(Icons.chevron_right),
            color: primaryColor,
          ),

          TextButton(
            onPressed: _goToday,
            child: const Text(
              'Hôm nay',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayHeader(BuildContext context) {
    final entries = widget.days.entries.toList();

    return Row(
      children: [
        SizedBox(
          width: timeColumnWidth,
          height: 55,
          child: const Center(
            child: Text('Giờ', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),

        ...entries.map((entry) {
          final date = weekStart.add(
            Duration(days: entry.key == 0 ? 6 : entry.key - 1),
          );

          final isToday = DateUtils.isSameDay(date, DateTime.now());

          return Container(
            width: dayColumnWidth,
            height: 55,
            decoration: BoxDecoration(
              color: isToday ? primaryColor.withOpacity(0.1) : Colors.white,
              border: Border(left: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  entry.value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isToday ? primaryColor : const Color(0xFF172B4D),
                  ),
                ),
                const SizedBox(height: 3),
                Text(_formatDate(date), style: const TextStyle(fontSize: 10)),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTimeColumn(double totalHeight) {
    return SizedBox(
      width: timeColumnWidth,
      height: totalHeight,
      child: Column(
        children: List.generate(totalHours, (index) {
          final minutes = startMinutes + index * 60;
          final hour = minutes ~/ 60;

          return Container(
            height: hourHeight,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Text(
              '${hour.toString().padLeft(2, '0')}:00',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTimetableBody() {
    final double height = totalHours * hourHeight;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTimeColumn(height),

          ...widget.days.entries.map((entry) {
            final daySchedules = _getSchedulesForDay(entry.key);

            return ScheduleDayColumn(
              day: entry.key,
              schedules: daySchedules,
              classSessions: widget.classSessions,
              startMinutes: startMinutes,
              totalHours: totalHours,
              hourHeight: hourHeight,
              dayColumnWidth: dayColumnWidth,
              onScheduleTap: widget.onScheduleTap,
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = timeColumnWidth + dayColumnWidth * 7;

    return Card(
      elevation: 1,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _buildWeekHeader(context),

          Divider(height: 1, color: Colors.grey.shade200),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              child: Column(
                children: [
                  _buildDayHeader(context),

                  Divider(height: 1, color: Colors.grey.shade200),

                  SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: _buildTimetableBody(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
