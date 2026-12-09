import 'package:flutter/material.dart';
import 'package:school_ma/data/models/major/major_subject_model.dart';
import 'package:school_ma/screens/major_subject/major_subject_card.dart';

class MajorSubjectList extends StatelessWidget {
  final List<MajorSubjectModel> subjects;
  final ValueChanged<MajorSubjectModel> onDelete;

  const MajorSubjectList({
    super.key,
    required this.subjects,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (subjects.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.menu_book_outlined, size: 52, color: Colors.grey),
              SizedBox(height: 12),
              Text('Không tìm thấy môn học phù hợp.'),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: subjects.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final item = subjects[index];

        return MajorSubjectCard(
          key: ValueKey('${item.majorId}_${item.subjectId}'),
          item: item,
          onDelete: () => onDelete(item),
        );
      },
    );
  }
}
