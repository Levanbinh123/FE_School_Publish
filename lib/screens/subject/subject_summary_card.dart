import 'package:flutter/material.dart';

class SubjectSummaryCard extends StatelessWidget {
  final int total;

  const SubjectSummaryCard({super.key, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              size: 28,
              color: Color(0xFF315D96),
            ),
          ),

          const SizedBox(width: 16),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng số môn học',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                SizedBox(height: 5),
                Text(
                  'Danh mục môn học',
                  style: TextStyle(
                    color: Color(0xFF172B4D),
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Text(
            '$total',
            style: const TextStyle(
              color: Color(0xFF315D96),
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
