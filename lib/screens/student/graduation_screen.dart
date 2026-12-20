import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';

typedef _Json = Map<String, dynamic>;

String _decimal(dynamic value) =>
    value is num ? value.toStringAsFixed(2).replaceAll('.', ',') : '—';

String _label(dynamic status) => switch (status) {
  'Passed' => 'Đã đạt',
  'Failed' => 'Chưa đạt',
  'Registered' => 'Đã đăng ký',
  'InProgress' => 'Đang học',
  'AwaitingSemester' => 'Chờ chốt đủ kỳ',
  'NotTaken' => 'Chưa học',
  _ => 'Chưa xác định',
};

class GraduationScreen extends StatefulWidget {
  const GraduationScreen({super.key});

  @override
  State<GraduationScreen> createState() => _GraduationScreenState();
}

class _GraduationScreenState extends State<GraduationScreen> {
  _Json? _data;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = unwrapData(
        await ApiClient.instance.get('/api/student/graduation'),
      );
      if (result is! Map) throw const FormatException();
      if (mounted) setState(() => _data = Map<String, dynamic>.from(result));
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : 'Không đọc được kết quả tốt nghiệp.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kết quả tốt nghiệp'),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : data == null || _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error ?? 'Chưa có dữ liệu.'),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _load,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            )
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1140),
                child: ListView(
                  padding: EdgeInsets.all(
                    MediaQuery.sizeOf(context).width < 600 ? 12 : 24,
                  ),
                  children: [
                    _Overview(data),
                    if (data['record'] is _Json)
                      _Approval(data['record'] as _Json)
                    else if (data['isGraduated'] == true)
                      const _Note('Chưa có hồ sơ lưu tại thời điểm phê duyệt.'),
                    const SizedBox(height: 14),
                    _Curriculum(data),
                    const _Note(
                      'Nhà trường xét các môn bắt buộc, GPA và học phí trước khi công nhận tốt nghiệp.',
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview(this.data);
  final _Json data;

  @override
  Widget build(BuildContext context) {
    final p = data['progress'] as _Json?;
    final graduated = data['isGraduated'] == true;
    final target = p == null
        ? data['requiredCredits'] as int?
        : p['requiredCredits'] as int?;
    final earned = p?['curriculumPassedCredits'] as int?;
    final missing = p?['missingRequiredCount'] as int?;
    final threshold = p?['minimumGpa'];
    final version = data['curriculumVersion'];
    final description = [
      if (data['majorName'] != null) data['majorName'],
      if (version != null)
        'Phiên bản $version'
      else if (data['curriculumId'] == null)
        'Chương trình chung của ngành',
    ].join('   ·   ');
    final text = Theme.of(context).textTheme;
    final metrics = [
      ('Tổng tín chỉ tích lũy', '${p?['cumulativePassedCredits'] ?? '—'}'),
      ('Thuộc chương trình', '${earned ?? '—'}'),
      ('Tín chỉ còn thiếu', '${p?['remainingCredits'] ?? '—'}'),
      ('GPA tích lũy', _decimal(p?['cumulativeGpa4'])),
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, box) {
            final cols = box.maxWidth >= 720 ? 4 : 2;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 8,
                  spacing: 12,
                  children: [
                    Text(
                      data['fullName'] ?? 'Sinh viên',
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _Tag(
                      graduated
                          ? 'Đã tốt nghiệp'
                          : 'Chưa được công nhận tốt nghiệp',
                      checked: graduated,
                    ),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(description, style: text.bodyMedium),
                ],
                const Divider(height: 32),
                Wrap(
                  runSpacing: 18,
                  children: [
                    for (final metric in metrics)
                      SizedBox(
                        width: box.maxWidth / cols,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              metric.$1,
                              style: text.bodyMedium?.copyWith(
                                color: const Color(0xff565656),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              metric.$2,
                              style: text.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                if (target != null && target > 0 && earned != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Đã đạt $earned / $target tín chỉ trong chương trình',
                          style: text.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(100 * earned / target).clamp(0, 100).floor()}%',
                        style: text.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  LinearProgressIndicator(
                    value: (earned / target).clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: const Color(0xffe8e8e8),
                  ),
                ] else if (target != null && target > 0)
                  Text('Yêu cầu tốt nghiệp $target tín chỉ'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 22,
                  runSpacing: 5,
                  children: [
                    if (missing != null)
                      Text(
                        missing == 0
                            ? 'Đã đạt các môn được xếp loại bắt buộc'
                            : 'Còn $missing môn bắt buộc chưa đạt',
                      ),
                    if (threshold != null)
                      Text('GPA tối thiểu ${_decimal(threshold)} / 4'),
                  ],
                ),
                if (p == null)
                  const _Note(
                    'API chưa trả tiến độ hiện tại. Hãy kiểm tra phiên bản máy chủ.',
                  )
                else ...[
                  if (p['hasIncompleteResults'] == true)
                    const _Note(
                      'Tín chỉ và GPA chỉ tính các học kỳ đã chốt đủ điểm.',
                    ),
                  if (earned != null && p['cumulativePassedCredits'] != earned)
                    const _Note(
                      'Tổng tích lũy lấy từ bảng điểm toàn khóa. Khi xét tốt nghiệp, mỗi môn trong chương trình được tính theo số tín chỉ quy định của ngành.',
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Approval extends StatelessWidget {
  const _Approval(this.record);
  final _Json record;

  @override
  Widget build(BuildContext context) {
    final raw = record['approvedAt']?.toString() ?? '';
    final date = DateTime.tryParse(raw);
    return Card(
      margin: const EdgeInsets.only(top: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hồ sơ tại thời điểm phê duyệt',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                Text('Tích lũy ${record['passedCredits'] ?? '—'} tín chỉ'),
                Text(
                  'Trong chương trình ${record['curriculumPassedCredits'] ?? '—'} / ${record['requiredCredits'] ?? '—'} tín chỉ',
                ),
                Text('GPA tốt nghiệp ${_decimal(record['gpa'])}'),
                Text('GPA tối thiểu ${_decimal(record['minimumGpa'])}'),
                if (date != null)
                  Text(
                    'Ngày duyệt ${DateFormat('dd/MM/yyyy HH:mm').format(date)} UTC',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        height: 1.45,
        color: Color(0xff595959),
      ),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.checked = false});
  final String label;
  final bool checked;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: checked ? const Color(0xff242424) : const Color(0xffefefef),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Text(
        label,
        style: TextStyle(
          color: checked ? Colors.white : const Color(0xff343434),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

enum _Filter {
  all('Tất cả'),
  requiredMissing('Bắt buộc chưa đạt'),
  incomplete('Chưa hoàn thành'),
  passed('Đã đạt');

  const _Filter(this.label);
  final String label;
}

class _Curriculum extends StatefulWidget {
  const _Curriculum(this.data);
  final _Json data;
  @override
  State<_Curriculum> createState() => _CurriculumState();
}

class _CurriculumState extends State<_Curriculum> {
  String _search = '';
  _Filter _filter = _Filter.all;

  bool _matches(_Json subject) {
    final matchesText = '${subject['name']} #${subject['subjectId']}'
        .toLowerCase()
        .contains(_search);
    final passed = subject['isPassed'] == true;
    return matchesText &&
        switch (_filter) {
          _Filter.all => true,
          _Filter.requiredMissing => subject['isRequired'] == true && !passed,
          _Filter.incomplete => !passed,
          _Filter.passed => passed,
        };
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final all = asList(data['subjects']);
    final groups = <int, List<_Json>>{};
    for (final subject in all.where(_matches)) {
      final year = subject['yearLevel'] as int? ?? 0;
      (groups[year] ??= []).add(subject);
    }
    final required = all.where((s) => s['isRequired'] == true);
    final electives = all.where((s) => s['isRequired'] == false);
    final unknown = all.length - required.length - electives.length;
    final text = Theme.of(context).textTheme;
    String count(Iterable<_Json> rows) =>
        '${rows.where((s) => s['isPassed'] == true).length}/${rows.length}';
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 840;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chương trình đào tạo',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (data['validVersion'] == false)
                      const _Note(
                        'Phiên bản đã gán chưa được công bố hoặc không phù hợp với ngành. Vui lòng liên hệ phòng đào tạo.',
                      )
                    else if (all.isEmpty)
                      const _Note(
                        'Chưa có danh sách môn học cho chương trình này.',
                      )
                    else ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 18,
                        runSpacing: 5,
                        children: [
                          Text('Đã đạt ${count(all)} môn'),
                          Text('Bắt buộc ${count(required)}'),
                          Text('Tự chọn ${count(electives)}'),
                          if (unknown > 0) Text('Chưa phân loại $unknown môn'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 14,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: wide ? 264 : double.infinity,
                            child: TextField(
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.search),
                                hintText: 'Tìm tên hoặc mã môn',
                                isDense: true,
                              ),
                              onChanged: (value) => setState(
                                () => _search = value.trim().toLowerCase(),
                              ),
                            ),
                          ),
                          Wrap(
                            spacing: 7,
                            runSpacing: 6,
                            children: [
                              for (final option in _Filter.values)
                                ChoiceChip(
                                  label: Text(option.label),
                                  selected: _filter == option,
                                  showCheckmark: false,
                                  selectedColor: const Color(0xff242424),
                                  backgroundColor: Colors.white,
                                  labelStyle: TextStyle(
                                    color: _filter == option
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _filter = option),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (groups.isEmpty && all.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    _filter == _Filter.requiredMissing && _search.isEmpty
                        ? 'Không có môn bắt buộc nào chưa đạt.'
                        : 'Không tìm thấy môn học phù hợp.',
                  ),
                ),
              if (wide && groups.isNotEmpty) const _Header(),
              for (final group in groups.entries) ...[
                Container(
                  color: const Color(0xfff1f1f1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  child: Text(
                    group.key > 0 ? 'Năm ${group.key}' : 'Chưa phân năm',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                for (final subject in group.value) ...[
                  _SubjectRow(subject, wide: wide),
                  const Divider(height: 1),
                ],
              ],
              if (all.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 0, 18, 16),
                  child: _Note(
                    'Điểm hiển thị là kết quả được tính vào GPA tích lũy. Mỗi môn chỉ được cộng tín chỉ một lần.',
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Columns extends StatelessWidget {
  const _Columns(this.cells);
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (int i = 0; i < cells.length; i++)
        Expanded(
          flex: const [32, 13, 9, 16, 13, 17][i],
          child: Padding(
            padding: EdgeInsets.only(right: i == cells.length - 1 ? 0 : 8),
            child: cells[i],
          ),
        ),
    ],
  );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
    child: DefaultTextStyle.merge(
      style: const TextStyle(
        color: Color(0xff505050),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      child: const _Columns([
        Text('Môn học'),
        Text('Loại môn'),
        Text('Tín chỉ'),
        Text('Học kỳ'),
        Text('Điểm'),
        Text('Kết quả'),
      ]),
    ),
  );
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow(this.subject, {required this.wide});
  final _Json subject;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final s = subject;
    final type = switch (s['isRequired']) {
      true => 'Bắt buộc',
      false => 'Tự chọn',
      _ => 'Chưa phân loại',
    };
    final prereqs = (s['prerequisites'] as List? ?? []).join(', ');
    final semester = [
      if ((s['sessionName'] ?? '').toString().isNotEmpty) s['sessionName'],
      if ((s['academicYear'] ?? '').toString().isNotEmpty) s['academicYear'],
    ].join(' · ');
    final score = [
      if (s['totalScore'] != null) _decimal(s['totalScore']),
      if ((s['letterGrade'] ?? '').toString().isNotEmpty) s['letterGrade'],
    ].join(' · ');
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s['name'] ?? 'Môn học',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        const SizedBox(height: 4),
        Text(
          [
            '#${s['subjectId']}',
            if (prereqs.isNotEmpty) 'Cần đạt $prereqs',
          ].join('   ·   '),
          style: const TextStyle(fontSize: 13, color: Color(0xff626262)),
        ),
      ],
    );
    final result = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Tag(_label(s['resultStatus']), checked: s['isPassed'] == true),
        if (s['pendingStatus'] != null)
          Text(
            'Lần mới · ${_label(s['pendingStatus'])}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: wide
          ? _Columns([
              title,
              Text(type),
              Text('${s['credits']}'),
              Text(semester.isEmpty ? '—' : semester),
              Text(score.isEmpty ? '—' : score),
              result,
            ])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 9),
                Text('$type   ·   ${s['credits']} tín chỉ'),
                if (semester.isNotEmpty) Text(semester),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [result, if (score.isNotEmpty) Text('Điểm $score')],
                ),
              ],
            ),
    );
  }
}
