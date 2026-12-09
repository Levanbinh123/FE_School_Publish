import 'package:flutter/material.dart';

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      );
}

class StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  const StatItem(this.label, this.value, this.icon, {this.color});
}

/// Lưới 2 cột các ô thống kê.
class StatGrid extends StatelessWidget {
  final List<StatItem> items;
  const StatGrid(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 8.0;
      final columns = c.maxWidth >= 1000 ? 4 : c.maxWidth >= 680 ? 3 : c.maxWidth >= 360 ? 2 : 1;
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final it in items)
            SizedBox(
              width: w,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Icon(it.icon,
                        color: it.color ?? Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(it.value,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis),
                          Text(it.label,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).hintColor),
                              overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
            ),
        ],
      );
    });
  }
}

/// Thanh tiến độ (vd: đã thu / dự kiến thu).
class ProgressCard extends StatelessWidget {
  final String title;
  final String leftText;
  final String rightText;
  final double fraction; // 0..1
  const ProgressCard({
    super.key,
    required this.title,
    required this.leftText,
    required this.rightText,
    required this.fraction,
  });

  @override
  Widget build(BuildContext context) {
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('${(f * 100).toStringAsFixed(0)}%',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: f, minHeight: 10),
          ),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(leftText, style: const TextStyle(fontSize: 12)),
            Text(rightText, style: const TextStyle(fontSize: 12)),
          ]),
        ]),
      ),
    );
  }
}
