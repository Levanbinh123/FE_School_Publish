import 'package:flutter/material.dart';

class MajorSubjectHeader extends StatelessWidget {
  final VoidCallback onAddPressed;
  final VoidCallback onRefreshPressed;

  const MajorSubjectHeader({
    super.key,
    required this.onAddPressed,
    required this.onRefreshPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        const SizedBox(
          width: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quản lý môn học theo ngành',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'Gán môn học và quản lý chương trình đào tạo.',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: onRefreshPressed,
              icon: const Icon(Icons.refresh),
            ),
            FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add),
              label: const Text('Gán môn'),
            ),
          ],
        ),
      ],
    );
  }
}
