import 'package:flutter/material.dart';
import 'package:school_ma/data/models/teacher/teacher_model.dart';

class TeacherCard extends StatelessWidget {
  final TeacherModel teacher;

  const TeacherCard({super.key, required this.teacher});

  static const Color primaryColor = Color(0xFF315D96);
  static const Color textColor = Color(0xFF172B4D);

  @override
  Widget build(BuildContext context) {
    final fullName = '${teacher.firstName} ${teacher.lastName}'.trim();

    final firstLetter = teacher.firstName.trim().isNotEmpty
        ? teacher.firstName.trim()[0].toUpperCase()
        : '?';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE6EBF2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: primaryColor.withOpacity(0.1),
              foregroundColor: primaryColor,
              child: Text(
                firstLetter,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fullName.isEmpty ? 'Chưa có tên' : fullName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 10),

                  _infoRow(
                    Icons.workspace_premium_outlined,
                    'Trình độ: ${teacher.qualification}',
                  ),

                  const SizedBox(height: 6),

                  _infoRow(
                    Icons.work_history_outlined,
                    'Kinh nghiệm: ${teacher.yearOfEx} năm',
                  ),

                  const SizedBox(height: 6),

                  _infoRow(
                    Icons.cake_outlined,
                    'Ngày sinh: ${_formatDate(teacher.dob)}',
                  ),

                  const SizedBox(height: 6),

                  _infoRow(
                    Icons.calendar_month_outlined,
                    'Ngày vào làm: ${_formatDate(teacher.dateOfJoin)}',
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            _buildStatus(),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildStatus() {
    final isActive = teacher.selected;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFE8F5E9) : const Color(0xFFF1F2F4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle : Icons.cancel,
            size: 13,
            color: isActive ? Colors.green.shade700 : Colors.grey,
          ),
          const SizedBox(width: 4),
          Text(
            isActive ? 'Hoạt động' : 'Ngừng',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.green.shade700 : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Chưa cập nhật';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
  