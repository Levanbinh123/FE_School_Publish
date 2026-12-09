import 'package:flutter/material.dart';
import 'package:school_ma/data/models/class/class_model.dart';

import 'class_card.dart';

class ClassList extends StatelessWidget {
  final List<ClassModel> classes;
  final ValueChanged<ClassModel> onEdit;
  final ValueChanged<ClassModel> onDelete;

  const ClassList({
    super.key,
    required this.classes,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (classes.isEmpty) {
      return _buildEmpty();
    }

    return Column(
      children: [
        // LIST INFORMATION
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              const Text(
                'Danh sách lớp',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF172B4D),
                ),
              ),
              const Spacer(),
              Text(
                '${classes.length} lớp học',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),

        // CLASS ITEMS
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: classes.length,
          separatorBuilder: (_, __) => const SizedBox(height: 2),
          itemBuilder: (context, index) {
            final classItem = classes[index];

            return ClassCard(
              key: ValueKey(classItem.id),
              classItem: classItem,
              onEdit: () => onEdit(classItem),
              onDelete: () => onDelete(classItem),
            );
          },
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          Icon(Icons.school_outlined, size: 55, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          const Text(
            'Không có lớp học nào.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Hãy thêm lớp học mới để bắt đầu quản lý.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
