import 'package:flutter/material.dart';
import 'package:school_ma/data/models/teacher/teacher_model.dart';
import 'package:school_ma/screens/teacher/teacher_card.dart';

class TeacherList extends StatelessWidget {
  final List<TeacherModel> teachers;

  const TeacherList({super.key, required this.teachers});

  @override
  Widget build(BuildContext context) {
    if (teachers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Icon(
              Icons.person_search_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            const Text(
              'Không tìm thấy giáo viên nào',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF172B4D),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Thử tìm kiếm bằng tên khác.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: teachers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return TeacherCard(teacher: teachers[index]);
      },
    );
  }
}
