import 'package:flutter/material.dart';

import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/data/models/session/session_model.dart';
import 'package:school_ma/data/models/subject/subject.dart';
import 'package:school_ma/data/models/teacher/teacher_model.dart';

class CreateClassSessionData {
  final int classId;
  final int subjectId;
  final int sessionId;
  final int? homeroomTeacherId;

  final bool hasAttendance;

  final int totalSessions;
  final int minStudents;
  final int maxStudents;

  final DateTime start;
  final DateTime end;

  const CreateClassSessionData({
    required this.classId,
    required this.subjectId,
    required this.sessionId,
    this.homeroomTeacherId,
    required this.hasAttendance,
    required this.totalSessions,
    required this.minStudents,
    required this.maxStudents,
    required this.start,
    required this.end,
  });
}

class ClassSessionFormDialog extends StatefulWidget {
  final List<ClassModel> classes;
  final List<Subject> subjects;
  final List<SessionModel> sessions;
  final List<TeacherModel> teachers;
  final int? selectedClassId;

  const ClassSessionFormDialog({
    super.key,
    required this.classes,
    required this.subjects,
    required this.sessions,
    required this.teachers,
    this.selectedClassId,
  });

  @override
  State<ClassSessionFormDialog> createState() => _ClassSessionFormDialogState();
}

class _ClassSessionFormDialogState extends State<ClassSessionFormDialog> {
  static const Color primary = Color(0xFF315D96);
  static const Color heading = Color(0xFF172B4D);

  final _formKey = GlobalKey<FormState>();

  final _totalSessionsController = TextEditingController(text: '15');

  final _minStudentsController = TextEditingController(text: '10');

  final _maxStudentsController = TextEditingController(text: '40');

  int? _classId;
  int? _subjectId;
  int? _sessionId;
  int? _teacherId;

  bool _hasAttendance = false;

  DateTime? _startDate;
  DateTime? _endDate;

  SessionModel? get _selectedSession {
    for (final session in widget.sessions) {
      if (session.id == _sessionId) return session;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();

    if (widget.classes.any((item) => item.id == widget.selectedClassId)) {
      _classId = widget.selectedClassId;
    } else if (widget.classes.isNotEmpty) {
      _classId = widget.classes.first.id;
    }

    if (widget.subjects.isNotEmpty) {
      _subjectId = widget.subjects.first.id;
    }

    if (widget.sessions.isNotEmpty) {
      _sessionId = widget.sessions.first.id;
    }
  }

  @override
  void dispose() {
    _totalSessionsController.dispose();
    _minStudentsController.dispose();
    _maxStudentsController.dispose();
    super.dispose();
  }

  int? _parseNumber(String value) {
    return int.tryParse(value.trim());
  }

  String? _validateRange(String? value, String label) {
    final number = _parseNumber(value ?? '');

    if (number == null || number < 1 || number > 1000) {
      return '$label phải từ 1 đến 1000';
    }

    return null;
  }

  bool _isWithinSession(DateTime date) {
    final session = _selectedSession;
    if (session == null) return false;

    final selectedDate = DateUtils.dateOnly(date);
    final firstDate = DateUtils.dateOnly(session.start);
    final lastDate = DateUtils.dateOnly(session.end);

    return !selectedDate.isBefore(firstDate) && !selectedDate.isAfter(lastDate);
  }

  Future<void> _selectStartDate() async {
    final session = _selectedSession;
    if (session == null) return;

    final firstDate = DateUtils.dateOnly(session.start);
    final lastDate = DateUtils.dateOnly(session.end);

    final initialDate = _startDate != null && _isWithinSession(_startDate!)
        ? DateUtils.dateOnly(_startDate!)
        : firstDate;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Chọn ngày bắt đầu',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: primary, onPrimary: Colors.white),
          ),
          child: child!,
        );
      },
    );

    if (date == null || !mounted) return;

    setState(() {
      _startDate = DateUtils.dateOnly(date);

      if (_endDate != null && _endDate!.isBefore(_startDate!)) {
        _endDate = null;
      }
    });
  }

  Future<void> _selectEndDate() async {
    final session = _selectedSession;
    if (session == null) return;

    final firstDate = DateUtils.dateOnly(_startDate ?? session.start);
    final lastDate = DateUtils.dateOnly(session.end);

    final initialDate =
        _endDate != null &&
            !_endDate!.isBefore(firstDate) &&
            !_endDate!.isAfter(lastDate)
        ? DateUtils.dateOnly(_endDate!)
        : lastDate.isBefore(firstDate)
        ? firstDate
        : lastDate;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Chọn ngày kết thúc',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: primary, onPrimary: Colors.white),
          ),
          child: child!,
        );
      },
    );

    if (date == null || !mounted) return;

    setState(() {
      _endDate = DateUtils.dateOnly(date);
    });
  }

  @override
  Widget build(BuildContext context) {
    final canCreate =
        widget.classes.isNotEmpty &&
        widget.subjects.isNotEmpty &&
        widget.sessions.isNotEmpty;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildClassDropdown(),
                      const SizedBox(height: 16),
                      _buildSubjectDropdown(),
                      const SizedBox(height: 16),
                      _buildSessionDropdown(),
                      const SizedBox(height: 20),
                      _buildDateFields(),
                      const SizedBox(height: 20),
                      _buildTeacherDropdown(),
                      const SizedBox(height: 16),
                      _buildNumberField(
                        controller: _totalSessionsController,
                        label: 'Tổng số buổi học',
                        icon: Icons.numbers,
                      ),
                      const SizedBox(height: 16),
                      _buildNumberField(
                        controller: _minStudentsController,
                        label: 'Số sinh viên tối thiểu',
                        icon: Icons.group_outlined,
                        validator: (value) {
                          final error = _validateRange(
                            value,
                            'Số sinh viên tối thiểu',
                          );

                          if (error != null) return error;

                          final min = _parseNumber(value!);
                          final max = _parseNumber(_maxStudentsController.text);

                          if (max != null && min! > max) {
                            return 'Không được lớn hơn số sinh viên tối đa';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildNumberField(
                        controller: _maxStudentsController,
                        label: 'Số sinh viên tối đa',
                        icon: Icons.groups_outlined,
                        validator: (value) {
                          final error = _validateRange(
                            value,
                            'Số sinh viên tối đa',
                          );

                          if (error != null) return error;

                          final max = _parseNumber(value!);
                          final min = _parseNumber(_minStudentsController.text);

                          if (min != null && min > max!) {
                            return 'Không được nhỏ hơn số sinh viên tối thiểu';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildAttendanceSwitch(),
                      if (!canCreate)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            'Chưa có đủ danh sách lớp, môn học hoặc học kỳ.',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            _buildActions(canCreate),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: const BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.school_outlined, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tạo lớp học phần',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Nhập thông tin lớp học phần mới',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // FIELD DECORATION
  // =========================================================

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: primary, size: 20),
      filled: true,
      fillColor: const Color(0xFFFAFBFD),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E7F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E7F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  // =========================================================
  // DROPDOWNS
  // =========================================================

  Widget _buildClassDropdown() {
    return DropdownButtonFormField<int>(
      value: _classId,
      isExpanded: true,
      decoration: _decoration('Lớp', Icons.groups_outlined),
      items: widget.classes.map((item) {
        return DropdownMenuItem<int>(
          value: item.id,
          child: Text(item.name, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: (value) {
        setState(() => _classId = value);
      },
      validator: (value) => value == null ? 'Vui lòng chọn lớp' : null,
    );
  }

  Widget _buildSubjectDropdown() {
    return DropdownButtonFormField<int>(
      value: _subjectId,
      isExpanded: true,
      decoration: _decoration('Môn học', Icons.menu_book_outlined),
      items: widget.subjects.map((item) {
        return DropdownMenuItem<int>(
          value: item.id,
          child: Text(item.name, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: (value) {
        setState(() => _subjectId = value);
      },
      validator: (value) => value == null ? 'Vui lòng chọn môn học' : null,
    );
  }

  Widget _buildSessionDropdown() {
    return DropdownButtonFormField<int>(
      value: _sessionId,
      isExpanded: true,
      decoration: _decoration('Học kỳ', Icons.calendar_month_outlined),
      items: widget.sessions.map((item) {
        return DropdownMenuItem<int>(
          value: item.id,
          child: Text(
            '${item.name} (${_formatDate(item.start)} - '
            '${_formatDate(item.end)})',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _sessionId = value;
          _startDate = null;
          _endDate = null;
        });
      },
      validator: (value) => value == null ? 'Vui lòng chọn học kỳ' : null,
    );
  }

  Widget _buildTeacherDropdown() {
    return DropdownButtonFormField<int?>(
      value: _teacherId,
      isExpanded: true,
      decoration: _decoration('Giáo viên phụ trách', Icons.person_outline),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text('Chưa phân công'),
        ),
        ...widget.teachers.map((teacher) {
          return DropdownMenuItem<int?>(
            value: teacher.id,
            child: Text(
              teacher.fullName.isEmpty
                  ? 'Giáo viên #${teacher.id}'
                  : teacher.fullName,
              overflow: TextOverflow.ellipsis,
            ),
          );
        }),
      ],
      onChanged: (value) {
        setState(() => _teacherId = value);
      },
    );
  }

  // =========================================================
  // DATE FIELDS
  // =========================================================

  Widget _buildDateFields() {
    final session = _selectedSession;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.date_range_outlined, color: primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Thời gian học lớp học phần',
                style: TextStyle(
                  color: heading,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (session != null)
            Text(
              'Thời gian học kỳ: ${_formatDate(session.start)} - '
              '${_formatDate(session.end)}',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          const SizedBox(height: 14),
          _datePickerField(
            label: 'Ngày bắt đầu',
            value: _startDate,
            icon: Icons.calendar_today_outlined,
            onTap: session == null ? null : _selectStartDate,
            errorText: _startDate != null && !_isWithinSession(_startDate!)
                ? 'Ngày nằm ngoài học kỳ'
                : null,
          ),
          const SizedBox(height: 12),
          _datePickerField(
            label: 'Ngày kết thúc',
            value: _endDate,
            icon: Icons.event_available_outlined,
            onTap: session == null ? null : _selectEndDate,
          ),
        ],
      ),
    );
  }

  Widget _datePickerField({
    required String label,
    required DateTime? value,
    required IconData icon,
    required VoidCallback? onTap,
    String? errorText,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: _decoration(label, icon).copyWith(
          enabled: onTap != null,
          errorText: errorText,
          suffixIcon: const Icon(Icons.arrow_drop_down, color: primary),
        ),
        child: Text(
          value == null ? 'Chọn $label' : _formatDate(value),
          style: TextStyle(
            color: value == null ? Colors.grey : heading,
            fontWeight: value == null ? FontWeight.normal : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // =========================================================
  // NUMBER FIELD
  // =========================================================

  Widget _buildNumberField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: _decoration(label, icon),
      validator: validator ?? (value) => _validateRange(value, label),
      onChanged: (_) {
        _formKey.currentState?.validate();
      },
    );
  }

  // =========================================================
  // ATTENDANCE
  // =========================================================

  Widget _buildAttendanceSwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeColor: primary,
        secondary: const Icon(Icons.fact_check_outlined, color: primary),
        title: const Text(
          'Theo dõi điểm danh',
          style: TextStyle(
            color: heading,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: const Text(
          'Bật nếu lớp học phần cần quản lý điểm danh',
          style: TextStyle(fontSize: 11),
        ),
        value: _hasAttendance,
        onChanged: (value) {
          setState(() => _hasAttendance = value);
        },
      ),
    );
  }

  // =========================================================
  // ACTIONS
  // =========================================================

  Widget _buildActions(bool canCreate) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE8EDF5))),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: heading,
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: Color(0xFFD8E0EB)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              onPressed: canCreate ? _submit : null,
              icon: const Icon(Icons.save_outlined, size: 19),
              label: const Text(
                'Tạo lớp học phần',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // SUBMIT
  // =========================================================

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_startDate == null) {
      _showError('Vui lòng chọn ngày bắt đầu');
      return;
    }

    if (_endDate == null) {
      _showError('Vui lòng chọn ngày kết thúc');
      return;
    }

    if (_endDate!.isBefore(_startDate!)) {
      _showError('Ngày kết thúc phải sau hoặc bằng ngày bắt đầu');
      return;
    }

    if (!_isWithinSession(_startDate!) || !_isWithinSession(_endDate!)) {
      _showError('Ngày bắt đầu và kết thúc phải nằm trong học kỳ');
      return;
    }

    final totalSessions = _parseNumber(_totalSessionsController.text)!;

    final minStudents = _parseNumber(_minStudentsController.text)!;

    final maxStudents = _parseNumber(_maxStudentsController.text)!;

    Navigator.pop(
      context,
      CreateClassSessionData(
        classId: _classId!,
        subjectId: _subjectId!,
        sessionId: _sessionId!,
        homeroomTeacherId: _teacherId,
        hasAttendance: _hasAttendance,
        totalSessions: totalSessions,
        minStudents: minStudents,
        maxStudents: maxStudents,
        start: _startDate!,
        end: _endDate!,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
