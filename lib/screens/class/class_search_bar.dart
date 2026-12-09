import 'package:flutter/material.dart';

class ClassSearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const ClassSearchBar({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14, color: Color(0xFF172B4D)),
      decoration: InputDecoration(
        hintText: 'Tìm kiếm theo tên lớp...',
        hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade500),
        prefixIcon: const Icon(Icons.search, color: Color(0xFF315D96)),
        filled: true,
        fillColor: const Color(0xFFF8FAFD),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE5EAF1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF315D96), width: 1.5),
        ),
      ),
    );
  }
}
