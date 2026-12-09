import 'package:flutter/material.dart';
import 'package:school_ma/data/models/major/major_model.dart';
import 'package:school_ma/data/models/subject/subject.dart';

class AssignMajorSubjectData {
  final int majorId;
  final int subjectId;
  final int yearLevel;

  const AssignMajorSubjectData({
    required this.majorId,
    required this.subjectId,
    required this.yearLevel,
  });
}

class MajorSubjectFormDialog extends StatefulWidget {
  final List<MajorModel> majors;
  final List<Subject> subjects;

  const MajorSubjectFormDialog({
    super.key,
    required this.majors,
    required this.subjects,
  });

  @override
  State<MajorSubjectFormDialog> createState() => _MajorSubjectFormDialogState();
}

class _MajorSubjectFormDialogState extends State<MajorSubjectFormDialog> {
  final _formKey = GlobalKey<FormState>();

  int? _selectedMajorId;
  int? _selectedSubjectId;
  int _yearLevel = 1;

  @override
  void initState() {
    super.initState();

    if (widget.majors.isNotEmpty) {
      _selectedMajorId = widget.majors.first.id;
    }

    if (widget.subjects.isNotEmpty) {
      _selectedSubjectId = widget.subjects.first.id;
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedMajorId == null || _selectedSubjectId == null) {
      return;
    }

    Navigator.of(context).pop(
      AssignMajorSubjectData(
        majorId: _selectedMajorId!,
        subjectId: _selectedSubjectId!,
        yearLevel: _yearLevel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasMajors = widget.majors.isNotEmpty;
    final hasSubjects = widget.subjects.isNotEmpty;

    return AlertDialog(
      title: const Text('Gán môn học vào ngành'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!hasMajors)
                  const Text(
                    'Chưa có dữ liệu ngành học. '
                    'Vui lòng kiểm tra API ngành học.',
                    style: TextStyle(color: Colors.red),
                  )
                else
                  DropdownButtonFormField<int>(
                    value: _selectedMajorId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Chọn ngành học',
                      prefixIcon: Icon(Icons.school_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: widget.majors.map((major) {
                      return DropdownMenuItem<int>(
                        value: major.id,
                        child: Text(
                          major.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    validator: (value) {
                      if (value == null) {
                        return 'Vui lòng chọn ngành học.';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      setState(() {
                        _selectedMajorId = value;
                      });
                    },
                  ),

                const SizedBox(height: 16),

                if (!hasSubjects)
                  const Text(
                    'Chưa có dữ liệu môn học. '
                    'Vui lòng kiểm tra API môn học.',
                    style: TextStyle(color: Colors.red),
                  )
                else
                  DropdownButtonFormField<int>(
                    value: _selectedSubjectId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Chọn môn học',
                      prefixIcon: Icon(Icons.menu_book_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: widget.subjects.map((subject) {
                      return DropdownMenuItem<int>(
                        value: subject.id,
                        child: Text(
                          '${subject.name} (${subject.credits} tín chỉ)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    validator: (value) {
                      if (value == null) {
                        return 'Vui lòng chọn môn học.';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      setState(() {
                        _selectedSubjectId = value;
                      });
                    },
                  ),

                const SizedBox(height: 16),

                DropdownButtonFormField<int>(
                  value: _yearLevel,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Năm học',
                    prefixIcon: Icon(Icons.calendar_month),
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(
                    4,
                    (index) => DropdownMenuItem<int>(
                      value: index + 1,
                      child: Text('Năm ${index + 1}'),
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _yearLevel = value;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton.icon(
          onPressed: hasMajors && hasSubjects ? _submit : null,
          icon: const Icon(Icons.save),
          label: const Text('Gán môn'),
        ),
      ],
    );
  }
}
