import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

class _AttData {
  final List<AttendanceItem> items;
  final Map<int, String> scheduleNames;
  final Set<int> scheduleIds;

  _AttData(this.items, this.scheduleNames, this.scheduleIds);
}

enum _AttendanceFilter { all, present, absent }

class AttendanceScreen extends StatefulWidget {
  final int classSessionId;

  const AttendanceScreen({super.key, required this.classSessionId});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  _AttendanceFilter _filter = _AttendanceFilter.all;
  String _search = '';

  Future<_AttData> _load() async {
    final results = await Future.wait([
      SchoolApi.instance.myAttendance(),
      SchoolApi.instance.mySchedule(includeHistory: true),
    ]);

    final attendance = results[0] as List<AttendanceItem>;
    final schedules = results[1] as List<ScheduleItem>;

    // Lấy các lịch học thuộc lớp học phần đang chọn.
    final classSchedules = schedules
        .where((s) => s.classSessionId == widget.classSessionId)
        .toList();

    final scheduleIds = classSchedules.map((s) => s.id).toSet();

    final names = <int, String>{
      for (final s in classSchedules) s.id: s.subjectName,
    };

    // Chỉ lấy điểm danh thuộc những lịch học của lớp này.
    final filteredAttendance = attendance
        .where((a) => scheduleIds.contains(a.scheduleId))
        .toList();

    return _AttData(filteredAttendance, names, scheduleIds);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AsyncBody<_AttData>(
      load: _load,
      builder: (context, data, reload) {
        final items = [...data.items]..sort((a, b) => b.date.compareTo(a.date));

        final total = items.length;
        final present = items.where((e) => e.present).length;
        final absent = total - present;
        final rate = total == 0 ? 0.0 : present / total;

        final filtered = items.where((a) {
          final matchesFilter = switch (_filter) {
            _AttendanceFilter.all => true,
            _AttendanceFilter.present => a.present,
            _AttendanceFilter.absent => !a.present,
          };

          final subject =
              data.scheduleNames[a.scheduleId] ?? 'Lịch học #${a.scheduleId}';

          final keyword = _search.trim().toLowerCase();

          final matchesSearch =
              subject.toLowerCase().contains(keyword) ||
              (a.note ?? '').toLowerCase().contains(keyword);

          return matchesFilter && matchesSearch;
        }).toList();

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _buildOverview(
                context,
                total: total,
                present: present,
                absent: absent,
                rate: rate,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Text(
                    'Lịch sử điểm danh',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filtered.length} buổi',
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Tìm theo tên môn học, ghi chú...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _search = ''),
                        )
                      : null,
                  filled: true,
                  fillColor: cs.surfaceContainerHighest.withOpacity(0.45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onChanged: (value) => setState(() => _search = value),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  _filterChip(
                    label: 'Tất cả',
                    count: total,
                    filter: _AttendanceFilter.all,
                  ),
                  _filterChip(
                    label: 'Có mặt',
                    count: present,
                    filter: _AttendanceFilter.present,
                  ),
                  _filterChip(
                    label: 'Vắng',
                    count: absent,
                    filter: _AttendanceFilter.absent,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                _buildEmptyResult(context)
              else
                for (final a in filtered)
                  _buildAttendanceCard(
                    context,
                    item: a,
                    subjectName:
                        data.scheduleNames[a.scheduleId] ??
                        'Lịch học #${a.scheduleId}',
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverview(
    BuildContext context, {
    required int total,
    required int present,
    required int absent,
    required double rate,
  }) {
    final cs = Theme.of(context).colorScheme;
    final percent = (rate * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [cs.primary, cs.primary.withOpacity(0.78)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.fact_check_outlined,
                    color: Colors.white,
                    size: 25,
                  ),
                  SizedBox(width: 9),
                  Text(
                    'Tỷ lệ chuyên cần',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$percent%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '$present / $total buổi có mặt',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                  value: rate,
                  minHeight: 10,
                  backgroundColor: Colors.white.withOpacity(0.25),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                total == 0
                    ? 'Chưa có dữ liệu điểm danh'
                    : 'Bạn đã có mặt $present trên tổng số $total buổi học',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                title: 'Tổng số buổi',
                value: '$total',
                icon: Icons.calendar_month_outlined,
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                context,
                title: 'Có mặt',
                value: '$present',
                icon: Icons.check_circle_outline,
                color: Colors.green.shade700,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                context,
                title: 'Vắng',
                value: '$absent',
                icon: Icons.cancel_outlined,
                color: cs.error,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required int count,
    required _AttendanceFilter filter,
  }) {
    final selected = _filter == filter;

    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      avatar: selected ? const Icon(Icons.check, size: 16) : null,
      label: Text('$label ($count)'),
      onSelected: (_) => setState(() => _filter = filter),
    );
  }

  Widget _buildAttendanceCard(
    BuildContext context, {
    required AttendanceItem item,
    required String subjectName,
  }) {
    final cs = Theme.of(context).colorScheme;
    final color = item.present ? Colors.green.shade700 : cs.error;

    final background = item.present
        ? Colors.green.withOpacity(0.08)
        : cs.errorContainer.withOpacity(0.45);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withOpacity(0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                item.present
                    ? Icons.check_circle_outline
                    : Icons.event_busy_outlined,
                color: color,
                size: 25,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjectName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        fmtDate(item.date),
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if ((item.note ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        'Ghi chú: ${item.note}',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                item.present ? 'Có mặt' : 'Vắng',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyResult(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off_outlined, size: 42, color: cs.onSurfaceVariant),
          const SizedBox(height: 12),
          const Text(
            'Không tìm thấy buổi điểm danh',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            'Thử thay đổi từ khóa hoặc bộ lọc.',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
