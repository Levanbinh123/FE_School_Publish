import 'package:flutter/material.dart';

class MajorSubjectStats extends StatelessWidget {
  final int totalAssignments;
  final int totalMajors;
  final int totalYearLevels;

  const MajorSubjectStats({
    super.key,
    required this.totalAssignments,
    required this.totalMajors,
    required this.totalYearLevels,
  });

  Widget _item({
    required IconData icon,
    required String title,
    required int value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 650;

        return GridView.count(
          crossAxisCount: isNarrow ? 1 : 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: isNarrow ? 5.0 : 2.0,
          children: [
            _item(
              icon: Icons.menu_book_outlined,
              title: 'Lượt gán môn',
              value: totalAssignments,
              color: const Color(0xFF2563EB),
            ),
            _item(
              icon: Icons.school_outlined,
              title: 'Ngành có môn',
              value: totalMajors,
              color: const Color(0xFF16A34A),
            ),
            _item(
              icon: Icons.calendar_month_outlined,
              title: 'Năm học đang dùng',
              value: totalYearLevels,
              color: const Color(0xFFEA580C),
            ),
          ],
        );
      },
    );
  }
}
