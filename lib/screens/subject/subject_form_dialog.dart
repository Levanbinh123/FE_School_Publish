import 'package:flutter/material.dart';
import 'package:school_ma/data/models/subject/subject.dart';

class SubjectFormDialog extends StatefulWidget {
  final Subject? subject;

  const SubjectFormDialog({super.key, this.subject});

  @override
  State<SubjectFormDialog> createState() => _SubjectFormDialogState();
}

class _SubjectFormDialogState extends State<SubjectFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _creditsController;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.subject?.name ?? '');

    _creditsController = TextEditingController(
      text: widget.subject?.credits.toString() ?? '3',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _creditsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.subject != null;

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        isEditing ? 'Cập nhật môn học' : 'Thêm môn học',
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: Color(0xFF172B4D),
        ),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: _inputDecoration(
                  label: 'Tên môn học',
                  hint: 'Ví dụ: Lập trình C#',
                  icon: Icons.menu_book_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tên môn học.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 18),

              TextFormField(
                controller: _creditsController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  label: 'Số tín chỉ',
                  hint: 'Nhập số tín chỉ từ 1 đến 10',
                  icon: Icons.numbers,
                ),
                validator: (value) {
                  final credits = int.tryParse(value ?? '');

                  if (credits == null || credits < 1 || credits > 10) {
                    return 'Tín chỉ phải từ 1 đến 10.';
                  }

                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF315D96),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          onPressed: _submit,
          child: Text(isEditing ? 'Lưu thay đổi' : 'Thêm môn học'),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF315D96)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5EAF1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF315D96), width: 1.5),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(context, <String, dynamic>{
      'name': _nameController.text.trim(),
      'credits': int.parse(_creditsController.text.trim()),
    });
  }
}
