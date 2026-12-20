import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

// ============================================================
// DANH SÁCH BÀI TẬP CỦA LỚP HỌC PHẦN
// ============================================================

class TeacherAssignmentsScreen extends StatefulWidget {
  final int classSessionId;

  const TeacherAssignmentsScreen({super.key, required this.classSessionId});

  @override
  State<TeacherAssignmentsScreen> createState() =>
      _TeacherAssignmentsScreenState();
}

class _TeacherAssignmentsScreenState extends State<TeacherAssignmentsScreen> {
  bool _loading = true;
  String? _error;

  List<AssignmentItem> _assignments = [];

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final all = await SchoolApi.instance.teacherAssignments();

      final filtered =
          all.where((a) => a.classSessionId == widget.classSessionId).toList()
            ..sort((a, b) => b.dueDate.compareTo(a.dueDate));

      if (!mounted) return;

      setState(() {
        _assignments = filtered;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Không thể tải danh sách bài tập: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openCreate() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateAssignmentScreen(
          initialClassSessionId: widget.classSessionId,
        ),
      ),
    );

    if (result == true && mounted) {
      await _loadAssignments();
    }
  }

  Future<void> _openDetail(AssignmentItem assignment) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherAssignmentDetail(assignment: assignment),
      ),
    );

    if (mounted) {
      await _loadAssignments();
    }
  }

  String _typeName(int type) {
    switch (type) {
      case 2:
        return 'Thi giữa kỳ';
      case 3:
        return 'Thi cuối kỳ';
      default:
        return 'Bài tập thường xuyên';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ErrorView(message: _error!, onRetry: _loadAssignments)
          : RefreshIndicator(
              onRefresh: _loadAssignments,
              child: _assignments.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: const [
                        SizedBox(height: 100),
                        Icon(
                          Icons.assignment_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Center(
                          child: Text(
                            'Chưa có bài tập nào trong lớp học phần này.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount: _assignments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final assignment = _assignments[index];

                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              child: Icon(
                                assignment.type == 3
                                    ? Icons.school_outlined
                                    : assignment.type == 2
                                    ? Icons.quiz_outlined
                                    : Icons.assignment_outlined,
                              ),
                            ),
                            title: Text(
                              assignment.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_typeName(assignment.type)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Hạn nộp: ${fmtDateTime(assignment.dueDate)}',
                                  ),
                                  if (assignment.description.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      assignment.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  if (assignment.attachmentUrl != null &&
                                      assignment.attachmentUrl!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    const Row(
                                      children: [
                                        Icon(Icons.attach_file, size: 16),
                                        SizedBox(width: 4),
                                        Text('Có tệp đính kèm'),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _openDetail(assignment),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('Tạo bài tập'),
      ),
    );
  }
}

// ============================================================
// TẠO BÀI TẬP
// ============================================================

class CreateAssignmentScreen extends StatefulWidget {
  final int initialClassSessionId;

  const CreateAssignmentScreen({
    super.key,
    required this.initialClassSessionId,
  });

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen> {
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _desc = TextEditingController();

  TeacherClassSession? _selected;

  int _type = 1;

  DateTime _due = DateTime.now().add(const Duration(days: 7));

  PlatformFile? _file;

  bool _loading = true;
  bool _saving = false;

  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadClassSession();
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _loadClassSession() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final sessions = await SchoolApi.instance.teacherClassSessions();

      if (!mounted) return;

      TeacherClassSession? selected;

      for (final s in sessions) {
        if (s.id == widget.initialClassSessionId) {
          selected = s;
          break;
        }
      }

      if (selected == null) {
        setState(() {
          _loadError =
              'Không tìm thấy lớp học phần '
              '#${widget.initialClassSessionId}. '
              'Vui lòng quay lại lịch dạy và thử lại.';
        });
        return;
      }

      setState(() {
        _selected = selected;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadError = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Không thể tải thông tin lớp học phần: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _pickDue() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );

    if (d == null || !mounted) return;

    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due),
    );

    if (!mounted) return;

    setState(() {
      _due = DateTime(d.year, d.month, d.day, t?.hour ?? 23, t?.minute ?? 59);
    });
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final selectedFile = result.files.single;

      if (kIsWeb) {
        if (selectedFile.bytes == null) {
          if (!mounted) return;
          showSnack(
            context,
            'Không đọc được dữ liệu file trên trình duyệt. '
            'Vui lòng chọn lại file.',
            error: true,
          );
          return;
        }
      } else {
        if (selectedFile.bytes == null &&
            (selectedFile.path == null || selectedFile.path!.isEmpty)) {
          if (!mounted) return;
          showSnack(
            context,
            'Không đọc được dữ liệu tệp đã chọn.',
            error: true,
          );
          return;
        }
      }

      if (!mounted) return;

      setState(() {
        _file = selectedFile;
      });
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Không thể chọn tệp: $e', error: true);
    }
  }

  void _removeFile() {
    setState(() {
      _file = null;
    });
  }

  String _fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _save() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) return;

    if (_selected == null) {
      showSnack(context, 'Không tìm thấy lớp học phần.', error: true);
      return;
    }

    if (_selected!.id != widget.initialClassSessionId) {
      showSnack(
        context,
        'Lớp học phần không hợp lệ. Vui lòng thử lại.',
        error: true,
      );
      return;
    }

    if (kIsWeb && _file != null && _file!.bytes == null) {
      showSnack(
        context,
        'Không đọc được nội dung file. Vui lòng chọn lại.',
        error: true,
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await SchoolApi.instance.createAssignment(
        title: _title.text.trim(),
        description: _desc.text.trim(),
        dueDate: _due,
        classSessionId: widget.initialClassSessionId,
        type: _type,
        fileBytes: _file?.bytes,
        fileName: _file?.name,
        filePath: kIsWeb ? null : _file?.path,
      );

      if (!mounted) return;

      showSnack(context, 'Đã tạo bài tập');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Không thể tạo bài tập: $e', error: true);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tạo bài tập')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? ErrorView(message: _loadError!, onRetry: _loadClassSession)
          : _selected == null
          ? const Center(child: Text('Không tìm thấy lớp học phần.'))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.class_outlined),
                      title: const Text(
                        'Lớp học phần',
                        style: TextStyle(fontSize: 12),
                      ),
                      subtitle: Text(
                        _selected!.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      trailing: const Icon(Icons.lock_outline, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(
                      labelText: 'Tiêu đề',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Nhập tiêu đề';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _desc,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Mô tả',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: _type,
                    decoration: const InputDecoration(
                      labelText: 'Loại bài tập',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 1,
                        child: Text('Bài tập thường xuyên'),
                      ),
                      DropdownMenuItem(value: 2, child: Text('Thi giữa kỳ')),
                      DropdownMenuItem(value: 3, child: Text('Thi cuối kỳ')),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _type = v ?? 1;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text('Hạn nộp: ${fmtDateTime(_due)}'),
                    onPressed: _pickDue,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.attach_file),
                    label: Text(
                      _file == null
                          ? 'Đính kèm tệp (tuỳ chọn)'
                          : 'Thay đổi tệp đính kèm',
                    ),
                    onPressed: _saving ? null : _pickFile,
                  ),
                  if (_file != null) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.insert_drive_file),
                        title: Text(
                          _file!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          _file!.size > 0
                              ? _fileSize(_file!.size)
                              : 'Tệp đã chọn',
                        ),
                        trailing: IconButton(
                          tooltip: 'Bỏ tệp',
                          icon: const Icon(Icons.close),
                          onPressed: _saving ? null : _removeFile,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Tạo bài tập'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ============================================================
// CHI TIẾT BÀI TẬP - TOÀN BỘ HỌC SINH - CHẤM ĐIỂM
// ============================================================

class TeacherAssignmentDetail extends StatefulWidget {
  final AssignmentItem assignment;

  const TeacherAssignmentDetail({super.key, required this.assignment});

  @override
  State<TeacherAssignmentDetail> createState() =>
      _TeacherAssignmentDetailState();
}

class _TeacherAssignmentDetailState extends State<TeacherAssignmentDetail> {
  bool _loading = true;
  String? _error;

  AssignmentSummary? _summary;
  List<SubmissionItem> _submissions = [];
  List<TeacherStudent> _students = [];

  String _search = '';
  String _filter = 'all';

  AssignmentItem get assignment => widget.assignment;

  bool get _isOverdue => assignment.dueDate.isBefore(DateTime.now());

  // Ghép mỗi học sinh với bài nộp tương ứng.
  Map<int, SubmissionItem> get _submissionByStudentId {
    final result = <int, SubmissionItem>{};

    for (final submission in _submissions) {
      result[submission.studentId] = submission;
    }

    return result;
  }

  int get _totalStudents => _students.length;

  int get _submittedCount => _submissionByStudentId.length;

  int get _notSubmittedCount =>
      (_totalStudents - _submittedCount).clamp(0, _totalStudents);

  int get _gradedCount => _submissionByStudentId.values
      .where((submission) => submission.score != null)
      .length;

  int get _notGradedCount => _submittedCount - _gradedCount;

  List<TeacherStudent> get _filteredStudents {
    final keyword = _search.trim().toLowerCase();
    final submissionMap = _submissionByStudentId;

    final result = _students.where((student) {
      final submission = submissionMap[student.id];

      final matchesSearch =
          keyword.isEmpty ||
          student.fullName.toLowerCase().contains(keyword) ||
          student.id.toString().contains(keyword);

      final matchesFilter = switch (_filter) {
        'submitted' => submission != null,
        'notSubmitted' => submission == null,
        'graded' => submission != null && submission.score != null,
        'notGraded' => submission != null && submission.score == null,
        _ => true,
      };

      return matchesSearch && matchesFilter;
    }).toList();

    result.sort(
      (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
    );

    return result;
  }

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        SchoolApi.instance.assignmentSummary(assignment.id),
        SchoolApi.instance.submissions(assignment.id),
        SchoolApi.instance.classSessionStudents(assignment.classSessionId),
      ]);

      if (!mounted) return;

      setState(() {
        _summary = results[0] as AssignmentSummary;
        _submissions = results[1] as List<SubmissionItem>;
        _students = results[2] as List<TeacherStudent>;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Không thể tải chi tiết bài tập: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _studentName(int studentId) {
    for (final student in _students) {
      if (student.id == studentId) {
        return student.fullName;
      }
    }
    return 'Sinh viên #$studentId';
  }

  String _typeName(int type) {
    switch (type) {
      case 2:
        return 'Thi giữa kỳ';
      case 3:
        return 'Thi cuối kỳ';
      default:
        return 'Bài tập thường xuyên';
    }
  }

  Future<void> _openFile(String fileUrl) async {
    if (fileUrl.trim().isEmpty) {
      showSnack(context, 'Không có đường dẫn tệp.', error: true);
      return;
    }

    Uri? uri = Uri.tryParse(fileUrl.trim());

    if (uri == null) {
      showSnack(context, 'Đường dẫn tệp không hợp lệ.', error: true);
      return;
    }

    if (!uri.hasScheme) {
      final base = ApiClient.instance.baseUrl.trim().replaceFirst(
        RegExp(r'/+$'),
        '',
      );

      final path = fileUrl.startsWith('/') ? fileUrl : '/$fileUrl';
      uri = Uri.tryParse('$base$path');
    }

    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      showSnack(context, 'URL tệp không hợp lệ.', error: true);
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened && mounted) {
        showSnack(context, 'Không thể mở tệp.', error: true);
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Lỗi mở tệp: $e', error: true);
      }
    }
  }

  Future<void> _grade(SubmissionItem submission) async {
    final controller = TextEditingController(
      text: submission.score?.toString() ?? '',
    );

    final score = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Chấm điểm bài nộp'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _studentName(submission.studentId),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Điểm số',
                hintText: '0 - 10',
                suffixText: '/ 10',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Nhập điểm trong khoảng từ 0 đến 10.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(
                controller.text.trim().replaceAll(',', '.'),
              );

              if (value == null || value < 0 || value > 10) {
                showSnack(
                  dialogContext,
                  'Điểm phải nằm trong khoảng 0 đến 10.',
                  error: true,
                );
                return;
              }

              Navigator.pop(dialogContext, value);
            },
            child: const Text('Lưu điểm'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (score == null || !mounted) return;

    try {
      await SchoolApi.instance.gradeSubmission(submission.id, score);

      if (!mounted) return;

      showSnack(context, 'Đã lưu điểm');
      await _loadDetail();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Không thể lưu điểm: $e', error: true);
      }
    }
  }

  Future<void> _deleteAssignment() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 36),
        title: const Text('Xóa bài tập?'),
        content: const Text('Bạn có chắc chắn muốn xóa bài tập này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa bài tập'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await SchoolApi.instance.deleteAssignment(assignment.id);

      if (!mounted) return;

      showSnack(context, 'Đã xóa bài tập');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Không thể xóa bài tập: $e', error: true);
      }
    }
  }

  Widget _sectionTitle(String title, {String? subtitle, Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value, {Color? color}) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: (color ?? colors.primary).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color ?? colors.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
    required String description,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildOverview() {
    final colors = Theme.of(context).colorScheme;
    final attachment = assignment.attachmentUrl;

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _statusChip(
                  _typeName(assignment.type),
                  colors.primaryContainer,
                  colors.onPrimaryContainer,
                ),
                _statusChip(
                  _isOverdue ? 'Đã hết hạn' : 'Đang nhận bài',
                  _isOverdue
                      ? colors.errorContainer
                      : Colors.green.withValues(alpha: 0.12),
                  _isOverdue ? colors.error : Colors.green.shade800,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              assignment.title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              assignment.description.trim().isEmpty
                  ? 'Bài tập này chưa có mô tả.'
                  : assignment.description,
              style: TextStyle(height: 1.6, color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 22),
            const Divider(),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 520;

                final items = [
                  _infoTile(
                    Icons.class_outlined,
                    'Lớp học phần',
                    '#${assignment.classSessionId}',
                  ),
                  _infoTile(
                    Icons.event_outlined,
                    'Hạn nộp',
                    fmtDateTime(assignment.dueDate),
                    color: _isOverdue ? colors.error : Colors.orange,
                  ),
                ];

                return wide
                    ? Row(
                        children: [
                          Expanded(child: items[0]),
                          const SizedBox(width: 20),
                          Expanded(child: items[1]),
                        ],
                      )
                    : Column(
                        children: [
                          items[0],
                          const SizedBox(height: 18),
                          items[1],
                        ],
                      );
              },
            ),
            if (attachment != null && attachment.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.insert_drive_file_outlined,
                      color: colors.primary,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tài liệu đính kèm',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Mở tài liệu hướng dẫn bài tập',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Mở tệp',
                      onPressed: () => _openFile(attachment),
                      icon: const Icon(Icons.open_in_new),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // THỐNG KÊ
  // ============================================================

  Widget _buildStatistics() {
    final total = _totalStudents;
    final submitted = _submittedCount;
    final notSubmitted = _notSubmittedCount;
    final graded = _gradedCount;
    final notGraded = _notGradedCount;

    final percent = total == 0 ? 0.0 : (submitted / total).clamp(0.0, 1.0);

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 650 ? 4 : 2;
            const spacing = 12.0;

            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;

            final cards = [
              _statCard(
                title: 'Tổng sinh viên',
                value: total,
                icon: Icons.people_alt_outlined,
                color: Colors.black87,
                description: 'Sĩ số lớp học phần',
              ),
              _statCard(
                title: 'Đã nộp bài',
                value: submitted,
                icon: Icons.upload_file_outlined,
                color: Colors.green,
                description: 'Sinh viên đã gửi bài',
              ),
              _statCard(
                title: 'Chưa nộp',
                value: notSubmitted,
                icon: Icons.pending_actions_outlined,
                color: Colors.orange,
                description: 'Sinh viên chưa gửi bài',
              ),
              _statCard(
                title: 'Đã chấm điểm',
                value: graded,
                icon: Icons.task_alt_outlined,
                color: Colors.black54,
                description: '$notGraded bài đang chờ chấm',
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: cards.map((card) {
                return SizedBox(width: width, child: card);
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tiến độ nộp bài',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${(percent * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LinearProgressIndicator(value: percent, minHeight: 9),
                ),
                const SizedBox(height: 8),
                Text(
                  '$submitted / $total sinh viên đã nộp bài',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // THẺ HỌC SINH VÀ TRẠNG THÁI BÀI TẬP
  // ============================================================

  Widget _buildSubmissionCard(
    TeacherStudent student,
    SubmissionItem? submission,
  ) {
    final colors = Theme.of(context).colorScheme;

    final submitted = submission != null;
    final graded = submission?.score != null;

    final statusText = submitted ? 'Đã nộp' : 'Chưa nộp';

    final statusBackground = submitted
        ? Colors.green.withValues(alpha: 0.12)
        : Colors.orange.withValues(alpha: 0.12);

    final statusForeground = submitted
        ? Colors.green.shade800
        : Colors.orange.shade900;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.primary,
                  child: const Icon(Icons.person_outline),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Mã sinh viên: ${student.id}',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusChip(statusText, statusBackground, statusForeground),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),

            if (!submitted) ...[
              Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isOverdue
                          ? 'Chưa nộp bài - Đã quá hạn'
                          : 'Sinh viên chưa gửi bài tập.',
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Wrap(
                spacing: 20,
                runSpacing: 12,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 17,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Nộp: ${fmtDateTime(submission.submittedAt)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.grade_outlined,
                        size: 17,
                        color: graded ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        graded
                            ? 'Điểm: ${submission.score}/10'
                            : 'Chưa có điểm',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: graded ? Colors.green : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    graded ? Icons.task_alt : Icons.hourglass_empty,
                    size: 17,
                    color: graded ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    graded ? 'Đã chấm điểm' : 'Đang chờ chấm điểm',
                    style: TextStyle(
                      color: graded ? Colors.green : Colors.orange,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fullWidth = constraints.maxWidth < 380;

                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: fullWidth ? double.infinity : null,
                        child: OutlinedButton.icon(
                          onPressed: () => _openFile(submission.fileUrl),
                          icon: const Icon(
                            Icons.description_outlined,
                            size: 18,
                          ),
                          label: const Text('Mở bài nộp'),
                        ),
                      ),
                      SizedBox(
                        width: fullWidth ? double.infinity : null,
                        child: FilledButton.icon(
                          onPressed: () => _grade(submission),
                          icon: const Icon(Icons.edit_note, size: 18),
                          label: Text(graded ? 'Sửa điểm' : 'Chấm điểm'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DANH SÁCH TOÀN BỘ HỌC SINH
  // ============================================================

  Widget _buildSubmissionList() {
    final filtered = _filteredStudents;
    final submissionMap = _submissionByStudentId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          onChanged: (value) {
            setState(() => _search = value);
          },
          decoration: InputDecoration(
            hintText: 'Tìm theo tên hoặc mã sinh viên...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip('all', 'Tất cả', _totalStudents),
              const SizedBox(width: 8),
              _filterChip('submitted', 'Đã nộp', _submittedCount),
              const SizedBox(width: 8),
              _filterChip('notSubmitted', 'Chưa nộp', _notSubmittedCount),
              const SizedBox(width: 8),
              _filterChip('notGraded', 'Chờ chấm', _notGradedCount),
              const SizedBox(width: 8),
              _filterChip('graded', 'Đã chấm', _gradedCount),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 44,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _students.isEmpty
                          ? 'Lớp học phần chưa có danh sách sinh viên.'
                          : 'Không tìm thấy sinh viên phù hợp.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...filtered.map((student) {
            final submission = submissionMap[student.id];

            return _buildSubmissionCard(student, submission);
          }),
      ],
    );
  }

  Widget _filterChip(String value, String label, int count) {
    final selected = _filter == value;

    return ChoiceChip(
      selected: selected,
      label: Text('$label ($count)'),
      onSelected: (_) {
        setState(() => _filter = value);
      },
    );
  }

  // ============================================================
  // GIAO DIỆN CHI TIẾT
  // ============================================================

  Widget _buildContent() {
    final colors = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: _loadDetail,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1000;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(wide ? 28 : 16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QUẢN LÝ BÀI TẬP',
                          style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Tổng quan và kết quả nộp bài',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tải lại dữ liệu',
                    onPressed: _loadDetail,
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton(
                    tooltip: 'Xóa bài tập',
                    onPressed: _deleteAssignment,
                    icon: const Icon(Icons.delete_outline),
                    color: colors.error,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _buildOverview(),
              const SizedBox(height: 26),
              _sectionTitle(
                'Thống kê bài tập',
                subtitle: 'Theo dõi tình hình nộp và chấm bài',
              ),
              _buildStatistics(),
              const SizedBox(height: 28),
              _sectionTitle(
                'Danh sách học sinh',
                subtitle:
                    'Theo dõi trạng thái nộp bài của toàn bộ lớp học phần',
                trailing: Text(
                  '$_submittedCount/$_totalStudents đã nộp',
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _buildSubmissionList(),
              const SizedBox(height: 30),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết bài tập')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ErrorView(message: _error!, onRetry: _loadDetail)
          : _buildContent(),
    );
  }
}
