import 'package:flutter/material.dart';
import '../../../data/models/student/student_model.dart';

class StudentCard extends StatelessWidget {
  final StudentModel student;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const StudentCard({
    super.key,
    required this.student,
    required this.onEdit,
    required this.onDelete,
  });

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final name = student.fullName.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE9EDF3)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 500;

          final information = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                student.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172B4D),
                ),
              ),
              const SizedBox(height: 8),
              _infoRow(
                Icons.badge_outlined,
                'Mã học sinh: ${student.keyId ?? student.id}',
              ),
              const SizedBox(height: 5),
              _infoRow(
                Icons.school_outlined,
                'Ngành: ${student.majorName ?? 'Chưa có thông tin'}',
              ),
              const SizedBox(height: 5),
              _infoRow(
                Icons.calendar_today_outlined,
                'Ngày sinh: ${_formatDate(student.dob)}',
              ),
              const SizedBox(height: 5),
              _infoRow(
                Icons.event_available_outlined,
                'Ngày nhập học: ${_formatDate(student.dateOfJoin)}',
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FA),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Năm ${student.yearLevel}',
                  style: const TextStyle(
                    color: Color(0xFF315D96),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );

          final actions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Chỉnh sửa',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, color: Color(0xFF315D96)),
              ),
              IconButton(
                tooltip: 'Xóa',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFE05252),
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _avatar(initial),
                    const SizedBox(width: 12),
                    Expanded(child: information),
                  ],
                ),
                const Divider(height: 24),
                Align(alignment: Alignment.centerRight, child: actions),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _avatar(initial),
              const SizedBox(width: 15),
              Expanded(child: information),
              actions,
            ],
          );
        },
      ),
    );
  }

  Widget _avatar(String initial) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EFF8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: Color(0xFF315D96),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ),
      ],
    );
  }
}
