import 'package:flutter/material.dart';

class StudentSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback onClear;

  const StudentSearchBar({
    super.key,
    required this.controller,
    required this.onSearch,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Color(0xFF8A96A8)),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              decoration: const InputDecoration(
                hintText: 'Tìm theo tên học sinh...',
                border: InputBorder.none,
                hintStyle: TextStyle(color: Color(0xFF9AA5B5), fontSize: 13),
              ),
            ),
          ),
          IconButton(
            onPressed: onSearch,
            tooltip: 'Tìm kiếm',
            icon: const Icon(Icons.arrow_forward, color: Color(0xFF315D96)),
          ),
          IconButton(
            onPressed: onClear,
            tooltip: 'Xóa tìm kiếm',
            icon: const Icon(Icons.close, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
