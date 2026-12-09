import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/viewmodels/class/class_cubit.dart';

class ClassFormDialog extends StatefulWidget {
  final ClassModel? classItem;

  const ClassFormDialog({super.key, this.classItem});

  @override
  State<ClassFormDialog> createState() => _ClassFormDialogState();
}

class _ClassFormDialogState extends State<ClassFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  bool _isSaving = false;

  bool get _isEditing => widget.classItem != null;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.classItem?.name ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final cubit = context.read<ClassCubit>();

    final success = _isEditing
        ? await cubit.updateClass(widget.classItem!.id, _nameController.text)
        : await cubit.addClass(_nameController.text);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _isSaving = false);

      final message = cubit.state.errorMessage;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message.isEmpty ? 'Không thể lưu lớp học.' : message),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Sửa lớp học' : 'Thêm lớp học'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: TextFormField(
            controller: _nameController,
            autofocus: true,
            enabled: !_isSaving,
            decoration: const InputDecoration(
              labelText: 'Tên lớp',
              hintText: 'Ví dụ: CNTT K22',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập tên lớp.';
              }

              return null;
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Lưu'),
        ),
      ],
    );
  }
}
