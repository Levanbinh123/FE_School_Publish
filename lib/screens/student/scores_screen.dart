import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';

class _ScoreRow {
  final EnrollItem enroll;
  final StudentScoreViewModel? score;

  const _ScoreRow({required this.enroll, required this.score});
}

class _SessionScores {
  final SessionItem session;
  final String academicYear;
  final List<_ScoreRow> rows;

  const _SessionScores({
    required this.session,
    required this.academicYear,
    required this.rows,
  });
}

class _ScoresData {
  final List<_SessionScores> sessions;

  const _ScoresData(this.sessions);

  List<String> get academicYears {
    final years = sessions.map((e) => e.academicYear).toSet().toList();
    years.sort((a, b) => b.compareTo(a));
    return years;
  }

  List<_SessionScores> sessionsOfYear(String year) {
    final result = sessions.where((e) => e.academicYear == year).toList();

    result.sort((a, b) {
      final compare = a.session.semesterNumber.compareTo(
        b.session.semesterNumber,
      );

      if (compare != 0) return compare;

      return a.session.start.compareTo(b.session.start);
    });

    return result;
  }
}

class ScoresScreen extends StatefulWidget {
  const ScoresScreen({super.key});

  @override
  State<ScoresScreen> createState() => _ScoresScreenState();
}

class _ScoresScreenState extends State<ScoresScreen> {
  late Future<_ScoresData> _future;

  String? _selectedYear;
  int? _selectedSessionId;

  static const Color primary = Color(0xFF496B8D);
  static const Color background = Color(0xFFF5F7F9);
  static const Color border = Color(0xFFDCE3E9);
  static const Color textColor = Color(0xFF293746);
  static const Color subText = Color(0xFF7B8794);
  static const Color headerColor = Color(0xFFE8EFF5);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  // ======================== LOAD DATA ========================

  Future<_ScoresData> _load() async {
    final results = await Future.wait([
      SchoolApi.instance.myScores(),
      SchoolApi.instance.sessions(),
    ]);

    final scores = results[0] as List<StudentScoreViewModel>;
    final sessions = results[1] as List<SessionItem>;

    final scoreByEnrollId = <int, StudentScoreViewModel>{
      for (final score in scores) score.enrollId: score,
    };

    final sessionResults = <_SessionScores>[];

    for (final session in sessions) {
      final enrollments = await SchoolApi.instance.myEnrollments(session.id);

      final rows = enrollments.map((enroll) {
        return _ScoreRow(enroll: enroll, score: scoreByEnrollId[enroll.id]);
      }).toList();

      sessionResults.add(
        _SessionScores(
          session: session,
          academicYear: _academicYearOf(session),
          rows: rows,
        ),
      );
    }

    sessionResults.sort((a, b) {
      final yearCompare = b.academicYear.compareTo(a.academicYear);

      if (yearCompare != 0) return yearCompare;

      return a.session.semesterNumber.compareTo(b.session.semesterNumber);
    });

    return _ScoresData(sessionResults);
  }

  String _academicYearOf(SessionItem session) {
    final value = session.academicYear.trim();

    if (value.isNotEmpty) return value;

    return '${session.start.year}-${session.end.year}';
  }

  Future<void> _reload() async {
    final future = _load();

    setState(() {
      _future = future;
    });

    await future;
  }

  // ======================== SELECTION ========================

  void _selectYear(String year, _ScoresData data) {
    final sessions = data.sessionsOfYear(year);

    setState(() {
      _selectedYear = year;
      _selectedSessionId = sessions.isEmpty ? null : sessions.first.session.id;
    });
  }

  void _selectSession(int sessionId) {
    setState(() {
      _selectedSessionId = sessionId;
    });
  }

  // ======================== MAIN UI ========================

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: FutureBuilder<_ScoresData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildError(snapshot.error.toString());
          }

          final data = snapshot.data;

          if (data == null || data.sessions.isEmpty) {
            return _buildEmpty('Chưa có dữ liệu học kỳ hoặc đăng ký học phần.');
          }

          final years = data.academicYears;

          if (years.isEmpty) {
            return _buildEmpty('Chưa có năm học.');
          }

          if (_selectedYear == null || !years.contains(_selectedYear)) {
            _selectedYear = years.first;
          }

          final yearSessions = data.sessionsOfYear(_selectedYear!);

          if (yearSessions.isEmpty) {
            return _buildEmpty('Năm học này chưa có học kỳ.');
          }

          if (_selectedSessionId == null ||
              !yearSessions.any((e) => e.session.id == _selectedSessionId)) {
            _selectedSessionId = yearSessions.first.session.id;
          }

          final selectedSession = yearSessions.firstWhere(
            (e) => e.session.id == _selectedSessionId,
          );

          final annualRows = yearSessions.expand((e) => e.rows).toList();

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeader(),

                const SizedBox(height: 18),

                _buildFilters(data, years, yearSessions),

                const SizedBox(height: 16),

                _buildAnnualSummary(annualRows, _selectedYear!),

                const SizedBox(height: 16),

                _buildSemesterSummary(
                  selectedSession.rows,
                  selectedSession.session.name,
                ),

                const SizedBox(height: 20),

                _buildTableTitle(selectedSession),

                const SizedBox(height: 10),

                if (selectedSession.rows.isEmpty)
                  _buildEmpty('Bạn chưa đăng ký môn học trong học kỳ này.')
                else
                  _buildExcelTable(selectedSession.rows),

                const SizedBox(height: 16),

                _buildNote(),

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  // ======================== HEADER ========================

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: headerColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.table_chart_outlined,
            color: primary,
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bảng điểm của tôi',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Kết quả học tập theo năm học và học kỳ',
                style: TextStyle(fontSize: 12, color: subText),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Tải lại',
          onPressed: _reload,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  // ======================== FILTERS ========================

  Widget _buildFilters(
    _ScoresData data,
    List<String> years,
    List<_SessionScores> sessions,
  ) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chọn thời gian học tập',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 14),

          const Text('Năm học', style: TextStyle(fontSize: 12, color: subText)),
          const SizedBox(height: 6),

          DropdownButtonFormField<String>(
            value: _selectedYear,
            isExpanded: true,
            decoration: _inputDecoration(),
            items: years.map((year) {
              return DropdownMenuItem(
                value: year,
                child: Text('Năm học $year'),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                _selectYear(value, data);
              }
            },
          ),

          const SizedBox(height: 12),

          const Text('Học kỳ', style: TextStyle(fontSize: 12, color: subText)),
          const SizedBox(height: 6),

          DropdownButtonFormField<int>(
            value: _selectedSessionId,
            isExpanded: true,
            decoration: _inputDecoration(),
            items: sessions.map((item) {
              final semester = item.session.semesterNumber;

              final label = semester > 0
                  ? 'Học kỳ $semester - ${item.session.name}'
                  : item.session.name;

              return DropdownMenuItem(
                value: item.session.id,
                child: Text(label, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                _selectSession(value);
              }
            },
          ),
        ],
      ),
    );
  }

  // ======================== SUMMARY ========================

  Widget _buildAnnualSummary(List<_ScoreRow> rows, String year) {
    final finalized = _finalizedRows(rows);
    final totalCredits = _totalCredits(finalized);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TỔNG KẾT NĂM HỌC $year',
            style: const TextStyle(
              color: primary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _summaryValue(
                  'GPA trung bình',
                  _averageGpa(rows),
                  Icons.school_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryValue(
                  'Điểm trung bình',
                  _averageTotal(rows),
                  Icons.bar_chart_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryValue(
                  'Tín chỉ đã chốt',
                  '$totalCredits',
                  Icons.check_circle_outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Có ${finalized.length} môn đã chốt điểm. '
            'Điểm trung bình được tính theo trọng số tín chỉ.',
            style: const TextStyle(fontSize: 11, color: subText),
          ),
        ],
      ),
    );
  }

  Widget _buildSemesterSummary(List<_ScoreRow> rows, String semesterName) {
    final finalized = _finalizedRows(rows);
    final pending = rows.where((e) {
      return e.score == null || !e.score!.isFinalized;
    }).length;

    final totalCredits = _totalCredits(finalized);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TỔNG QUAN $semesterName'.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: subText,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _summaryValue(
                  'GPA học kỳ',
                  _averageGpa(rows),
                  Icons.school_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryValue(
                  'Điểm trung bình',
                  _averageTotal(rows),
                  Icons.show_chart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryValue(
                  'Chưa chốt',
                  '$pending',
                  Icons.pending_actions_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${finalized.length} môn đã chốt · '
            '$totalCredits tín chỉ được tính',
            style: const TextStyle(fontSize: 11, color: subText),
          ),
        ],
      ),
    );
  }

  Widget _summaryValue(String title, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: primary, size: 19),
        const SizedBox(height: 7),
        Text(
          value,
          style: const TextStyle(
            color: textColor,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(title, style: const TextStyle(color: subText, fontSize: 11)),
      ],
    );
  }

  // ======================== EXCEL TABLE ========================

  Widget _buildTableTitle(_SessionScores data) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'CHI TIẾT ĐIỂM CÁC MÔN',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),
        Text(
          '${data.rows.length} môn học',
          style: const TextStyle(color: subText, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildExcelTable(List<_ScoreRow> rows) {
    final finalized = _finalizedRows(rows);
    final average = _averageTotal(rows);
    final averageGpa = _averageGpa(rows);
    final totalCredits = _totalCredits(finalized);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 0,
            horizontalMargin: 0,
            headingRowHeight: 48,
            dataRowMinHeight: 54,
            dataRowMaxHeight: 62,
            dividerThickness: 0,
            headingRowColor: const WidgetStatePropertyAll(Color(0xFFDCE7F0)),
            columns: [
              _excelColumn('STT', 48),
              _excelColumn('Mã ĐK', 70),
              _excelColumn('Tên môn học', 190),
              _excelColumn('Tín chỉ', 70),
              _excelColumn('Chuyên cần', 95),
              _excelColumn('Quiz', 75),
              _excelColumn('Giữa kỳ', 85),
              _excelColumn('Cuối kỳ', 85),
              _excelColumn('Tổng điểm', 95),
              _excelColumn('Điểm chữ', 85),
              _excelColumn('GPA', 75),
              _excelColumn('Trạng thái', 115),
            ],
            rows: [
              ...List.generate(rows.length, (index) {
                final row = rows[index];
                final score = row.score;

                final rowColor = index.isEven
                    ? Colors.white
                    : const Color(0xFFF7F9FB);

                return DataRow(
                  color: WidgetStatePropertyAll(rowColor),
                  cells: [
                    _excelCell('${index + 1}', 48),

                    _excelCell('${row.enroll.id}', 70),

                    _excelCell(
                      row.enroll.subjectName,
                      190,
                      align: TextAlign.left,
                      bold: true,
                    ),

                    _excelCell('${row.enroll.credits}', 70),

                    _excelCell(_formatScore(score?.attendanceScore), 95),

                    _excelCell(_formatScore(score?.quizScore), 75),

                    _excelCell(_formatScore(score?.midtermScore), 85),

                    _excelCell(_formatScore(score?.finalScore), 85),

                    _excelCell(
                      score == null ? '—' : score.totalScore.toStringAsFixed(2),
                      95,
                      bold: true,
                    ),

                    _excelCell(
                      score == null || score.letterGrade.isEmpty
                          ? '—'
                          : score.letterGrade,
                      85,
                      bold: true,
                      color: primary,
                    ),

                    _excelCell(
                      score == null ? '—' : score.gpa.toStringAsFixed(2),
                      75,
                      bold: true,
                    ),

                    DataCell(
                      SizedBox(
                        width: 115,
                        child: Center(child: _status(score)),
                      ),
                    ),
                  ],
                );
              }),

              // Hàng tổng kết cuối bảng.
              DataRow(
                color: const WidgetStatePropertyAll(Color(0xFFEAF0F5)),
                cells: [
                  _excelCell('', 48),
                  _excelCell('', 70),

                  _excelCell(
                    'TRUNG BÌNH',
                    190,
                    align: TextAlign.left,
                    bold: true,
                  ),

                  _excelCell('$totalCredits', 70, bold: true),

                  _excelCell('—', 95),
                  _excelCell('—', 75),
                  _excelCell('—', 85),
                  _excelCell('—', 85),

                  _excelCell(average, 95, bold: true, color: primary),

                  _excelCell('', 85),

                  _excelCell(averageGpa, 75, bold: true, color: primary),

                  DataCell(
                    SizedBox(
                      width: 115,
                      child: Center(
                        child: Text(
                          '${finalized.length}/${rows.length} môn',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  DataColumn _excelColumn(String title, double width) {
    return DataColumn(
      label: _excelBox(
        width,
        Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),
        isHeader: true,
      ),
    );
  }

  DataCell _excelCell(
    String value,
    double width, {
    TextAlign align = TextAlign.center,
    bool bold = false,
    Color color = textColor,
  }) {
    return DataCell(
      _excelBox(
        width,
        Container(
          alignment: align == TextAlign.left
              ? Alignment.centerLeft
              : Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: Text(
            value,
            textAlign: align,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _excelBox(double width, Widget child, {bool isHeader = false}) {
    return Container(
      width: width,
      height: isHeader ? 48 : 60,
      decoration: BoxDecoration(
        border: Border(
          right: const BorderSide(color: border, width: 0.7),
          bottom: BorderSide(
            color: isHeader ? const Color(0xFFCBD7E1) : border,
            width: 0.7,
          ),
        ),
      ),
      child: child,
    );
  }

  // ======================== STATUS ========================

  Widget _status(StudentScoreViewModel? score) {
    if (score == null) {
      return _statusChip('Chưa có điểm', const Color(0xFFF0F2F4), subText);
    }

    if (score.isFinalized) {
      return _statusChip(
        'Đã chốt',
        const Color(0xFFE5F1EA),
        const Color(0xFF397653),
      );
    }

    return _statusChip(
      'Tạm tính',
      const Color(0xFFFFF2DF),
      const Color(0xFF9A6A25),
    );
  }

  Widget _statusChip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }

  // ======================== CALCULATIONS ========================

  /// Chỉ lấy các môn đã chốt và có số tín chỉ hợp lệ.
  List<_ScoreRow> _finalizedRows(List<_ScoreRow> rows) {
    return rows.where((row) {
      return row.score != null &&
          row.score!.isFinalized &&
          row.enroll.credits > 0;
    }).toList();
  }

  /// Tổng tín chỉ của các môn đã chốt.
  int _totalCredits(List<_ScoreRow> rows) {
    return rows.fold<int>(0, (sum, row) => sum + row.enroll.credits);
  }

  /// Điểm trung bình có trọng số tín chỉ.
  ///
  /// Công thức:
  /// Tổng (điểm môn × tín chỉ môn) / Tổng tín chỉ
  String _averageTotal(List<_ScoreRow> rows) {
    final validRows = _finalizedRows(rows);

    if (validRows.isEmpty) return '—';

    final totalCredits = _totalCredits(validRows);

    if (totalCredits <= 0) return '—';

    final weightedTotal = validRows.fold<double>(0, (sum, row) {
      return sum + row.score!.totalScore * row.enroll.credits;
    });

    return (weightedTotal / totalCredits).toStringAsFixed(2);
  }

  /// GPA trung bình có trọng số tín chỉ.
  String _averageGpa(List<_ScoreRow> rows) {
    final validRows = _finalizedRows(rows);

    if (validRows.isEmpty) return '—';

    final totalCredits = _totalCredits(validRows);

    if (totalCredits <= 0) return '—';

    final weightedGpa = validRows.fold<double>(0, (sum, row) {
      return sum + row.score!.gpa * row.enroll.credits;
    });

    return (weightedGpa / totalCredits).toStringAsFixed(2);
  }

  String _formatScore(double? value) {
    if (value == null) return '—';

    return value.toStringAsFixed(1);
  }

  // ======================== NOTES ========================

  Widget _buildNote() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F3F6),
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ghi chú',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: textColor,
              fontSize: 12,
            ),
          ),
          SizedBox(height: 7),
          Text(
            '• Dấu — nghĩa là chưa có dữ liệu điểm.\n'
            '• Tạm tính: giáo viên chưa tổng kết điểm môn học.\n'
            '• Đã chốt: điểm môn học đã được tổng kết.\n'
            '• Điểm trung bình và GPA được tính theo trọng số tín chỉ.\n'
            '• Môn chưa chốt hoặc không có tín chỉ hợp lệ không được tính '
            'vào điểm trung bình.',
            style: TextStyle(color: subText, fontSize: 11, height: 1.6),
          ),
        ],
      ),
    );
  }

  // ======================== COMMON WIDGETS ========================

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: const Color(0xFFF8FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: primary),
      ),
    );
  }

  Widget _buildEmpty(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_outlined, size: 48, color: subText),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: subText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 42, color: Colors.redAccent),
            const SizedBox(height: 12),
            const Text(
              'Không tải được bảng điểm',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: subText, fontSize: 12),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
