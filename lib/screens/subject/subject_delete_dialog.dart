import 'package:flutter/material.dart';
import 'package:school_ma/data/models/subject/subject.dart';

class SubjectDeleteDialog extends StatelessWidget {
  final Subject subject;

  const SubjectDeleteDialog({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red),
          SizedBox(width: 10),
          Text('Xác nhận xóa'),
        ],
      ),
      content: Text('Bạn có chắc muốn xóa môn học "${subject.name}" không?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Xóa'),
        ),
      ],
    );
  }
}
