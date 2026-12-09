import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

class TeacherAttendanceScreen extends StatefulWidget {
  final ScheduleItem schedule;

  const TeacherAttendanceScreen({super.key, required this.schedule});

  @override
  State<TeacherAttendanceScreen> createState() =>
      _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState extends State<TeacherAttendanceScreen> {
  late DateTime _date;

  List<AttendanceStudent>? _students;

  bool _loading = false;
  bool _saving = false;

  String? _error;

  ScheduleItem get _schedule => widget.schedule;

  @override
  void initState() {
    super.initState();

    _date = _getNextLessonDate(_schedule);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadStudents();
      }
    });
  }

  DateTime _dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  DateTime _getNextLessonDate(ScheduleItem schedule) {
    final today = _dateOnly(DateTime.now());

    final start = _dateOnly(schedule.startDate);
    final end = _dateOnly(schedule.endDate);

    final base = today.isBefore(start) ? start : today;

    final daysUntilLesson = (schedule.day - base.weekday) % 7;

    final lessonDate = base.add(Duration(days: daysUntilLesson));

    if (lessonDate.isAfter(end)) {
      return end;
    }

    return lessonDate;
  }

  bool get _isLessonDateToday {
    return _dateOnly(DateTime.now()) == _date;
  }

  bool get _isWithinClassPeriod {
    final today = _dateOnly(DateTime.now());

    return !today.isBefore(_dateOnly(_schedule.startDate)) &&
        !today.isAfter(_dateOnly(_schedule.endDate));
  }

  bool get _canTakeAttendance {
    return _isLessonDateToday && _isWithinClassPeriod && !_loading && !_saving;
  }

  String get _attendanceStatus {
    if (!_isWithinClassPeriod) {
      return 'Ngoài thời gian học';
    }

    if (_date.isAfter(_dateOnly(DateTime.now()))) {
      return 'Chưa đến ngày học';
    }

    if (_date.isBefore(_dateOnly(DateTime.now()))) {
      return 'Đã qua ngày học';
    }

    return 'Đang trong ngày học';
  }

  Future<void> _loadStudents() async {
    if (_loading) return;

    setState(() {
      _loading = true;
      _error = null;
      _students = null;
    });

    try {
      final list = await SchoolApi.instance.studentsForAttendance(
        _schedule.id,
        _date,
      );

      if (!mounted) return;

      setState(() {
        _students = list;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    final students = _students;

    if (students == null || students.isEmpty) return;

    if (!_canTakeAttendance) {
      showSnack(
        context,
        'Chỉ được điểm danh đúng ngày học của buổi này.',
        error: true,
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final message = await SchoolApi.instance.saveBulkAttendance(
        _schedule.id,
        _date,
        students,
      );

      if (!mounted) return;

      showSnack(context, message);
    } on ApiException catch (e) {
      if (mounted) {
        showSnack(context, e.message, error: true);
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, e.toString(), error: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _editNote(AttendanceStudent student) async {
    final controller = TextEditingController(text: student.note);

    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Ghi chú - ${student.studentName}'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Nhập ghi chú...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (value != null && mounted) {
      setState(() {
        student.note = value;
      });
    }
  }

  int get _presentCount {
    return _students?.where((e) => e.present).length ?? 0;
  }

  int get _absentCount {
    return (_students?.length ?? 0) - _presentCount;
  }

  // ============================================================
  // THÔNG TIN BUỔI HỌC
  // ============================================================

  Widget _buildScheduleHeader() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.school_outlined, color: colors.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _schedule.subjectName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _infoRow(Icons.class_outlined, 'Lớp học phần', _schedule.className),
          const SizedBox(height: 7),
          _infoRow(Icons.calendar_today_outlined, 'Ngày học', fmtDate(_date)),
          const SizedBox(height: 7),
          _infoRow(
            Icons.event_repeat_outlined,
            'Lịch học',
            '${_schedule.dayName} '
                '${_schedule.startTime} - ${_schedule.endTime}',
          ),
          const SizedBox(height: 7),
          _infoRow(
            Icons.date_range_outlined,
            'Thời gian lớp',
            '${fmtDate(_schedule.startDate)} - '
                '${fmtDate(_schedule.endDate)}',
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: colors.primary),
        const SizedBox(width: 8),
        SizedBox(
          width: 90,
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            softWrap: true,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // TRẠNG THÁI
  // ============================================================

  Widget _buildStatus() {
    final colors = Theme.of(context).colorScheme;
    final canTake = _canTakeAttendance;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: canTake
            ? Colors.green.withValues(alpha: 0.08)
            : colors.errorContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            canTake ? Icons.check_circle_outline : Icons.info_outline,
            color: canTake ? Colors.green : colors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              canTake
                  ? 'Hôm nay là ngày học. Bạn có thể thực hiện điểm danh.'
                  : _attendanceStatus,
              softWrap: true,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: canTake ? Colors.green : colors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // THỐNG KÊ RESPONSIVE
  // ============================================================

  Widget _buildStatistics() {
    final total = _students?.length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 600
              ? 3
              : constraints.maxWidth >= 340
              ? 2
              : 1;

          const spacing = 8.0;

          final width =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              SizedBox(
                width: width,
                child: _statCard(
                  title: 'Tổng sinh viên',
                  value: '$total',
                  icon: Icons.people_outline,
                  color: Colors.black87,
                ),
              ),
              SizedBox(
                width: width,
                child: _statCard(
                  title: 'Có mặt',
                  value: '$_presentCount',
                  icon: Icons.check_circle_outline,
                  color: Colors.green,
                ),
              ),
              SizedBox(
                width: width,
                child: _statCard(
                  title: 'Vắng mặt',
                  value: '$_absentCount',
                  icon: Icons.cancel_outlined,
                  color: Colors.red,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DANH SÁCH SINH VIÊN
  // ============================================================

  Widget _studentCard(AttendanceStudent student, int index) {
    final colors = Theme.of(context).colorScheme;
    final present = student.present;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: present
              ? Colors.green.withValues(alpha: 0.3)
              : colors.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: colors.primaryContainer,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.studentName,
                      softWrap: true,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _canTakeAttendance
                          ? () => _editNote(student)
                          : null,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.edit_note,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              student.note.isEmpty
                                  ? 'Thêm ghi chú'
                                  : student.note,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: student.note.isEmpty
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                present ? Icons.check_circle_outline : Icons.cancel_outlined,
                color: present ? Colors.green : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  present ? 'Có mặt' : 'Vắng mặt',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: present ? Colors.green : Colors.red,
                  ),
                ),
              ),
              Switch(
                value: present,
                onChanged: _canTakeAttendance
                    ? (value) {
                        setState(() {
                          student.present = value;
                        });
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NỘI DUNG CUỘN
  // ============================================================

  Widget _buildScrollableContent() {
    final students = _students;
    final colors = Theme.of(context).colorScheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        _buildScheduleHeader(),
        _buildStatus(),

        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: LinearProgressIndicator(),
          ),

        if (_error != null)
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.errorContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 40, color: colors.error),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.error),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _loading ? null : _loadStudents,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Thử lại'),
                ),
              ],
            ),
          ),

        if (students != null) ...[
          _buildStatistics(),

          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Text(
              'Danh sách sinh viên',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),

          if (students.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 48,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Lớp chưa có sinh viên',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          else
            ...List.generate(
              students.length,
              (index) => Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: _studentCard(students[index], index),
              ),
            ),
        ],
      ],
    );
  }

  // ============================================================
  // NÚT LƯU ĐIỂM DANH
  // ============================================================

  Widget _buildSaveButton() {
    final students = _students;

    if (students == null || students.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.outlineVariant)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _canTakeAttendance ? _save : null,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _saving
                  ? 'Đang lưu...'
                  : 'Lưu điểm danh ($_presentCount/${students.length} có mặt)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _buildScrollableContent()),
        _buildSaveButton(),
      ],
    );
  }
}
