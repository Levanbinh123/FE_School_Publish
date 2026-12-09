import 'package:flutter/material.dart';

import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';

import '../utils/schedule_time_utils.dart';

class ScheduleCreateForm extends StatefulWidget {
  final List<ClassSessionModel> classSessions;
  final List<StudyPeriod> periods;

  final Future<bool> Function(
    int classSessionId,
    int day,
    int startPeriodId,
    int endPeriodId,
  )
  onSubmit;

  const ScheduleCreateForm({
    super.key,
    required this.classSessions,
    required this.periods,
    required this.onSubmit,
  });

  @override
  State<ScheduleCreateForm> createState() => _ScheduleCreateFormState();
}

class _ScheduleCreateFormState extends State<ScheduleCreateForm> {
  final _formKey = GlobalKey<FormState>();

  int? _classSessionId;
  int _selectedDay = 1;
  int? _startPeriodId;
  int? _endPeriodId;

  bool _isSubmitting = false;

  static const Map<int, String> days = {
    1: 'Thứ 2',
    2: 'Thứ 3',
    3: 'Thứ 4',
    4: 'Thứ 5',
    5: 'Thứ 6',
    6: 'Thứ 7',
    0: 'Chủ nhật',
  };

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_classSessionId == null ||
        _startPeriodId == null ||
        _endPeriodId == null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final success = await widget.onSubmit(
        _classSessionId!,
        _selectedDay,
        _startPeriodId!,
        _endPeriodId!,
      );

      if (!mounted) return;

      if (success) {
        Navigator.pop(context);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  String _classSessionLabel(ClassSessionModel item) {
    final className = item.className ?? 'Chưa có tên lớp';
    final subjectName = item.subjectName ?? 'Chưa có môn học';

    return '$className - $subjectName';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tiêu đề form.
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tạo lịch học',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Chọn lớp học phần có sẵn.
              DropdownButtonFormField<int>(
                value: _classSessionId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Lớp học phần',
                  border: OutlineInputBorder(),
                ),
                items: widget.classSessions.map((item) {
                  return DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(
                      _classSessionLabel(item),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        setState(() {
                          _classSessionId = value;
                        });
                      },
                validator: (value) {
                  if (value == null) {
                    return 'Vui lòng chọn lớp học phần.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Chọn ngày học.
              DropdownButtonFormField<int>(
                value: _selectedDay,
                decoration: const InputDecoration(
                  labelText: 'Ngày học',
                  border: OutlineInputBorder(),
                ),
                items: days.entries.map((entry) {
                  return DropdownMenuItem<int>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value == null) return;

                        setState(() {
                          _selectedDay = value;
                        });
                      },
              ),

              const SizedBox(height: 16),

              // Chọn tiết bắt đầu.
              DropdownButtonFormField<int>(
                value: _startPeriodId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Tiết bắt đầu',
                  border: OutlineInputBorder(),
                ),
                items: widget.periods.map((period) {
                  return DropdownMenuItem<int>(
                    value: period.id,
                    child: Text(
                      '${period.name} '
                      '(${ScheduleTimeUtils.format(period.startTime)})',
                    ),
                  );
                }).toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        setState(() {
                          _startPeriodId = value;
                        });
                      },
                validator: (value) {
                  if (value == null) {
                    return 'Hãy chọn tiết bắt đầu.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Chọn tiết kết thúc.
              DropdownButtonFormField<int>(
                value: _endPeriodId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Tiết kết thúc',
                  border: OutlineInputBorder(),
                ),
                items: widget.periods.map((period) {
                  return DropdownMenuItem<int>(
                    value: period.id,
                    child: Text(
                      '${period.name} '
                      '(${ScheduleTimeUtils.format(period.endTime)})',
                    ),
                  );
                }).toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        setState(() {
                          _endPeriodId = value;
                        });
                      },
                validator: (value) {
                  if (value == null) {
                    return 'Hãy chọn tiết kết thúc.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Nút tạo lịch.
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add),
                  label: Text(_isSubmitting ? 'Đang tạo...' : 'Tạo lịch học'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
