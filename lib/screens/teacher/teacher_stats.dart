import 'package:flutter/material.dart';

class TeacherStats extends StatelessWidget {
  final int totalTeachers;
  final int? filteredTeachers;

  const TeacherStats({
    super.key,
    required this.totalTeachers,
    this.filteredTeachers,
  });

  static const Color primaryColor = Color(0xFF315D96);
  static const Color textColor = Color(0xFF172B4D);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 450;

        final totalCard = _buildStatCard(
          icon: Icons.people_alt_outlined,
          title: 'Tổng số giáo viên',
          value: totalTeachers,
        );

        final resultCard = _buildStatCard(
          icon: Icons.manage_search,
          title: 'Giáo viên hiển thị',
          value: filteredTeachers ?? totalTeachers,
        );

        if (isNarrow) {
          return Column(
            children: [totalCard, const SizedBox(height: 12), resultCard],
          );
        }

        return Row(
          children: [
            Expanded(child: totalCard),
            const SizedBox(width: 14),
            Expanded(child: resultCard),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required int value,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryColor, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  '$value',
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
