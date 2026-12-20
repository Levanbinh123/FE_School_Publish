import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/crud.dart';
import '../../widgets/form_sheet.dart';

// ============================================================
// NGÀY TRONG TUẦN
// C# DayOfWeek: Sunday = 0, Monday = 1 ... Saturday = 6
// ============================================================

const _dayOptions = <Opt>[
  Opt(1, 'Thứ 2'),
  Opt(2, 'Thứ 3'),
  Opt(3, 'Thứ 4'),
  Opt(4, 'Thứ 5'),
  Opt(5, 'Thứ 6'),
  Opt(6, 'Thứ 7'),
  Opt(0, 'Chủ nhật'),
];

// ============================================================
// HÀM XỬ LÝ GIỜ
// ============================================================

String _toApiTime(dynamic value) {
  if (value == null) {
    throw const FormatException('Chưa nhập giờ.');
  }

  if (value is TimeOfDay) {
    return '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}:00';
  }

  final text = value.toString().trim();
  final parts = text.split(':');

  if (parts.length < 2) {
    throw FormatException('Định dạng giờ không hợp lệ: $value');
  }

  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  final second = parts.length >= 3 ? int.tryParse(parts[2]) ?? 0 : 0;

  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59 ||
      second < 0 ||
      second > 59) {
    throw FormatException('Định dạng giờ không hợp lệ: $value');
  }

  return '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}:'
      '${second.toString().padLeft(2, '0')}';
}

int _timeToMinutes(dynamic value) {
  try {
    final normalized = _toApiTime(value);
    final parts = normalized.split(':');

    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  } catch (_) {
    return -1;
  }
}

String _displayTime(String value) {
  try {
    final normalized = _toApiTime(value);
    return normalized.substring(0, 5);
  } catch (_) {
    return value;
  }
}

// ============================ THỜI KHÓA BIỂU ============================

class SchedulesScreen extends StatefulWidget {
  final bool embedded;

  const SchedulesScreen({super.key, this.embedded = false});

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  static const double _timeColumnWidth = 55;
  static const double _hourHeight = 65;
  static const double _minimumDayWidth = 105;

  late Future<List<ScheduleItem>> _scheduleFuture;
  late Future<List<StudyPeriodItem>> _periodFuture;

  DateTime _selectedWeek = DateTime.now();

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _loadData();
    _lifecycle = AppLifecycleListener(onResume: _reload);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _loadData() {
    _scheduleFuture = SchoolApi.instance.allSchedules();
    _periodFuture = SchoolApi.instance.studyPeriods();
  }

  Future<void> _reload() async {
    if (!mounted) return;

    setState(_loadData);

    try {
      await Future.wait([_scheduleFuture, _periodFuture]);
    } catch (_) {
      // FutureBuilder sẽ hiển thị lỗi.
    }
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

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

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
    return _timeToMinutes(value);
  }

  bool _isScheduleOnDate(ScheduleItem schedule, DateTime date) {
    return schedule.occursOn(date);
  }

  List<ScheduleItem> _schedulesOfDay(
    List<ScheduleItem> schedules,
    DateTime date,
  ) {
    final result = schedules
        .where((schedule) => _isScheduleOnDate(schedule, date))
        .toList();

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

    if (start < 0 || end < 0 || end <= start) return '';

    final matched = periods.where((period) {
      final periodStart = _minutes(period.startTime);
      final periodEnd = _minutes(period.endTime);

      return periodStart >= 0 &&
          periodEnd > periodStart &&
          periodStart < end &&
          periodEnd > start;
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
      ...periods
          .where((p) => p.isActive)
          .map((e) => _minutes(e.startTime))
          .where((e) => e >= 0),
      ...schedules.map((e) => _minutes(e.startTime)).where((e) => e >= 0),
    ];

    if (values.isEmpty) return 7;

    final min = values.reduce(math.min);

    return (min ~/ 60).clamp(6, 22);
  }

  int _maxHour(List<ScheduleItem> schedules, List<StudyPeriodItem> periods) {
    final values = <int>[
      ...periods
          .where((p) => p.isActive)
          .map((e) => _minutes(e.endTime))
          .where((e) => e >= 0),
      ...schedules.map((e) => _minutes(e.endTime)).where((e) => e >= 0),
    ];

    if (values.isEmpty) return 21;

    final max = values.reduce(math.max);

    return ((max + 59) ~/ 60).clamp(7, 23);
  }

  // ============================================================
  // FORM THÊM / SỬA LỊCH
  // ============================================================

  Future<bool?> _form(BuildContext context, {ScheduleItem? schedule}) async {
    late final List<AdminClassSession> sessions;
    late final List<StudyPeriodItem> periods;

    try {
      final api = SchoolApi.instance;
      final (classes, terms) =
          await (api.allClassSessions(), api.classOpeningSessions()).wait;
      final termIds = terms.map((term) => term.id).toSet();
      final today = DateTime.now();
      sessions = classes
          .where((item) => item.canSchedule(termIds, today))
          .toList();
      periods =
          (await SchoolApi.instance.studyPeriods())
              .where((p) => p.isActive)
              .toList()
            ..sort((a, b) => a.periodNumber.compareTo(b.periodNumber));
    } catch (e) {
      if (context.mounted) {
        showSnack(context, '$e', error: true);
      }
      return false;
    }

    if (!context.mounted) return false;

    if (schedule != null &&
        !sessions.any((item) => item.id == schedule.classSessionId)) {
      showSnack(
        context,
        'Lịch đã khóa. Chỉ sửa được lịch của lớp đã xác nhận và chưa bắt đầu dạy.',
        error: true,
      );
      return false;
    }

    if (sessions.isEmpty || periods.isEmpty) {
      showSnack(
        context,
        sessions.isEmpty
            ? 'Chưa có lớp đã xác nhận thuộc học kỳ còn hiệu lực để xếp lịch.'
            : 'Cần có tiết học đang sử dụng trước khi xếp lịch.',
        error: true,
      );
      return false;
    }

    int? startId;
    int? endId;

    if (schedule != null) {
      final scheduleStart = _minutes(schedule.startTime);
      final scheduleEnd = _minutes(schedule.endTime);

      final startPeriod = periods.where((period) {
        return _minutes(period.startTime) == scheduleStart;
      }).firstOrNull;

      final endPeriod = periods.where((period) {
        return _minutes(period.endTime) == scheduleEnd;
      }).firstOrNull;

      startId = startPeriod?.id;
      endId = endPeriod?.id;

      if (startId == null || endId == null) {
        showSnack(
          context,
          'Không tìm thấy tiết học tương ứng với lịch cũ. '
          'Hãy kiểm tra danh sách tiết học đang sử dụng.',
          error: true,
        );
        return false;
      }
    }

    final periodOptions = [
      for (final period in periods)
        Opt(
          period.id,
          '${period.name} '
          '(${_displayTime(period.startTime)}-${_displayTime(period.endTime)})',
        ),
    ];

    final value = await showFormSheet(
      context,
      title: schedule == null ? 'Thêm lịch học' : 'Sửa lịch học',
      fields: [
        FieldSpec(
          'cs',
          'Lớp học phần',
          kind: FieldKind.dropdown,
          initial: schedule?.classSessionId,
          enabled: schedule == null,
          options: [
            for (final session in sessions)
              Opt(session.id, '${session.subjectName} • ${session.className}'),
          ],
        ),
        FieldSpec(
          'day',
          'Thứ',
          kind: FieldKind.dropdown,
          initial: schedule?.day,
          options: _dayOptions,
        ),
        FieldSpec(
          'sp',
          'Từ tiết',
          kind: FieldKind.dropdown,
          initial: startId,
          options: periodOptions,
        ),
        FieldSpec(
          'ep',
          'Đến tiết',
          kind: FieldKind.dropdown,
          initial: endId,
          options: periodOptions,
        ),
      ],
      validate: (v) {
        final cs = v['cs'];
        final day = v['day'];
        final sp = v['sp'];
        final ep = v['ep'];

        if (cs == null || day == null || sp == null || ep == null) {
          return 'Vui lòng nhập đầy đủ thông tin lịch học.';
        }

        final startPeriod = periods.where((p) => p.id == sp).firstOrNull;
        final endPeriod = periods.where((p) => p.id == ep).firstOrNull;

        if (startPeriod == null || endPeriod == null) {
          return 'Không tìm thấy tiết học đã chọn.';
        }

        final start = _minutes(startPeriod.startTime);
        final end = _minutes(endPeriod.endTime);

        if (start < 0 || end < 0) {
          return 'Giờ của tiết học không hợp lệ.';
        }

        if (end <= start) {
          return 'Tiết kết thúc phải sau tiết bắt đầu.';
        }

        if (endPeriod.periodNumber < startPeriod.periodNumber) {
          return 'Tiết kết thúc không được trước tiết bắt đầu.';
        }

        return null;
      },
    );

    if (value == null || !context.mounted) return false;

    final classSessionId = value['cs'] as int?;
    final day = value['day'] as int?;
    final startPeriodId = value['sp'] as int?;
    final endPeriodId = value['ep'] as int?;

    if (classSessionId == null ||
        day == null ||
        startPeriodId == null ||
        endPeriodId == null) {
      showSnack(context, 'Dữ liệu lịch học không hợp lệ.', error: true);
      return false;
    }

    return runAction(
      context,
      () => schedule == null
          ? SchoolApi.instance.createSchedule(
              classSessionId: classSessionId,
              day: day,
              startPeriodId: startPeriodId,
              endPeriodId: endPeriodId,
            )
          : SchoolApi.instance.updateSchedule(
              schedule.id,
              classSessionId: classSessionId,
              day: day,
              startPeriodId: startPeriodId,
              endPeriodId: endPeriodId,
            ),
      success: schedule == null ? 'Đã thêm lịch học.' : 'Đã cập nhật lịch học.',
    );
  }

  Future<void> _addSchedule() async {
    final result = await _form(context);

    if (result == true && mounted) {
      await _reload();
    }
  }

  Future<void> _editSchedule(ScheduleItem schedule) async {
    final result = await _form(context, schedule: schedule);

    if (result == true && mounted) {
      await _reload();
    }
  }

  Future<void> _deleteSchedule(ScheduleItem schedule) async {
    final confirmed = await confirmDialog(
      context,
      'Xoá lịch học',
      'Xoá lịch ${schedule.dayName} '
          '${schedule.startTime}-${schedule.endTime} '
          'của "${schedule.subjectName}"?',
      okText: 'Xoá',
    );

    if (!confirmed || !mounted) return;

    final result = await runAction(
      context,
      () => SchoolApi.instance.deleteSchedule(schedule.id),
      success: 'Đã xoá lịch học.',
    );

    if (result && mounted) {
      await _reload();
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: widget.embedded
          ? null
          : AppBar(title: const Text('Thời khoá biểu')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addSchedule,
        icon: const Icon(Icons.add),
        label: const Text('Thêm lịch'),
      ),
      body: FutureBuilder<List<ScheduleItem>>(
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
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildCalendarSection(context, schedules, periods),
                          const SizedBox(height: 22),
                          _buildScheduleListSection(
                            context,
                            schedules,
                            periods,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (periodSnapshot.hasError) _buildPeriodWarning(context),
                  if (periodSnapshot.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(minHeight: 2),
                ],
              );
            },
          );
        },
      ),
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
                      'Quản lý lịch học các lớp học phần',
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
                      'Thứ 2 đến Chủ nhật',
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
  // CALENDAR
  // ============================================================

  Widget _buildCalendarSection(
    BuildContext context,
    List<ScheduleItem> schedules,
    List<StudyPeriodItem> periods,
  ) {
    final theme = Theme.of(context);
    final minHour = _minHour(schedules, periods);
    final maxHour = _maxHour(schedules, periods);

    final timelineHeight = math.max(
      _hourHeight,
      (maxHour - minHour) * _hourHeight,
    );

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
                final calendarWidth = math.max(
                  constraints.maxWidth,
                  _timeColumnWidth + 7 * _minimumDayWidth,
                );

                final dayWidth = (calendarWidth - _timeColumnWidth) / 7;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: calendarWidth,
                    child: Column(
                      children: [
                        _buildDayHeaders(context, dayWidth),
                        SizedBox(
                          height: timelineHeight,
                          child: Stack(
                            children: [
                              _buildGridBackground(
                                context,
                                minHour,
                                maxHour,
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
                      ],
                    ),
                  ),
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
            SizedBox(
              width: dayWidth,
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
    double dayWidth,
  ) {
    final theme = Theme.of(context);
    final lineColor = theme.dividerColor.withValues(alpha: 0.55);

    final totalHeight = (maxHour - minHour) * _hourHeight;

    return SizedBox(
      height: totalHeight,
      child: Stack(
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
      ),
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

    if (start < 0 || end <= start) {
      return const SizedBox.shrink();
    }

    final top = ((start - minHour * 60) / 60) * _hourHeight;

    final duration = (end - start).clamp(30, 24 * 60);

    final height = ((duration / 60) * _hourHeight)
        .clamp(40.0, 10000.0)
        .toDouble();

    final color = _cardColor(day);
    final accent = _accentColor(day);
    final periodText = _periodLabel(schedule, periods);

    return Positioned(
      left: _timeColumnWidth + day * dayWidth + 2,
      top: top + 2,
      width: dayWidth - 4,
      height: height - 4,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: () => _showScheduleActions(schedule),
          borderRadius: BorderRadius.circular(5),
          child: Container(
            padding: const EdgeInsets.all(4),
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
                      '${_displayTime(schedule.startTime)} - '
                      '${_displayTime(schedule.endTime)}',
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

  Color _cardColor(int index) {
    const colors = [
      Color(0xFFF0F0F0),
      Color(0xFFE7F6EF),
      Color(0xFFFFF1DF),
      Color(0xFFEDEDED),
      Color(0xFFFFEAF0),
      Color(0xFFF2F2F2),
      Color(0xFFF2F2E5),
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

  // ============================================================
  // DANH SÁCH LỊCH HỌC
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
          _buildEmptyList(context)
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
                  color: _cardColor(index),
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
                    if (schedule.teacherName.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'GV: ${schedule.teacherName}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Thao tác',
                onSelected: (value) {
                  if (value == 'edit') {
                    _editSchedule(schedule);
                  } else if (value == 'delete') {
                    _deleteSchedule(schedule);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 9),
                        Text('Sửa lịch'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red, size: 19),
                        SizedBox(width: 9),
                        Text('Xóa lịch', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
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
                '${_displayTime(schedule.startTime)} - '
                '${_displayTime(schedule.endTime)}',
              ),
              if (periodText.isNotEmpty)
                _infoItem(context, Icons.schedule_rounded, periodText),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            'Thời gian áp dụng: '
            '${_formatDate(schedule.startDate)} - '
            '${_formatDate(schedule.endDate)}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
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

  Future<void> _showScheduleActions(ScheduleItem schedule) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  schedule.subjectName,
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${schedule.className} • '
                  '${schedule.dayName} • '
                  '${_displayTime(schedule.startTime)}-'
                  '${_displayTime(schedule.endTime)}',
                ),
                const SizedBox(height: 15),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Sửa lịch học'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _editSchedule(schedule);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Xóa lịch học',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _deleteSchedule(schedule);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyList(BuildContext context) {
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
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CẢNH BÁO / LỖI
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
              'Không tải được danh sách tiết học. '
              'Lịch vẫn hiển thị theo giờ.',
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

// ============================ TIẾT HỌC ============================

class StudyPeriodsScreen extends StatelessWidget {
  final bool embedded;

  const StudyPeriodsScreen({super.key, this.embedded = false});

  Future<bool?> _form(BuildContext context, {StudyPeriodItem? p}) async {
    final v = await showFormSheet(
      context,
      title: p == null ? 'Thêm tiết học' : 'Sửa tiết học',
      fields: [
        FieldSpec('name', 'Tên tiết (vd: Tiết 1)', initial: p?.name),
        FieldSpec(
          'no',
          'Thứ tự trong ngày',
          kind: FieldKind.integer,
          initial: p?.periodNumber,
          min: 1,
          max: 30,
        ),
        FieldSpec(
          'start',
          'Giờ bắt đầu',
          kind: FieldKind.time,
          initial: p?.startTime,
        ),
        FieldSpec(
          'end',
          'Giờ kết thúc',
          kind: FieldKind.time,
          initial: p?.endTime,
        ),
        FieldSpec(
          'active',
          'Đang sử dụng',
          kind: FieldKind.switchBox,
          initial: p?.isActive ?? true,
          required: false,
        ),
      ],
      validate: (v) {
        try {
          final start = _toApiTime(v['start']);
          final end = _toApiTime(v['end']);

          if (_timeToMinutes(start) < 0 || _timeToMinutes(end) < 0) {
            return 'Định dạng giờ không hợp lệ.';
          }

          if (_timeToMinutes(end) <= _timeToMinutes(start)) {
            return 'Giờ kết thúc phải sau giờ bắt đầu.';
          }

          if ((v['name']?.toString().trim() ?? '').isEmpty) {
            return 'Vui lòng nhập tên tiết học.';
          }

          if (v['no'] == null) {
            return 'Vui lòng nhập thứ tự tiết học.';
          }

          return null;
        } catch (_) {
          return 'Vui lòng nhập giờ bắt đầu và giờ kết thúc hợp lệ.';
        }
      },
    );

    if (v == null || !context.mounted) return false;

    late final String startTime;
    late final String endTime;

    try {
      startTime = _toApiTime(v['start']);
      endTime = _toApiTime(v['end']);
    } catch (e) {
      showSnack(context, '$e', error: true);
      return false;
    }

    final name = v['name']?.toString().trim() ?? '';
    final periodNumber = v['no'] as int?;
    final isActive = v['active'] as bool? ?? true;

    if (periodNumber == null) {
      showSnack(context, 'Thứ tự tiết học không hợp lệ.', error: true);
      return false;
    }

    return runAction(
      context,
      () => p == null
          ? SchoolApi.instance.createStudyPeriod(
              name,
              periodNumber,
              startTime,
              endTime,
              isActive,
            )
          : SchoolApi.instance.updateStudyPeriod(
              p.id,
              name,
              periodNumber,
              startTime,
              endTime,
              isActive,
            ),
      success: p == null ? 'Đã thêm tiết học.' : 'Đã cập nhật tiết học.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return CrudListScreen<StudyPeriodItem>(
      embedded: embedded,
      title: 'Tiết học',
      load: () async {
        final list = await SchoolApi.instance.studyPeriods();

        list.sort((a, b) => a.periodNumber.compareTo(b.periodNumber));

        return list;
      },
      emptyText: 'Chưa có tiết học',
      rowOf: (p) => RowView(
        p.name,
        subtitle: '${_displayTime(p.startTime)} - ${_displayTime(p.endTime)}',
        icon: Icons.schedule,
        badge: p.isActive
            ? StatusChip('Đang dùng', Colors.green.shade700)
            : StatusChip('Tạm ngưng', Colors.grey.shade700),
      ),
      onAdd: (c) => _form(c),
      actions: [
        RowAction<StudyPeriodItem>('Sửa', Icons.edit, (c, p) => _form(c, p: p)),
        RowAction<StudyPeriodItem>('Xoá', Icons.delete, (c, p) async {
          if (!await confirmDialog(
            c,
            'Xoá tiết học',
            'Xoá "${p.name}"?',
            okText: 'Xoá',
          )) {
            return false;
          }

          if (!c.mounted) return false;

          return runAction(
            c,
            () => SchoolApi.instance.deleteStudyPeriod(p.id),
            success: 'Đã xoá tiết học.',
          );
        }, danger: true),
      ],
    );
  }
}
