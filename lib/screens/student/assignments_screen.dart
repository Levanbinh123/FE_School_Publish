import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

// ============================================================
// MÀU SẮC
// ============================================================
const Color _primary = Color(0xFF696969);
const Color _surface = Colors.white;
const Color _background = Color(0xFFFBFBFB);
const Color _success = Color(0xFF91A99A);
const Color _danger = Color(0xFFC49A9A);
const Color _warning = Color(0xFFC3AE8C);
const Color _text = Color(0xFF202020);
const Color _muted = Color(0xFF696969);
const Color _border = Color(0xFFF0F0F0);
// ============================================================
// DANH SÁCH BÀI TẬP
// ============================================================

class AssignmentsScreen extends StatelessWidget {
  final int classSessionId;

  const AssignmentsScreen({super.key, required this.classSessionId});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _background,
      child: AsyncBody<List<AssignmentItem>>(
        load: () async {
          final all = await SchoolApi.instance.myAssignments();

          final assignments = all
              .where((a) => a.classSessionId == classSessionId)
              .toList();

          assignments.sort((a, b) => a.dueDate.compareTo(b.dueDate));

          return assignments;
        },
        builder: (context, items, reload) {
          final total = items.length;
          final submitted = items.where((a) => a.isSubmitted).length;
          final notSubmitted = items.where((a) => !a.isSubmitted).length;
          final overdue = items
              .where((a) => !a.isSubmitted && a.overdue)
              .length;
          final remaining = notSubmitted - overdue;

          return RefreshIndicator(
            onRefresh: reload,
            color: _primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeader(),

                const SizedBox(height: 18),

                _buildOverview(
                  total: total,
                  submitted: submitted,
                  remaining: remaining,
                  overdue: overdue,
                ),

                const SizedBox(height: 24),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Danh sách bài tập',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: _text,
                        ),
                      ),
                    ),
                    Text(
                      '$total bài tập',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (items.isEmpty)
                  const EmptyView(
                    'Môn học này chưa có bài tập.',
                    icon: Icons.assignment_outlined,
                  )
                else
                  ...items.map(
                    (assignment) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _AssignmentCard(
                        assignment: assignment,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AssignmentDetailScreen(id: assignment.id),
                            ),
                          );

                          if (context.mounted) {
                            await reload();
                          }
                        },
                      ),
                    ),
                  ),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bài tập',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: _text,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Theo dõi bài tập, hạn nộp và kết quả của bạn.',
          style: TextStyle(fontSize: 13, color: _muted),
        ),
      ],
    );
  }

  Widget _buildOverview({
    required int total,
    required int submitted,
    required int remaining,
    required int overdue,
  }) {
    final completedPercent = total == 0 ? 0.0 : submitted / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tổng quan tiến độ',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _text,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: _OverviewItem(
                  label: 'Tổng bài',
                  value: total.toString(),
                  color: _primary,
                  icon: Icons.assignment_outlined,
                ),
              ),
              Expanded(
                child: _OverviewItem(
                  label: 'Đã nộp',
                  value: submitted.toString(),
                  color: _success,
                  icon: Icons.check_circle_outline,
                ),
              ),
              Expanded(
                child: _OverviewItem(
                  label: 'Chưa nộp',
                  value: (remaining + overdue).toString(),
                  color: _warning,
                  icon: Icons.pending_actions_outlined,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tiến độ hoàn thành',
                style: TextStyle(fontSize: 12, color: _muted),
              ),
              Text(
                '${(completedPercent * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: completedPercent,
              minHeight: 7,
              backgroundColor: const Color(0xFFF0F0F0),
              color: _success,
            ),
          ),

          if (overdue > 0) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F3),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: _danger,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Bài tập quá hạn chưa nộp',
                      style: TextStyle(fontSize: 12, color: _text),
                    ),
                  ),
                  Text(
                    '$overdue',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// THẺ THỐNG KÊ NHỎ
// ============================================================

class _OverviewItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _OverviewItem({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(height: 7),
        Text(
          value,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 11, color: _muted)),
      ],
    );
  }
}

// ============================================================
// THẺ BÀI TẬP
// ============================================================

class _AssignmentCard extends StatelessWidget {
  final AssignmentItem assignment;
  final VoidCallback onTap;

  const _AssignmentCard({required this.assignment, required this.onTap});

  IconData get _icon {
    switch (assignment.type) {
      case 3:
        return Icons.school_outlined;
      case 2:
        return Icons.quiz_outlined;
      default:
        return Icons.assignment_outlined;
    }
  }

  Color get _typeColor {
    switch (assignment.type) {
      case 3:
        return const Color(0xFF393939);
      case 2:
        return const Color(0xFF414141);
      default:
        return _primary;
    }
  }

  Color get _statusColor {
    if (assignment.isSubmitted) {
      return assignment.score != null ? _primary : _success;
    }
    return assignment.overdue ? _danger : _warning;
  }

  String get _statusText {
    if (assignment.isSubmitted) {
      return assignment.score != null ? 'Đã chấm điểm' : 'Đã nộp';
    }
    return assignment.overdue ? 'Quá hạn' : 'Chưa nộp';
  }

  @override
  Widget build(BuildContext context) {
    final overdue = !assignment.isSubmitted && assignment.overdue;

    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _typeColor.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_icon, color: _typeColor, size: 21),
                  ),

                  const SizedBox(width: 11),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          assignment.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          assignment.typeName,
                          style: const TextStyle(fontSize: 11, color: _muted),
                        ),
                      ],
                    ),
                  ),

                  const Icon(Icons.chevron_right, color: _muted, size: 21),
                ],
              ),

              if (assignment.description.isNotEmpty) ...[
                const SizedBox(height: 11),
                Text(
                  assignment.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: _muted,
                  ),
                ),
              ],

              const SizedBox(height: 13),
              const Divider(height: 1, color: _border),
              const SizedBox(height: 11),

              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 14,
                        color: overdue ? _danger : _muted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        fmtDateTime(assignment.dueDate),
                        style: TextStyle(
                          fontSize: 11,
                          color: overdue ? _danger : _muted,
                          fontWeight: overdue
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  _StatusLabel(text: _statusText, color: _statusColor),
                  if (assignment.attachmentUrl != null &&
                      assignment.attachmentUrl!.isNotEmpty)
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.attach_file, size: 14, color: _muted),
                        SizedBox(width: 3),
                        Text(
                          'Có tài liệu',
                          style: TextStyle(fontSize: 11, color: _muted),
                        ),
                      ],
                    ),
                ],
              ),

              if (assignment.isSubmitted && assignment.submittedAt != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 14,
                      color: _success,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Đã nộp lúc ${fmtDateTime(assignment.submittedAt!)}',
                        style: const TextStyle(fontSize: 11, color: _success),
                      ),
                    ),
                  ],
                ),
              ],

              if (assignment.score != null) ...[
                const SizedBox(height: 9),
                Row(
                  children: [
                    const Icon(Icons.grade_outlined, size: 16, color: _primary),
                    const SizedBox(width: 6),
                    Text(
                      'Điểm: ${assignment.score!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _primary,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// NHÃN TRẠNG THÁI
// ============================================================

class _StatusLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _StatusLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ============================================================
// CHI TIẾT BÀI TẬP
// ============================================================

class AssignmentDetailScreen extends StatefulWidget {
  final int id;

  const AssignmentDetailScreen({super.key, required this.id});

  @override
  State<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<AssignmentDetailScreen> {
  PlatformFile? _file;
  bool _submitting = false;

  // ==========================================================
  // CHỌN FILE
  // ==========================================================

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;

      if (kIsWeb && file.bytes == null) {
        if (!mounted) return;
        showSnack(
          context,
          'Không đọc được dữ liệu file. Vui lòng chọn lại.',
          error: true,
        );
        return;
      }

      if (!kIsWeb &&
          file.bytes == null &&
          (file.path == null || file.path!.isEmpty)) {
        if (!mounted) return;
        showSnack(context, 'Không đọc được dữ liệu file.', error: true);
        return;
      }

      if (!mounted) return;
      setState(() => _file = file);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Không thể chọn file: $e', error: true);
    }
  }

  // ==========================================================
  // NỘP BÀI
  // ==========================================================

  Future<void> _submit(Future<void> Function() reload) async {
    if (_submitting) return;

    final file = _file;

    if (file == null) {
      showSnack(context, 'Vui lòng chọn file bài làm.', error: true);
      return;
    }

    if (kIsWeb && file.bytes == null) {
      showSnack(
        context,
        'Không đọc được dữ liệu file. Vui lòng chọn lại.',
        error: true,
      );
      return;
    }

    if (!kIsWeb &&
        file.bytes == null &&
        (file.path == null || file.path!.isEmpty)) {
      showSnack(context, 'Không tìm thấy dữ liệu file.', error: true);
      return;
    }

    setState(() => _submitting = true);

    try {
      if (file.bytes != null) {
        await SchoolApi.instance.submitAssignmentBytes(
          widget.id,
          fileBytes: file.bytes!,
          fileName: file.name,
        );
      } else {
        await SchoolApi.instance.submitAssignment(widget.id, file.path!);
      }

      if (!mounted) return;

      setState(() => _file = null);
      showSnack(context, 'Nộp bài thành công!');

      await reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Không thể nộp bài: $e', error: true);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  // ==========================================================
  // MỞ FILE
  // ==========================================================

  Future<void> _openAttachment(String fileUrl) async {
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
      if (!mounted) return;
      showSnack(context, 'Lỗi mở tệp: $e', error: true);
    }
  }

  // ==========================================================
  // DUNG LƯỢNG FILE
  // ==========================================================

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  // ==========================================================
  // GIAO DIỆN CHÍNH
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Chi tiết bài tập',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _text,
          ),
        ),
      ),
      body: AsyncBody<AssignmentItem>(
        load: () => SchoolApi.instance.myAssignment(widget.id),
        builder: (context, assignment, reload) {
          return RefreshIndicator(
            onRefresh: reload,
            color: _primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _buildTitle(assignment),
                const SizedBox(height: 12),

                _buildDeadline(assignment),
                const SizedBox(height: 12),

                if (assignment.isSubmitted) ...[
                  _buildSubmissionInfo(assignment),
                  const SizedBox(height: 12),
                ],

                _buildDescription(assignment),
                const SizedBox(height: 12),

                if (assignment.attachmentUrl != null &&
                    assignment.attachmentUrl!.isNotEmpty) ...[
                  _buildAttachment(assignment),
                  const SizedBox(height: 12),
                ],

                if (assignment.isSubmitted)
                  _buildAlreadySubmitted()
                else if (assignment.overdue)
                  _buildOverdueNotice()
                else
                  _buildSubmitSection(reload),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==========================================================
  // TIÊU ĐỀ
  // ==========================================================

  Widget _buildTitle(AssignmentItem assignment) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0F0),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: _primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  assignment.title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: _text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          _StatusLabel(text: assignment.typeName, color: _primary),
        ],
      ),
    );
  }

  // ==========================================================
  // HẠN NỘP
  // ==========================================================

  Widget _buildDeadline(AssignmentItem assignment) {
    final overdue = !assignment.isSubmitted && assignment.overdue;
    final color = overdue ? _danger : _success;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_month_outlined, color: color, size: 22),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hạn nộp bài',
                  style: TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 4),
                Text(
                  fmtDateTime(assignment.dueDate),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _text,
                  ),
                ),
              ],
            ),
          ),
          _StatusLabel(
            text: assignment.isSubmitted
                ? 'Đã nộp'
                : overdue
                ? 'Quá hạn'
                : 'Còn hạn',
            color: assignment.isSubmitted
                ? _success
                : overdue
                ? _danger
                : _success,
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // THÔNG TIN BÀI ĐÃ NỘP
  // ==========================================================

  Widget _buildSubmissionInfo(AssignmentItem assignment) {
    return _SectionCard(
      title: 'Thông tin bài đã nộp',
      icon: Icons.check_circle_outline,
      child: Column(
        children: [
          _InfoRow(
            label: 'Trạng thái',
            value: assignment.score != null
                ? 'Đã chấm điểm'
                : 'Đã nộp thành công',
            valueColor: _success,
          ),

          if (assignment.submittedAt != null) ...[
            const SizedBox(height: 12),
            _InfoRow(
              label: 'Thời gian nộp',
              value: fmtDateTime(assignment.submittedAt!),
            ),
          ],

          if (assignment.score != null) ...[
            const SizedBox(height: 12),
            _InfoRow(
              label: 'Điểm số',
              value: assignment.score!.toStringAsFixed(2),
              valueColor: _primary,
            ),
          ],

          if (assignment.submissionFileUrl != null &&
              assignment.submissionFileUrl!.isNotEmpty) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _openAttachment(assignment.submissionFileUrl!);
                },
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Xem file bài đã nộp'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primary,
                  side: const BorderSide(color: _border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // ĐÃ NỘP
  // ==========================================================

  Widget _buildAlreadySubmitted() {
    return _NoticeCard(
      icon: Icons.check_circle_outline,
      color: _success,
      background: const Color(0xFFF0F8F3),
      title: 'Bạn đã nộp bài tập này',
      message: 'Bài làm đã được gửi đến giáo viên. Bạn không cần nộp lại.',
    );
  }

  // ==========================================================
  // QUÁ HẠN
  // ==========================================================

  Widget _buildOverdueNotice() {
    return _NoticeCard(
      icon: Icons.warning_amber_rounded,
      color: _danger,
      background: const Color(0xFFFFF5F3),
      title: 'Đã quá hạn nộp bài',
      message:
          'Thời hạn nộp bài đã kết thúc. Vui lòng liên hệ giáo viên nếu cần hỗ trợ.',
    );
  }

  // ==========================================================
  // MÔ TẢ
  // ==========================================================

  Widget _buildDescription(AssignmentItem assignment) {
    return _SectionCard(
      title: 'Nội dung bài tập',
      icon: Icons.description_outlined,
      child: Text(
        assignment.description.isEmpty
            ? 'Giáo viên chưa cung cấp mô tả.'
            : assignment.description,
        style: const TextStyle(fontSize: 13, height: 1.7, color: _text),
      ),
    );
  }

  // ==========================================================
  // FILE GIÁO VIÊN
  // ==========================================================

  Widget _buildAttachment(AssignmentItem assignment) {
    return _SectionCard(
      title: 'Tài liệu đính kèm',
      icon: Icons.attach_file,
      child: InkWell(
        onTap: () {
          _openAttachment(assignment.attachmentUrl!);
        },
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.insert_drive_file_outlined,
                color: _primary,
                size: 25,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tệp của giáo viên',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _text,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Nhấn để xem hoặc tải tài liệu',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.open_in_new, size: 18, color: _primary),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // KHU VỰC NỘP BÀI
  // ==========================================================

  Widget _buildSubmitSection(Future<void> Function() reload) {
    return _SectionCard(
      title: 'Nộp bài làm',
      icon: Icons.cloud_upload_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chọn file bài làm từ thiết bị để gửi cho giáo viên.',
            style: TextStyle(fontSize: 12, color: _muted, height: 1.5),
          ),

          const SizedBox(height: 14),

          InkWell(
            onTap: _submitting ? null : _pickFile,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _file == null ? _border : _primary,
                  width: 1.2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _file == null
                        ? Icons.cloud_upload_outlined
                        : Icons.check_circle_outline,
                    size: 32,
                    color: _file == null ? _primary : _success,
                  ),
                  const SizedBox(height: 9),
                  Text(
                    _file == null ? 'Chọn file bài làm' : 'Đã chọn file',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _file == null
                        ? 'Nhấn để chọn tệp từ thiết bị'
                        : 'Nhấn để thay đổi file',
                    style: const TextStyle(fontSize: 11, color: _muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          if (_file != null) ...[
            const SizedBox(height: 11),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F4F4),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.insert_drive_file_outlined,
                    color: _primary,
                    size: 23,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _file!.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _text,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _formatFileSize(_file!.size),
                          style: const TextStyle(fontSize: 11, color: _muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bỏ file',
                    onPressed: _submitting
                        ? null
                        : () => setState(() => _file = null),
                    icon: const Icon(Icons.close, color: _danger, size: 20),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              onPressed: _file == null || _submitting
                  ? null
                  : () => _submit(reload),
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                disabledBackgroundColor: const Color(0xFFC3C3C3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              icon: _submitting
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                _submitting ? 'Đang nộp bài...' : 'Nộp bài',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// THẺ THÔNG BÁO
// ============================================================

class _NoticeCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String message;

  const _NoticeCard({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  message,
                  style: TextStyle(fontSize: 12, height: 1.5, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DÒNG THÔNG TIN
// ============================================================

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: _muted),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: valueColor ?? _text,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// CARD DÙNG CHUNG
// ============================================================

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _primary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
