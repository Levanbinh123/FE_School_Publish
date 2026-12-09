import 'package:flutter/material.dart';

class MajorSubjectSearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const MajorSubjectSearchBar({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Tìm theo ngành, môn học hoặc năm học...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          tooltip: 'Xóa từ khóa',
          icon: const Icon(Icons.clear),
          onPressed: () => onChanged(''),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
