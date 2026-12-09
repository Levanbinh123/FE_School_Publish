import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_ma/viewmodels/teacher/teacher_cubit.dart';

class TeacherFormDialog extends StatefulWidget {
  const TeacherFormDialog({super.key});

  @override
  State<TeacherFormDialog> createState() => _TeacherFormDialogState();
}

class _TeacherFormDialogState extends State<TeacherFormDialog> {
  static const Color primaryColor = Color(0xFF315D96);
  static const Color textColor = Color(0xFF172B4D);

  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dobController = TextEditingController();
  final _dateOfJoinController = TextEditingController();
  final _userNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _experienceController = TextEditingController();
  final _emailController = TextEditingController();
  final _qualificationController = TextEditingController();

  bool _selected = true;
  bool _isSubmitting = false;
  bool _obscurePassword = true;

  String _toIsoDate(String value) {
    final parts = value.trim().split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);

      if (day != null && month != null && year != null) {
        final date = DateTime(year, month, day);

        if (date.day != day || date.month != month || date.year != year) {
          throw FormatException('Ngày không hợp lệ: $value');
        }

        return date.toIso8601String();
      }
    }

    final parsed = DateTime.tryParse(value.trim());

    if (parsed == null) {
      throw FormatException('Ngày không hợp lệ: $value');
    }

    return parsed.toIso8601String();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    _dateOfJoinController.dispose();
    _userNameController.dispose();
    _passwordController.dispose();
    _experienceController.dispose();
    _emailController.dispose();
    _qualificationController.dispose();
    super.dispose();
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập thông tin này';
    }

    return null;
  }

  String? _emailValidator(String? value) {
    final requiredError = _requiredValidator(value);

    if (requiredError != null) return requiredError;

    final email = value!.trim();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Email không hợp lệ';
    }

    return null;
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final now = DateTime.now();

    DateTime initialDate = now;

    final currentValue = controller.text.trim();

    if (currentValue.isNotEmpty) {
      final parts = currentValue.split('/');

      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);

        if (day != null && month != null && year != null) {
          final parsed = DateTime.tryParse(
            '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}',
          );

          if (parsed != null) {
            initialDate = parsed;
          }
        }
      }
    }

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
      locale: const Locale('vi', 'VN'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: primaryColor,
              onPrimary: Colors.white,
              onSurface: textColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate == null) return;

    setState(() {
      controller.text =
          '${selectedDate.day.toString().padLeft(2, '0')}/'
          '${selectedDate.month.toString().padLeft(2, '0')}/'
          '${selectedDate.year}';
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (!_formKey.currentState!.validate()) return;

    final experience = int.tryParse(_experienceController.text.trim());

    if (experience == null || experience < 0) {
      _showMessage('Số năm kinh nghiệm phải là số nguyên không âm.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final success = await context.read<TeacherCubit>().addTeacher(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        dob: _toIsoDate(_dobController.text),
        dateOfJoin: _toIsoDate(_dateOfJoinController.text),
        selected: _selected,
        userName: _userNameController.text.trim(),
        passWord: _passwordController.text,
        experience: experience,
        email: _emailController.text.trim(),
        qualification: _qualificationController.text.trim(),
      );

      if (!mounted) return;

      if (success) {
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thêm giáo viên thành công'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        setState(() {
          _isSubmitting = false;
        });

        final error = context.read<TeacherCubit>().state.errorMessage;

        _showMessage(error.isNotEmpty ? error : 'Không thể thêm giáo viên.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      _showMessage('Lỗi: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Widget _buildField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool obscureText = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator ?? _requiredValidator,
        readOnly: readOnly,
        onTap: onTap,
        style: const TextStyle(fontSize: 14, color: textColor),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20, color: primaryColor),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: const Color(0xFFF8FAFD),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: primaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Colors.red),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 5),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thêm giáo viên',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Nhập thông tin giáo viên mới',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),

            // FORM
            Flexible(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSectionTitle('Thông tin cá nhân'),

                      _buildField(
                        label: 'Họ',
                        icon: Icons.person_outline,
                        controller: _firstNameController,
                      ),

                      _buildField(
                        label: 'Tên',
                        icon: Icons.badge_outlined,
                        controller: _lastNameController,
                      ),

                      _buildField(
                        label: 'Ngày sinh',
                        icon: Icons.cake_outlined,
                        controller: _dobController,
                        readOnly: true,
                        onTap: () => _pickDate(_dobController),
                        suffixIcon: const Icon(
                          Icons.calendar_month,
                          color: primaryColor,
                        ),
                      ),

                      _buildField(
                        label: 'Ngày vào làm',
                        icon: Icons.event_outlined,
                        controller: _dateOfJoinController,
                        readOnly: true,
                        onTap: () => _pickDate(_dateOfJoinController),
                        suffixIcon: const Icon(
                          Icons.calendar_month,
                          color: primaryColor,
                        ),
                      ),

                      _buildField(
                        label: 'Trình độ',
                        icon: Icons.workspace_premium_outlined,
                        controller: _qualificationController,
                      ),

                      _buildField(
                        label: 'Năm kinh nghiệm',
                        icon: Icons.work_history_outlined,
                        controller: _experienceController,
                        keyboardType: TextInputType.number,
                      ),

                      _buildSectionTitle('Thông tin tài khoản'),

                      _buildField(
                        label: 'Email',
                        icon: Icons.email_outlined,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        validator: _emailValidator,
                      ),

                      _buildField(
                        label: 'Tên đăng nhập',
                        icon: Icons.account_circle_outlined,
                        controller: _userNameController,
                      ),

                      _buildField(
                        label: 'Mật khẩu',
                        icon: Icons.lock_outline,
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: Colors.grey,
                          ),
                        ),
                      ),

                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFD),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          title: const Text(
                            'Đang hoạt động',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: const Text(
                            'Cho phép giáo viên hoạt động trong hệ thống',
                            style: TextStyle(fontSize: 11),
                          ),
                          value: _selected,
                          activeThumbColor: primaryColor,
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  setState(() {
                                    _selected = value;
                                  });
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ACTIONS
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE8EDF4))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textColor,
                      side: const BorderSide(color: Color(0xFFD8E0EA)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Hủy'),
                  ),

                  const SizedBox(width: 10),

                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 13,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      _isSubmitting ? 'Đang lưu...' : 'Lưu giáo viên',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
