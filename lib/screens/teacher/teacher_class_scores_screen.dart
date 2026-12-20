import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:school_app_admin/core/api_client.dart';
import 'package:school_app_admin/core/models.dart';
import 'package:school_app_admin/widgets/form_sheet.dart';
import 'package:school_app_admin/core/school_api.dart';

/// Màn hình bảng điểm của một lớp học phần cụ thể.
class TeacherClassScoresScreen extends StatefulWidget {
  final TeacherClassSession classSession;

  const TeacherClassScoresScreen({super.key, required this.classSession});

  @override
  State<TeacherClassScoresScreen> createState() =>
      _TeacherClassScoresScreenState();
}

class _TeacherClassScoresScreenState extends State<TeacherClassScoresScreen> {
  List<StudentScoreViewModel> _students = [];

  late final AppLifecycleListener _lifecycle;
  int _request = 0;
  bool _loadingStudents = true;
  bool _calculating = false;
  bool _requestingCorrection = false;
  String _searchText = '';

  int get _classSessionId => widget.classSession.id;
  int get _finalizedCount => _students.where((e) => e.isFinalized).length;

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _lifecycle = AppLifecycleListener(onResume: () {
      if (!_calculating && ModalRoute.of(context)?.isCurrent == true) {
        _loadStudents();
      }
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    if (!mounted) return;
    final request = ++_request;
    setState(() {
      _loadingStudents = true;
      _students = [];
    });

    try {
      final result = await SchoolApi.instance.getClassSessionStudents(
        _classSessionId,
      );

      if (!mounted || request != _request) return;
      setState(() {
        _students = result;
        _loadingStudents = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() => _loadingStudents = false);
      _showMessage('Không tải được bảng điểm: $e');
    }
  }

  Future<void> _calculateClassScores({bool finalize = true}) async {
    if (_students.isEmpty) {
      _showMessage('Môn học chưa có sinh viên.');
      return;
    }

    if (_finalizedCount == _students.length) {
      _showMessage('Toàn bộ sinh viên đã chốt điểm.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(finalize ? 'Xác nhận chốt điểm' : 'Tính điểm nháp'),
        content: Text(
          finalize
              ? 'Chốt điểm các sinh viên chưa chốt? Sau khi chốt chỉ được sửa qua yêu cầu Admin phê duyệt.'
              : 'Tính và lưu điểm nháp cho các sinh viên chưa chốt?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _calculating = true);

    try {
      final result = await SchoolApi.instance.calculateClassScores(
        _classSessionId,
        finalize: finalize,
      );

      if (!mounted) return;
      setState(() {
        _students = result;
        _calculating = false;
      });
      _showMessage(finalize ? 'Đã chốt điểm lớp.' : 'Đã lưu điểm nháp.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _calculating = false);
      _showMessage('Không thể tính điểm: $e');
      await _loadStudents();
    }
  }

  Future<void> _finalizeOneScore(StudentScoreViewModel student) async {
    if (!student.hasScore || student.id <= 0) {
      _showMessage('Sinh viên chưa có bảng điểm.');
      return;
    }

    if (student.isFinalized) {
      _showMessage('Bảng điểm đã được chốt.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Chốt bảng điểm'),
        content: Text(
          'Bạn có chắc muốn chốt bảng điểm của '
          '${student.studentName} không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Chốt điểm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await SchoolApi.instance.finalizeScore(student.id, student.enrollId);
      if (!mounted) return;
      _showMessage('Đã chốt điểm sinh viên.');
      await _loadStudents();
    } catch (e) {
      if (!mounted) return;
      _showMessage('Không thể chốt điểm: $e');
    }
  }

  Future<void> _requestCorrection(StudentScoreViewModel student) async {
    if (_requestingCorrection || !student.hasScore ||
        !student.isFinalized || student.id <= 0 || widget.classSession.isCancelled) return;

    final v = await showFormSheet(
      context,
      title: 'Yêu cầu sửa điểm',
      note: '${student.studentName} • ${widget.classSession.label}\n'
          'Điểm hiện tại: ${student.totalScore.toStringAsFixed(2)}. '
          'Điểm chỉ thay đổi sau khi Admin phê duyệt, trong học kỳ còn hiệu lực.',
      submitText: 'Gửi yêu cầu',
      fields: [
        FieldSpec('attendance', 'Điểm danh', kind: FieldKind.decimal,
          initial: student.attendanceScore, min: 0, max: 10,
          enabled: widget.classSession.hasAttendance),
        FieldSpec('quiz', 'Bài tập', kind: FieldKind.decimal, initial: student.quizScore, min: 0, max: 10),
        FieldSpec('midterm', 'Giữa kỳ', kind: FieldKind.decimal, initial: student.midtermScore, min: 0, max: 10),
        FieldSpec('final', 'Cuối kỳ', kind: FieldKind.decimal, initial: student.finalScore, min: 0, max: 10),
        const FieldSpec('reason', 'Lý do sửa điểm', maxLines: 3),
      ],
      validate: (v) {
        if ((v['reason'] as String).length > 1000) return 'Lý do tối đa 1000 ký tự.';
        if (v['attendance'] == student.attendanceScore &&
            v['quiz'] == student.quizScore &&
            v['midterm'] == student.midtermScore &&
            v['final'] == student.finalScore) return 'Chưa có điểm nào thay đổi.';
        return null;
      },
    );
    if (v == null || !mounted) return;

    setState(() => _requestingCorrection = true);
    try {
      await ApiClient.instance.post(
        '/api/grade-corrections/class/$_classSessionId/score/${student.id}',
        body: {
          'attendance': v['attendance'],
          'quiz': v['quiz'],
          'midterm': v['midterm'],
          'final': v['final'],
          'reason': v['reason'],
        },
      );
      if (mounted) _showMessage('Đã gửi yêu cầu sửa điểm. Xem trạng thái trong Nghiệp vụ bổ sung.');
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.statusCode == 409
          ? 'Không thể gửi: học kỳ đã khóa hoặc bản ghi đã có yêu cầu chờ duyệt. ${e.message}'
          : e.message);
    } catch (e) {
      if (mounted) _showMessage('Không gửi được yêu cầu: $e');
    } finally {
      if (mounted) setState(() => _requestingCorrection = false);
    }
  }

  Future<void> _createDraftScore() async {
    try {
      final allEnrolls = await SchoolApi.instance.getEligibleEnrollsForScore();

      if (!mounted) return;

      final eligible = allEnrolls
          .where((e) => e.classSessionId == _classSessionId)
          .where(
            (e) =>
                !_students.any((s) => s.enrollId == e.enrollId && s.hasScore),
          )
          .toList();

      if (eligible.isEmpty) {
        _showMessage('Không có sinh viên phù hợp để tạo bảng điểm nháp.');
        return;
      }

      int? selectedEnrollId = eligible.first.enrollId;

      final selectedId = await showDialog<int>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Tạo bảng điểm nháp'),
            content: DropdownButtonFormField<int>(
              value: selectedEnrollId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Chọn sinh viên',
                border: OutlineInputBorder(),
              ),
              items: eligible.map((e) {
                return DropdownMenuItem<int>(
                  value: e.enrollId,
                  child: Text(
                    'Sinh viên ID ${e.studentId} - Enroll #${e.enrollId}',
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setDialogState(() => selectedEnrollId = value);
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: selectedEnrollId == null
                    ? null
                    : () => Navigator.pop(dialogContext, selectedEnrollId),
                child: const Text('Tạo bảng điểm'),
              ),
            ],
          ),
        ),
      );

      if (selectedId == null) return;

      final message = await SchoolApi.instance.createDraftScore(selectedId);
      if (!mounted) return;
      _showMessage(message);
      await _loadStudents();
    } catch (e) {
      if (!mounted) return;
      _showMessage('Không thể tạo bảng điểm nháp: $e');
    }
  }

  Future<void> _showGradeConfiguration() async {
    await showDialog(
      context: context,
      builder: (_) =>
          _GradeConfigurationDialog(classSession: widget.classSession),
    );
  }

  Future<void> _exportExcel() async {
    if (_students.isEmpty) {
      _showMessage('Không có dữ liệu để xuất Excel.');
      return;
    }

    try {
      final excel = Excel.createExcel();
      final sheet = excel['BangDiem'];

      sheet.appendRow([TextCellValue('BẢNG ĐIỂM LỚP HỌC PHẦN')]);
      sheet.appendRow([
        TextCellValue('Môn học'),
        TextCellValue(widget.classSession.label),
      ]);
      sheet.appendRow([
        TextCellValue('Tổng số sinh viên'),
        IntCellValue(_students.length),
      ]);
      sheet.appendRow([]);

      sheet.appendRow([
        TextCellValue('STT'),
        TextCellValue('Mã sinh viên'),
        TextCellValue('Họ và tên'),
        TextCellValue('Năm học'),
        TextCellValue('Enroll ID'),
        TextCellValue('Chuyên cần'),
        TextCellValue('Bài tập'),
        TextCellValue('Giữa kỳ'),
        TextCellValue('Cuối kỳ'),
        TextCellValue('Tổng điểm'),
        TextCellValue('Điểm chữ'),
        TextCellValue('GPA'),
        TextCellValue('Trạng thái'),
      ]);

      for (var i = 0; i < _students.length; i++) {
        final s = _students[i];
        sheet.appendRow([
          IntCellValue(i + 1),
          IntCellValue(s.studentId),
          TextCellValue(s.studentName),
          IntCellValue(s.yearLevel),
          IntCellValue(s.enrollId),
          DoubleCellValue(s.attendanceScore),
          DoubleCellValue(s.quizScore),
          DoubleCellValue(s.midtermScore),
          DoubleCellValue(s.finalScore),
          DoubleCellValue(s.totalScore),
          TextCellValue(s.hasScore ? s.letterGrade : 'Chưa có điểm'),
          DoubleCellValue(s.gpa),
          TextCellValue(
            !s.hasScore
                ? 'Chưa có bảng điểm'
                : s.isFinalized
                ? 'Đã chốt'
                : 'Bản nháp',
          ),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) {
        _showMessage('Không thể tạo file Excel.');
        return;
      }

      final fileName =
          'BangDiem_${widget.classSession.id}_${DateTime.now().millisecondsSinceEpoch}';

      await FileSaver.instance.saveFile(
        name: fileName,
        bytes: Uint8List.fromList(bytes),
        fileExtension: 'xlsx',
        mimeType: MimeType.microsoftExcel,
      );

      if (!mounted) return;
      _showMessage('Đã xuất bảng điểm Excel.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Xuất Excel thất bại: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  List<StudentScoreViewModel> get _filteredStudents {
    final keyword = _searchText.trim().toLowerCase();
    if (keyword.isEmpty) return _students;

    return _students.where((s) {
      return s.studentName.toLowerCase().contains(keyword) ||
          s.studentId.toString().contains(keyword) ||
          s.enrollId.toString().contains(keyword);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: AppBar(
        title: const Text(
          'Bảng điểm môn học',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Tải lại bảng điểm',
            onPressed: _loadingStudents ? null : _loadStudents,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStudents,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _buildClassInfo(),
            const SizedBox(height: 12),
            _buildActions(),
            const SizedBox(height: 12),
            _buildSearch(),
            const SizedBox(height: 12),
            _buildStudentTable(),
          ],
        ),
      ),
    );
  }

  Widget _buildClassInfo() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F1F1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: Color(0xFF383838),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.classSession.subjectName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lớp: ${widget.classSession.className}  •  '
                    'Mã lớp học phần: $_classSessionId',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _loadingStudents || _calculating
                  ? null
                  : () => _calculateClassScores(),
              icon: _calculating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.calculate_outlined),
              label: Text(
                _calculating ? 'Đang tính điểm...' : 'Tính và chốt điểm lớp',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _loadingStudents || _calculating
                  ? null
                  : () => _calculateClassScores(finalize: false),
              icon: const Icon(Icons.edit_note),
              label: const Text('Tính điểm nháp'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _loadingStudents ? null : _createDraftScore,
                  icon: const Icon(Icons.add),
                  label: const Text('Tạo điểm nháp'),
                ),
                OutlinedButton.icon(
                  onPressed: _showGradeConfiguration,
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Cấu hình điểm'),
                ),
                OutlinedButton.icon(
                  onPressed: _exportExcel,
                  icon: const Icon(Icons.file_download_outlined),
                  label: const Text('Xuất Excel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      decoration: InputDecoration(
        hintText: 'Tìm sinh viên...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchText.isEmpty
            ? null
            : IconButton(
                onPressed: () => setState(() => _searchText = ''),
                icon: const Icon(Icons.close),
              ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.white,
      ),
      onChanged: (value) => setState(() => _searchText = value),
    );
  }

  Widget _buildStudentTable() {
    if (_loadingStudents) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_students.isEmpty) {
      return const Card(
        elevation: 0,
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Center(
            child: Text(
              'Chưa có sinh viên được duyệt trong môn học này.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final students = _filteredStudents;

    if (students.isEmpty) {
      return const Card(
        elevation: 0,
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('Không tìm thấy sinh viên phù hợp.')),
        ),
      );
    }

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE8E8E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // TIÊU ĐỀ BẢNG
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'BẢNG ĐIỂM SINH VIÊN',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F1F1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${students.length} sinh viên',
                    style: const TextStyle(
                      color: Color(0xFF3A3A3A),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // BẢNG ĐIỂM
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: DataTable(
                    headingRowHeight: 54,
                    dataRowMinHeight: 58,
                    dataRowMaxHeight: 68,

                    horizontalMargin: 18,
                    columnSpacing: 22,

                    headingRowColor: WidgetStateProperty.all(
                      const Color(0xFFF1F1F1),
                    ),

                    columns: const [
                      DataColumn(
                        label: Text(
                          'Mã SV',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: SizedBox(
                          width: 160,
                          child: Text(
                            'Họ và tên',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Chuyên cần',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Bài tập',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Giữa kỳ',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Cuối kỳ',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Tổng điểm',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Điểm chữ',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'GPA',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Trạng thái',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Thao tác',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],

                    rows: students.map((student) {
                      return DataRow(
                        cells: [
                          DataCell(Text('${student.studentId}')),

                          DataCell(
                            SizedBox(
                              width: 160,
                              child: Text(
                                student.studentName.isEmpty
                                    ? 'Chưa có tên'
                                    : student.studentName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),

                          DataCell(
                            Text(_scoreText(student, student.attendanceScore)),
                          ),

                          DataCell(
                            Text(_scoreText(student, student.quizScore)),
                          ),

                          DataCell(
                            Text(_scoreText(student, student.midtermScore)),
                          ),

                          DataCell(
                            Text(_scoreText(student, student.finalScore)),
                          ),

                          DataCell(
                            Text(
                              student.hasScore
                                  ? student.totalScore.toStringAsFixed(2)
                                  : '—',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          DataCell(
                            Text(
                              student.hasScore && student.letterGrade.isNotEmpty
                                  ? student.letterGrade
                                  : '—',
                            ),
                          ),

                          DataCell(
                            Text(
                              student.hasScore
                                  ? student.gpa.toStringAsFixed(2)
                                  : '—',
                            ),
                          ),

                          DataCell(_statusChip(student)),

                          DataCell(
                            student.hasScore && !student.isFinalized
                                ? IconButton(
                                    tooltip: 'Chốt điểm',
                                    onPressed: () => _finalizeOneScore(student),
                                    icon: const Icon(
                                      Icons.lock_outline,
                                      color: Colors.orange,
                                    ),
                                  )
                                : student.hasScore && student.isFinalized &&
                                      student.id > 0 && !widget.classSession.isCancelled
                                  ? TextButton(
                                      onPressed: _requestingCorrection || _calculating
                                          ? null
                                          : () => _requestCorrection(student),
                                      child: const Text('Yêu cầu sửa điểm'),
                                    )
                                  : const Text('—'),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  String _scoreText(StudentScoreViewModel student, double value) {
    return student.hasScore ? value.toStringAsFixed(2) : '—';
  }

  Widget _statusChip(StudentScoreViewModel student) {
    if (!student.hasScore) return _chip('Chưa có điểm', Colors.grey);
    if (student.isFinalized) return _chip('Đã chốt', Colors.green);
    return _chip('Bản nháp', Colors.orange);
  }

  Widget _chip(String label, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color.shade800,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ============================================================
// CẤU HÌNH TRỌNG SỐ ĐIỂM
// ============================================================

class _GradeConfigurationDialog extends StatefulWidget {
  final TeacherClassSession classSession;

  const _GradeConfigurationDialog({required this.classSession});

  @override
  State<_GradeConfigurationDialog> createState() =>
      _GradeConfigurationDialogState();
}

class _GradeConfigurationDialogState extends State<_GradeConfigurationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _attendanceController = TextEditingController();
  final _quizController = TextEditingController();
  final _midtermController = TextEditingController();
  final _finalController = TextEditingController();

  GradeConfiguration? _configuration;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadConfiguration();
  }

  @override
  void dispose() {
    _attendanceController.dispose();
    _quizController.dispose();
    _midtermController.dispose();
    _finalController.dispose();
    super.dispose();
  }

  Future<void> _loadConfiguration() async {
    try {
      final result = await SchoolApi.instance.gradeConfiguration(
        widget.classSession.id,
      );

      if (!mounted) return;
      _configuration = result;
      _attendanceController.text = result.attendanceWeight.toString();
      _quizController.text = result.quizWeight.toString();
      _midtermController.text = result.midtermWeight.toString();
      _finalController.text = result.finalWeight.toString();
      setState(() => _loading = false);
    } catch (_) {
      _attendanceController.text = widget.classSession.hasAttendance
          ? '10'
          : '0';
      _quizController.text = '20';
      _midtermController.text = '30';
      _finalController.text = widget.classSession.hasAttendance ? '40' : '50';

      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  double _value(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? -1;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final attendance = _value(_attendanceController);
    final quiz = _value(_quizController);
    final midterm = _value(_midtermController);
    final finalWeight = _value(_finalController);
    final total = attendance + quiz + midterm + finalWeight;

    if ((total - 100).abs() > 0.001) {
      _showMessage('Tổng trọng số phải bằng 100%.');
      return;
    }

    if (!widget.classSession.hasAttendance && attendance != 0) {
      _showMessage(
        'Môn học không có điểm danh nên trọng số chuyên cần phải bằng 0%.',
      );
      return;
    }

    setState(() => _saving = true);

    try {
      if (_configuration == null || _configuration!.id <= 0) {
        await SchoolApi.instance.createGradeConfiguration(
          classSessionId: widget.classSession.id,
          attendanceWeight: attendance,
          quizWeight: quiz,
          midtermWeight: midterm,
          finalWeight: finalWeight,
        );
      } else {
        await SchoolApi.instance.updateGradeConfiguration(
          id: _configuration!.id,
          classSessionId: widget.classSession.id,
          attendanceWeight: attendance,
          quizWeight: quiz,
          midtermWeight: midterm,
          finalWeight: finalWeight,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Không lưu được cấu hình: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _weightField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          suffixText: '%',
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          final number = double.tryParse(value ?? '');
          if (number == null) return 'Vui lòng nhập số hợp lệ.';
          if (number < 0 || number > 100) {
            return 'Giá trị phải từ 0 đến 100.';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cấu hình trọng số điểm'),
      content: SizedBox(
        width: 420,
        child: _loading
            ? const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              )
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.classSession.label,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      _weightField('Điểm chuyên cần', _attendanceController),
                      _weightField('Điểm bài tập / Quiz', _quizController),
                      _weightField('Điểm giữa kỳ', _midtermController),
                      _weightField('Điểm cuối kỳ', _finalController),
                      const Text(
                        'Tổng trọng số phải bằng 100%.',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
        if (!_loading)
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Lưu cấu hình'),
          ),
      ],
    );
  }
}
