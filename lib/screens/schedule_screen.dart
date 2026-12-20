import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/school_api.dart';

class ScheduleScreen extends StatefulWidget {
  final bool teacher;
  final bool isVisible;

  final ValueChanged<int>? onOpenAssignments;
  final ValueChanged<ScheduleItem>? onOpenClassLearning;
  final ValueChanged<ScheduleItem>? onOpenAttendance;

  const ScheduleScreen({
    super.key,
    required this.teacher,
    this.isVisible = true,
    this.onOpenAssignments,
    this.onOpenClassLearning,
    this.onOpenAttendance,
  });

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const double _timeColumnWidth = 55;
  static const double _hourHeight = 65;

  late Future<List<ScheduleItem>> _scheduleFuture;
  late Future<List<StudyPeriodItem>> _periodFuture;

  DateTime _selectedWeek = DateTime.now();

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _loadData();
    _lifecycle = AppLifecycleListener(onResume: () {
      if (widget.isVisible) _reload();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ScheduleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // IndexedStack giữ trang cũ khi đổi mục. Lấy lại lịch khi quay về.
    if (widget.isVisible && !oldWidget.isVisible) _loadData();
  }

  void _loadData() {
    _scheduleFuture = widget.teacher
        ? SchoolApi.instance.myTeachingSchedule()
        : SchoolApi.instance.mySchedule();

    _periodFuture = SchoolApi.instance.studyPeriods();
  }

  Future<void> _reload() async {
    setState(_loadData);

    try {
      await Future.wait([_scheduleFuture, _periodFuture]);
    } catch (_) {}
  }

  DateTime get _monday {
    final date = DateUtils.dateOnly(_selectedWeek);
    return date.subtract(Duration(days: date.weekday - 1));
  }

  DateTime _dateOfDay(int index) {
    return _monday.add(Duration(days: index));
  }

  void _previousWeek() {
    setState(() {
      _selectedWeek = _selectedWeek.subtract(const Duration(days: 7));
    });
  }

  void _nextWeek() {
    setState(() {
      _selectedWeek = _selectedWeek.add(const Duration(days: 7));
    });
  }

  void _goToToday() {
    setState(() {
      _selectedWeek = DateTime.now();
    });
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _formatDate(DateTime date) {
    return '${_twoDigits(date.day)}/${_twoDigits(date.month)}';
  }

  String _formatWeekRange() {
    final start = _monday;
    final end = start.add(const Duration(days: 6));

    return '${_formatDate(start)} - ${_formatDate(end)}/${end.year}';
  }

  String _weekdayName(DateTime date) {
    const names = [
      'Thứ 2',
      'Thứ 3',
      'Thứ 4',
      'Thứ 5',
      'Thứ 6',
      'Thứ 7',
      'Chủ nhật',
    ];

    return names[date.weekday - 1];
  }

  int _minutes(String value) {
    final parts = value.split(':');

    if (parts.length < 2) return 0;

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;

    return hour * 60 + minute;
  }

  bool _isScheduleOnDate(ScheduleItem schedule, DateTime date) {
    return schedule.occursOn(date);
  }

  List<ScheduleItem> _schedulesOfDay(
    List<ScheduleItem> schedules,
    DateTime date,
  ) {
    final result = schedules.where((e) => _isScheduleOnDate(e, date)).toList();

    result.sort(
      (a, b) => _minutes(a.startTime).compareTo(_minutes(b.startTime)),
    );

    return result;
  }

  List<ScheduleItem> _schedulesOfWeek(List<ScheduleItem> schedules) {
    final result = <ScheduleItem>[];

    for (int i = 0; i < 7; i++) {
      result.addAll(_schedulesOfDay(schedules, _dateOfDay(i)));
    }

    return result;
  }

  String _periodLabel(ScheduleItem schedule, List<StudyPeriodItem> periods) {
    final start = _minutes(schedule.startTime);
    final end = _minutes(schedule.endTime);

    final matched = periods.where((period) {
      final periodStart = _minutes(period.startTime);
      final periodEnd = _minutes(period.endTime);

      return periodStart < end && periodEnd > start;
    }).toList();

    if (matched.isEmpty) return '';

    matched.sort((a, b) => a.periodNumber.compareTo(b.periodNumber));

    final first = matched.first.periodNumber;
    final last = matched.last.periodNumber;

    if (first == last) return 'Tiết $first';

    return 'Tiết $first - $last';
  }

  int _minHour(List<ScheduleItem> schedules, List<StudyPeriodItem> periods) {
    final values = <int>[
      ...periods.map((e) => _minutes(e.startTime)),
      ...schedules.map((e) => _minutes(e.startTime)),
    ];

    if (values.isEmpty) return 7;

    final min = values.reduce((a, b) => a < b ? a : b);
    return (min ~/ 60).clamp(6, 22);
  }

  int _maxHour(List<ScheduleItem> schedules, List<StudyPeriodItem> periods) {
    final values = <int>[
      ...periods.map((e) => _minutes(e.endTime)),
      ...schedules.map((e) => _minutes(e.endTime)),
    ];

    if (values.isEmpty) return 21;

    final max = values.reduce((a, b) => a > b ? a : b);
    return ((max + 59) ~/ 60).clamp(7, 23);
  }

  bool _canOpen(ScheduleItem schedule) {
    if (schedule.classSessionId <= 0) return false;

    if (widget.teacher) {
      return widget.onOpenClassLearning != null ||
          widget.onOpenAttendance != null ||
          widget.onOpenAssignments != null;
    }

    return widget.onOpenClassLearning != null ||
        widget.onOpenAssignments != null;
  }

  void _openSchedule(ScheduleItem schedule) {
    if (!_canOpen(schedule)) return;

    if (widget.teacher) {
      if (widget.onOpenClassLearning != null) {
        widget.onOpenClassLearning!(schedule);
      } else if (widget.onOpenAttendance != null) {
        widget.onOpenAttendance!(schedule);
      } else if (widget.onOpenAssignments != null) {
        widget.onOpenAssignments!(schedule.classSessionId);
      }
    } else {
      if (widget.onOpenClassLearning != null) {
        widget.onOpenClassLearning!(schedule);
      } else if (widget.onOpenAssignments != null) {
        widget.onOpenAssignments!(schedule.classSessionId);
      }
    }
  }

  Color _cardColor(BuildContext context, int index) {
    final colors = [
      const Color(0xFFF0F0F0),
      const Color(0xFFE7F6EF),
      const Color(0xFFFFF1DF),
      const Color(0xFFEDEDED),
      const Color(0xFFFFEAF0),
      const Color(0xFFF2F2F2),
      const Color(0xFFF2F2E5),
    ];

    return colors[index % colors.length];
  }

  Color _accentColor(int index) {
    const colors = [
      Color(0xFF404040),
      Color(0xFF29966B),
      Color(0xFFD18A28),
      Color(0xFF404040),
      Color(0xFFD45E83),
      Color(0xFF696969),
      Color(0xFF828B38),
    ];

    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ScheduleItem>>(
      future: _scheduleFuture,
      builder: (context, scheduleSnapshot) {
        if (scheduleSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (scheduleSnapshot.hasError) {
          return _errorView(
            'Không thể tải thời khóa biểu.\n${scheduleSnapshot.error}',
          );
        }

        final schedules = scheduleSnapshot.data ?? [];

        return FutureBuilder<List<StudyPeriodItem>>(
          future: _periodFuture,
          builder: (context, periodSnapshot) {
            final periods = periodSnapshot.data ?? [];

            return Column(
              children: [
                _buildToolbar(context, schedules),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCalendarSection(context, schedules, periods),
                        const SizedBox(height: 22),
                        _buildScheduleListSection(context, schedules, periods),
                      ],
                    ),
                  ),
                ),
                if (periodSnapshot.hasError) _buildPeriodWarning(context),
              ],
            );
          },
        );
      },
    );
  }

  // ============================================================
  // TOOLBAR
  // ============================================================

  Widget _buildToolbar(BuildContext context, List<ScheduleItem> schedules) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final weekSchedules = _schedulesOfWeek(schedules);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5)),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calendar_month_rounded,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thời khóa biểu',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.teacher
                          ? 'Quản lý lịch giảng dạy'
                          : 'Theo dõi lịch học',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      '${weekSchedules.length}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    Text(
                      'Buổi học',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              IconButton(
                onPressed: _previousWeek,
                tooltip: 'Tuần trước',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _formatWeekRange(),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Lịch từ thứ 2 đến chủ nhật',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _nextWeek,
                tooltip: 'Tuần sau',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right),
              ),
              const SizedBox(width: 5),
              OutlinedButton(
                onPressed: _goToToday,
                child: const Text('Hôm nay'),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: _reload,
                tooltip: 'Tải lại',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CALENDAR SECTION
  // ============================================================

  Widget _buildCalendarSection(
    BuildContext context,
    List<ScheduleItem> schedules,
    List<StudyPeriodItem> periods,
  ) {
    final theme = Theme.of(context);
    final minHour = _minHour(schedules, periods);
    final maxHour = _maxHour(schedules, periods);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_view_week_rounded,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Lịch học trong tuần',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '7 ngày',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(14),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final dayWidth = (constraints.maxWidth - _timeColumnWidth) / 7;

                final timelineHeight = (maxHour - minHour) * _hourHeight;

                return Column(
                  children: [
                    _buildDayHeaders(context, dayWidth),
                    SizedBox(
                      height: timelineHeight,
                      child: SingleChildScrollView(
                        child: SizedBox(
                          height: timelineHeight,
                          child: Stack(
                            children: [
                              _buildGridBackground(
                                context,
                                minHour,
                                maxHour,
                                constraints.maxWidth,
                                timelineHeight,
                                dayWidth,
                              ),
                              _buildScheduleCards(
                                context,
                                schedules,
                                periods,
                                minHour,
                                dayWidth,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayHeaders(BuildContext context, double dayWidth) {
    final theme = Theme.of(context);
    final today = DateUtils.dateOnly(DateTime.now());

    const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return Container(
      height: 57,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _timeColumnWidth,
            child: Center(
              child: Text(
                'GIỜ',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          for (int i = 0; i < 7; i++)
            Expanded(
              child: _buildDayHeader(context, _dateOfDay(i), today, labels[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildDayHeader(
    BuildContext context,
    DateTime date,
    DateTime today,
    String label,
  ) {
    final theme = Theme.of(context);
    final isToday = DateUtils.isSameDay(date, today);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: isToday
            ? colorScheme.primaryContainer.withValues(alpha: 0.5)
            : null,
        border: Border(left: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: isToday
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 25,
            height: 25,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isToday ? colorScheme.primary : null,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${date.day}',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: isToday ? colorScheme.onPrimary : colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridBackground(
    BuildContext context,
    int minHour,
    int maxHour,
    double totalWidth,
    double timelineHeight,
    double dayWidth,
  ) {
    final theme = Theme.of(context);
    final lineColor = theme.dividerColor.withValues(alpha: 0.55);

    return Stack(
      children: [
        for (int day = 0; day < 7; day++)
          Positioned(
            left: _timeColumnWidth + day * dayWidth,
            top: 0,
            bottom: 0,
            width: dayWidth,
            child: Container(
              decoration: BoxDecoration(
                color: day.isOdd
                    ? theme.colorScheme.surfaceContainerLow.withValues(
                        alpha: 0.3,
                      )
                    : Colors.transparent,
                border: Border(left: BorderSide(color: lineColor)),
              ),
            ),
          ),
        for (int hour = minHour; hour <= maxHour; hour++)
          Positioned(
            top: (hour - minHour) * _hourHeight,
            left: 0,
            right: 0,
            child: Container(height: 1, color: lineColor),
          ),
        for (int hour = minHour; hour < maxHour; hour++)
          Positioned(
            left: 0,
            top: (hour - minHour) * _hourHeight - 8,
            width: _timeColumnWidth - 5,
            child: Text(
              '${_twoDigits(hour)}:00',
              textAlign: TextAlign.right,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildScheduleCards(
    BuildContext context,
    List<ScheduleItem> schedules,
    List<StudyPeriodItem> periods,
    int minHour,
    double dayWidth,
  ) {
    return Stack(
      children: [
        for (int day = 0; day < 7; day++)
          for (final schedule in _schedulesOfDay(schedules, _dateOfDay(day)))
            _buildScheduleCard(
              context,
              schedule,
              periods,
              day,
              minHour,
              dayWidth,
            ),
      ],
    );
  }

  Widget _buildScheduleCard(
    BuildContext context,
    ScheduleItem schedule,
    List<StudyPeriodItem> periods,
    int day,
    int minHour,
    double dayWidth,
  ) {
    final theme = Theme.of(context);
    final start = _minutes(schedule.startTime);
    final end = _minutes(schedule.endTime);

    final top = ((start - minHour * 60) / 60) * _hourHeight;
    final duration = (end - start).clamp(30, 24 * 60);

    final height = ((duration / 60) * _hourHeight)
        .clamp(40.0, 10000.0)
        .toDouble();

    final canOpen = _canOpen(schedule);
    final periodText = _periodLabel(schedule, periods);

    final color = _cardColor(context, day);
    final accent = _accentColor(day);

    return Positioned(
      left: _timeColumnWidth + day * dayWidth + 2,
      top: top + 2,
      width: dayWidth - 4,
      height: height - 4,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: canOpen ? () => _openSchedule(schedule) : null,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border(left: BorderSide(color: accent, width: 3)),
            ),
            child: ClipRect(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    schedule.subjectName.isEmpty
                        ? 'Môn học'
                        : schedule.subjectName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  if (height >= 60)
                    Text(
                      '${schedule.startTime} - ${schedule.endTime}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 8,
                        color: Colors.black87,
                      ),
                    ),
                  if (periodText.isNotEmpty && height >= 82)
                    Text(
                      periodText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SCHEDULE LIST
  // ============================================================

  Widget _buildScheduleListSection(
    BuildContext context,
    List<ScheduleItem> schedules,
    List<StudyPeriodItem> periods,
  ) {
    final theme = Theme.of(context);
    final weekSchedules = _schedulesOfWeek(schedules);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.view_list_rounded,
              color: theme.colorScheme.primary,
              size: 21,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Danh sách lịch học',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              '${weekSchedules.length} lịch',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),

        if (weekSchedules.isEmpty)
          _buildEmptyList()
        else
          ...List.generate(weekSchedules.length, (index) {
            final schedule = weekSchedules[index];

            final date = _findScheduleDate(schedule);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildScheduleListCard(
                context,
                schedule,
                periods,
                date,
                index,
              ),
            );
          }),
      ],
    );
  }

  DateTime _findScheduleDate(ScheduleItem schedule) {
    for (int i = 0; i < 7; i++) {
      final date = _dateOfDay(i);

      if (_isScheduleOnDate(schedule, date)) {
        return date;
      }
    }

    return _monday;
  }

  Widget _buildScheduleListCard(
    BuildContext context,
    ScheduleItem schedule,
    List<StudyPeriodItem> periods,
    DateTime date,
    int index,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final canOpen = _canOpen(schedule);
    final periodText = _periodLabel(schedule, periods);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: _cardColor(context, index),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: _accentColor(index),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.subjectName.isEmpty
                          ? 'Chưa có tên môn học'
                          : schedule.subjectName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      schedule.className.isEmpty
                          ? 'Lớp học phần'
                          : schedule.className,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (canOpen)
                Icon(
                  Icons.open_in_new_rounded,
                  color: colorScheme.primary,
                  size: 18,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _infoItem(
                context,
                Icons.calendar_today_rounded,
                '${_weekdayName(date)}, ${_formatDate(date)}',
              ),
              _infoItem(
                context,
                Icons.access_time_rounded,
                '${schedule.startTime} - ${schedule.endTime}',
              ),
              if (periodText.isNotEmpty)
                _infoItem(context, Icons.schedule_rounded, periodText),
            ],
          ),
          if (canOpen) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: _buildActionButton(context, schedule),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoItem(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: theme.colorScheme.primary),
        const SizedBox(width: 5),
        Text(
          text,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(BuildContext context, ScheduleItem schedule) {
    if (widget.teacher) {
      if (widget.onOpenClassLearning != null) {
        return FilledButton.icon(
          onPressed: () => _openSchedule(schedule),
          icon: const Icon(Icons.school_rounded, size: 17),
          label: const Text('Quản lý lớp học'),
        );
      }

      if (widget.onOpenAttendance != null) {
        return FilledButton.icon(
          onPressed: () => _openSchedule(schedule),
          icon: const Icon(Icons.fact_check_rounded, size: 17),
          label: const Text('Điểm danh'),
        );
      }

      if (widget.onOpenAssignments != null) {
        return FilledButton.icon(
          onPressed: () => _openSchedule(schedule),
          icon: const Icon(Icons.assignment_rounded, size: 17),
          label: const Text('Bài tập'),
        );
      }
    } else {
      if (widget.onOpenClassLearning != null) {
        return FilledButton.icon(
          onPressed: () => _openSchedule(schedule),
          icon: const Icon(Icons.school_rounded, size: 17),
          label: const Text('Chi tiết lớp học'),
        );
      }

      if (widget.onOpenAssignments != null) {
        return FilledButton.icon(
          onPressed: () => _openSchedule(schedule),
          icon: const Icon(Icons.assignment_rounded, size: 17),
          label: const Text('Xem bài tập'),
        );
      }
    }

    return const SizedBox.shrink();
  }

  Widget _buildEmptyList() {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 38,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 9),
          Text(
            'Không có lịch học trong tuần này',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hãy chuyển sang tuần khác để xem lịch.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // WARNINGS / ERRORS
  // ============================================================

  Widget _buildPeriodWarning(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: colorScheme.errorContainer.withValues(alpha: 0.45),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 17,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Không tải được danh sách tiết học. Lịch vẫn hiển thị theo giờ.',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(onPressed: _reload, child: const Text('Thử lại')),
        ],
      ),
    );
  }

  Widget _errorView(String message) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colorScheme.errorContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 45, color: colorScheme.error),
              const SizedBox(height: 12),
              Text(
                'Không thể tải thời khóa biểu',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử tải lại'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
