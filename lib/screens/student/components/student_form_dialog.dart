import 'package:flutter/material.dart';

import '../../../data/models/major/major_model.dart';
import '../../../data/models/student/student_model.dart';
import '../../../data/models/student/create_student_request.dart';

class StudentFormDialog extends StatefulWidget {
  final StudentModel? student;
  final List<MajorModel> majors;
  final Future<bool> Function(CreateStudentRequest request) onSubmit;

  const StudentFormDialog({
    super.key,
    this.student,
    required this.majors,
    required this.onSubmit,
  });

  @override
  State<StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends State<StudentFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  late DateTime _dob;
  late DateTime _dateOfJoin;
  late int _yearLevel;
  int? _majorId;

  bool _obscurePassword = true;
  bool _saving = false;

  bool get _isEdit => widget.student != null;

  @override
  void initState() {
    super.initState();

    final student = widget.student;

    _firstNameController = TextEditingController(
      text: student?.firstName ?? '',
    );

    _lastNameController = TextEditingController(text: student?.lastName ?? '');

    // StudentModel hiện chưa có Email nên cần nhập lại khi sửa.
    _emailController = TextEditingController();

    // Backend hiện yêu cầu Password cả khi PUT.
    _passwordController = TextEditingController();

    _dob = student?.dob ?? DateTime(2005, 1, 1);
    _dateOfJoin = student?.dateOfJoin ?? DateTime.now();
    _yearLevel = student?.yearLevel ?? 1;

    if (student != null &&
        widget.majors.any((major) => major.id == student.majorId)) {
      _majorId = student.majorId;
    } else if (widget.majors.isNotEmpty) {
      _majorId = widget.majors.first.id;
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _selectDate({required bool isDob}) async {
    final currentDate = isDob ? _dob : _dateOfJoin;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
      locale: const Locale('vi', 'VN'),
    );

    if (selectedDate == null || !mounted) return;

    setState(() {
      if (isDob) {
        _dob = selectedDate;
      } else {
        _dateOfJoin = selectedDate;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_majorId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Vui lòng chọn ngành học')));
      return;
    }

    setState(() => _saving = true);

    final request = CreateStudentRequest(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      dob: _dob,
      dateOfJoin: _dateOfJoin,
      yearLevel: _yearLevel,
      majorId: _majorId!,
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    final success = await widget.onSubmit(request);

    if (!mounted) return;

    setState(() => _saving = false);

    if (success) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEdit ? 'Cập nhật học sinh' : 'Thêm học sinh',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF172B4D),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  _isEdit
                      ? 'Cập nhật thông tin hồ sơ học sinh.'
                      : 'Nhập thông tin để tạo hồ sơ học sinh mới.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),

                const SizedBox(height: 22),

                _buildLabel('Họ'),
                _buildTextField(
                  controller: _firstNameController,
                  hint: 'Nhập họ',
                  icon: Icons.person_outline,
                ),

                const SizedBox(height: 15),

                _buildLabel('Tên'),
                _buildTextField(
                  controller: _lastNameController,
                  hint: 'Nhập tên',
                  icon: Icons.person_outline,
                ),

                const SizedBox(height: 15),

                _buildLabel('Ngày sinh'),
                _buildDateField(
                  date: _dob,
                  onTap: () => _selectDate(isDob: true),
                ),

                const SizedBox(height: 15),

                _buildLabel('Ngày nhập học'),
                _buildDateField(
                  date: _dateOfJoin,
                  onTap: () => _selectDate(isDob: false),
                ),

                const SizedBox(height: 15),

                _buildLabel('Ngành học'),
                DropdownButtonFormField<int>(
                  value: _majorId,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    hint: 'Chọn ngành học',
                    icon: Icons.school_outlined,
                  ),
                  items: widget.majors.map((major) {
                    return DropdownMenuItem<int>(
                      value: major.id,
                      child: Text(major.name, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() => _majorId = value);
                        },
                  validator: (value) {
                    if (value == null) {
                      return 'Vui lòng chọn ngành học';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 15),

                _buildLabel('Năm học'),
                DropdownButtonFormField<int>(
                  value: _yearLevel,
                  decoration: _inputDecoration(
                    hint: 'Chọn năm học',
                    icon: Icons.calendar_month_outlined,
                  ),
                  items: List.generate(4, (index) {
                    final year = index + 1;

                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text('Năm $year'),
                    );
                  }),
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _yearLevel = value);
                          }
                        },
                ),

                const SizedBox(height: 15),

                _buildLabel('Email'),
                _buildTextField(
                  controller: _emailController,
                  hint: _isEdit ? 'Nhập lại email hiện tại' : 'Nhập email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập email';
                    }

                    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                    if (!emailRegex.hasMatch(value.trim())) {
                      return 'Email không hợp lệ';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 15),

                _buildLabel('Mật khẩu'),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  enabled: !_saving,
                  decoration:
                      _inputDecoration(
                        hint: _isEdit
                            ? 'Nhập mật khẩu theo yêu cầu API'
                            : 'Nhập mật khẩu',
                        icon: Icons.lock_outline,
                      ).copyWith(
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Vui lòng nhập mật khẩu';
                    }

                    if (value.length < 6) {
                      return 'Mật khẩu phải có ít nhất 6 ký tự';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 25),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Hủy'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF315D96),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_isEdit ? 'Cập nhật' : 'Lưu học sinh'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF172B4D),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      keyboardType: keyboardType,
      decoration: _inputDecoration(hint: hint, icon: icon),
      validator:
          validator ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Vui lòng nhập thông tin';
            }
            return null;
          },
    );
  }

  Widget _buildDateField({
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _saving ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _inputDecoration(
          hint: 'Chọn ngày',
          icon: Icons.calendar_today_outlined,
        ),
        child: Text(_formatDate(date), style: const TextStyle(fontSize: 14)),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 19, color: Colors.grey.shade500),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE0E6EF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE0E6EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF315D96), width: 1.5),
      ),
    );
  }
}
