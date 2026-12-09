import 'package:flutter/material.dart';

import '../../../data/models/student/student_model.dart';
import 'student_card.dart';

class StudentList extends StatelessWidget {
  final List<StudentModel> students;
  final ValueChanged<StudentModel> onEdit;
  final ValueChanged<StudentModel> onDelete;

  const StudentList({
    super.key,
    required this.students,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (students.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 55),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(Icons.people_outline, size: 55, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            const Text(
              'Chưa có học sinh',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF172B4D),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Hãy thêm học sinh hoặc thay đổi từ khóa tìm kiếm.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Column(
      children: students.map((student) {
        return StudentCard(
          student: student,
          onEdit: () => onEdit(student),
          onDelete: () => onDelete(student),
        );
      }).toList(),
    );
  }
}
