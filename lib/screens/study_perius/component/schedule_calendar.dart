import 'package:flutter/material.dart';

import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';
import 'package:school_ma/data/models/study_period/schedule.dart';

class ScheduleCalendar extends StatefulWidget {
  final List<Schedule> schedules;
  final List<ClassSessionModel> classSessions;
  final List<StudyPeriod> periods;
  final void Function(Schedule, ClassSessionModel?) onScheduleTap;

  const ScheduleCalendar({
    super.key,
    required this.schedules,
    required this.classSessions,
    required this.periods,
    required this.onScheduleTap,
  });

  @override
  State<ScheduleCalendar> createState() => _ScheduleCalendarState();
}

class _ScheduleCalendarState extends State<ScheduleCalendar> {
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  static const double hourHeight = 72;
  static const double dayWidth = 150;
  static const double timeWidth = 55;

  DateTime get weekStart => DateUtils.dateOnly(
    _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1)),
  );

  DateTime get weekEnd => weekStart.add(const Duration(days: 6));

  int _dayValue(DateTime date) =>
      date.weekday == DateTime.sunday ? 0 : date.weekday;

  String _dateText(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}';

  String _timeText(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;

  ClassSessionModel? _findSession(int id) {
    for (final item in widget.classSessions) {
      if (item.id == id) return item;
    }
    return null;
  }

  DateTime? _parseTime(String value) {
    try {
      final parts = value.split(':');
      return DateTime(2020, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
    } catch (_) {
      return null;
    }
  }

  int get _firstHour {
    final times = widget.periods
        .where((p) => p.isActive)
        .map((p) => _parseTime(p.startTime))
        .whereType<DateTime>()
        .toList();

    if (times.isEmpty) return 6;

    times.sort((a, b) => a.compareTo(b));
    return times.first.hour;
  }

  int get _lastHour {
    final times = widget.periods
        .where((p) => p.isActive)
        .map((p) => _parseTime(p.endTime))
        .whereType<DateTime>()
        .toList();

    if (times.isEmpty) return 18;

    times.sort((a, b) => a.compareTo(b));
    final last = times.last;

    return last.minute > 0 ? last.hour + 1 : last.hour;
  }

  bool _isInSession(DateTime date, ClassSessionModel? session) {
    if (session == null || session.start == null || session.end == null) {
      return false;
    }

    final current = DateUtils.dateOnly(date);
    final start = DateUtils.dateOnly(session.start!);
    final end = DateUtils.dateOnly(session.end!);

    return !current.isBefore(start) && !current.isAfter(end);
  }

  List<Schedule> _schedulesForDay(DateTime date) {
    return widget.schedules.where((schedule) {
      if (schedule.day != _dayValue(date)) return false;

      final session = _findSession(schedule.classSessionId);
      return _isInSession(date, session);
    }).toList()..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  double _timeToOffset(String time) {
    final parsed = _parseTime(time);
    if (parsed == null) return 0;

    final minutes = parsed.hour * 60 + parsed.minute;
    return (minutes - _firstHour * 60) / 60 * hourHeight;
  }

  double _durationHeight(String start, String end) {
    final startTime = _parseTime(start);
    final endTime = _parseTime(end);

    if (startTime == null || endTime == null) return 40;

    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;

    return ((endMinutes - startMinutes) / 60 * hourHeight).clamp(30.0, 1000.0);
  }

  void _changeWeek(int amount) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: amount * 7));
    });
  }

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          onPressed: () => _changeWeek(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                '${_dateText(weekStart)} - ${_dateText(weekEnd)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Tháng ${weekStart.month}/${weekStart.year}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => _changeWeek(1),
          icon: const Icon(Icons.chevron_right),
        ),
        TextButton(
          onPressed: () {
            setState(() {
              _selectedDate = DateUtils.dateOnly(DateTime.now());
            });
          },
          child: const Text('Hôm nay'),
        ),
      ],
    );
  }

  Widget _buildDayHeaders() {
    const days = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'CN'];

    return Row(
      children: [
        const SizedBox(width: timeWidth),
        ...List.generate(7, (index) {
          final date = weekStart.add(Duration(days: index));
          final today = DateUtils.isSameDay(date, DateTime.now());

          return Container(
            width: dayWidth,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: today
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surface,
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              children: [
                Text(
                  days[index],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(_dateText(date)),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTimeGrid() {
    final first = _firstHour;
    final last = _lastHour > first ? _lastHour : first + 1;
    final totalHeight = (last - first) * hourHeight;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: timeWidth,
          height: totalHeight,
          child: Column(
            children: List.generate(last - first, (index) {
              return SizedBox(
                height: hourHeight,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Text(
                    '${(first + index).toString().padLeft(2, '0')}:00',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              );
            }),
          ),
        ),
        ...List.generate(7, (dayIndex) {
          final date = weekStart.add(Duration(days: dayIndex));
          final schedules = _schedulesForDay(date);

          return SizedBox(
            width: dayWidth,
            height: totalHeight,
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Column(
                  children: List.generate(last - first, (_) {
                    return Container(
                      height: hourHeight,
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: Theme.of(context).dividerColor,
                          ),
                          left: BorderSide(
                            color: Theme.of(context).dividerColor,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                ...schedules.map((schedule) {
                  final session = _findSession(schedule.classSessionId);

                  final top = _timeToOffset(schedule.startTime);
                  final height = _durationHeight(
                    schedule.startTime,
                    schedule.endTime,
                  );

                  final colors = [
                    Colors.blue.shade100,
                    Colors.green.shade100,
                    Colors.orange.shade100,
                    Colors.purple.shade100,
                    Colors.teal.shade100,
                    Colors.pink.shade100,
                  ];

                  final color = colors[schedule.classSessionId % colors.length];

                  return Positioned(
                    top: top,
                    left: 3,
                    right: 3,
                    height: height,
                    child: Material(
                      color: color,
                      borderRadius: BorderRadius.circular(7),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(7),
                        onTap: () => widget.onScheduleTap(schedule, session),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                session?.subjectName ?? 'Môn học',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                session?.className ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10),
                              ),
                              Text(
                                '${_timeText(schedule.startTime)} - '
                                '${_timeText(schedule.endTime)}',
                                style: const TextStyle(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            children: [
              _buildDayHeaders(),
              SingleChildScrollView(child: _buildTimeGrid()),
            ],
          ),
        ),
      ],
    );
  }
}
