import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';
import 'student_select_screen.dart';

/// Only the backend's eligible flag authorizes the approval button.
class GraduationReviewScreen extends StatefulWidget {
  const GraduationReviewScreen({super.key});

  @override
  State<GraduationReviewScreen> createState() => _GraduationReviewScreenState();
}

class _GraduationReviewScreenState extends State<GraduationReviewScreen> {
  StudentRow? _student;
  Map<String, dynamic>? _review;
  bool _busy = false;
  String? _error;

  String get _path => '/api/admin/students/${_student!.id}/graduation-review';

  Future<void> _choose() async {
    final s = await Navigator.push<StudentRow>(
      context, MaterialPageRoute(builder: (_) => const StudentSelectScreen()),
    );
    if (s == null || !mounted) return;
    setState(() { _student = s; _review = null; _error = null; });
  }

  Future<void> _check() async {
    if (_busy || _student == null) return;
    setState(() { _busy = true; _error = null; _review = null; });
    try {
      final result = unwrapData(await ApiClient.instance.get(_path));
      if (result is! Map) throw const FormatException('Phản hồi xét tốt nghiệp không hợp lệ.');
      if (mounted) setState(() => _review = Map<String, dynamic>.from(result));
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve() async {
    if (_busy || _review?['eligible'] != true || _student == null) return;
    final values = await showFormSheet(
      context,
      title: 'Phê duyệt tốt nghiệp',
      note: 'Xác nhận đã rà soát hồ sơ của ${_student!.fullName}. Sinh viên sẽ được chuyển sang trạng thái tốt nghiệp.',
      submitText: 'Phê duyệt',
      fields: const [FieldSpec('reason', 'Lý do / nội dung quyết định', maxLines: 3)],
      validate: (v) => (v['reason'] as String).length > 1000 ? 'Lý do tối đa 1000 ký tự.' : null,
    );
    if (values == null || !mounted) return;
    final path = _path;
    setState(() { _busy = true; _error = null; });
    try {
      await ApiClient.instance.post('$path/approve', body: {'reason': values['reason']});
      if (!mounted) return;
      setState(() => _review = null);
      showSnack(context, 'Đã phê duyệt tốt nghiệp.');
      // Refresh from server: the student is now Graduated, no second approval.
      final result = unwrapData(await ApiClient.instance.get(path));
      if (result is Map && mounted) setState(() => _review = Map<String, dynamic>.from(result));
    } catch (e) {
      if (mounted) {
        setState(() { _error = '$e'; _review = null; });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _condition(String label, bool? passed, [String? detail]) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    leading: Icon(
      passed == true ? Icons.check_circle_outline : passed == false ? Icons.cancel_outlined : Icons.help_outline,
      color: passed == true ? Colors.green.shade700 : passed == false ? Theme.of(context).colorScheme.error : Colors.grey,
    ),
    title: Text(label),
    subtitle: detail == null ? null : Text(detail),
    trailing: Text(passed == true ? 'Đạt' : passed == false ? 'Chưa đạt' : 'Chưa rõ'),
  );

  bool? _flag(Map<String, dynamic> r, String key, {bool negate = false}) {
    final value = r[key];
    return value is bool ? (negate ? !value : value) : null;
  }

  String _gpa(dynamic v) => v is num ? v.toStringAsFixed(2) : '—';

  Widget _result(Map<String, dynamic> r) {
    final eligible = r['eligible'] == true;
    final missing = asList(r['missingRequiredSubjects']);
    final outstanding = r['outstandingFeeCount'];
    final status = r['status'];
    final graduated = status == 5 || status == 'Graduated';
    final studying = status == null ? null : status == 1 || status == 'Studying';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(graduated ? 'Đã tốt nghiệp' : eligible ? 'Đủ điều kiện xét tốt nghiệp' : 'Chưa đủ điều kiện',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Chương trình: ${r['curriculumVersion'] ?? "Chính sách ngành (chưa gán phiên bản)"}'),
          const Divider(),
          Text('Tín chỉ tích lũy: ${r['cumulativePassedCredits'] ?? "—"} / ${r['requiredCredits'] ?? "—"}'),
          Text('Tín chỉ thuộc chương trình: ${r['curriculumPassedCredits'] ?? "—"} / ${r['requiredCredits'] ?? "—"}'),
          Text('GPA tích lũy: ${_gpa(r['cumulativeGpa4'])} / yêu cầu ${_gpa(r['minimumGraduationGpa'])}'),
        ]),
      )),
      Card(child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Điều kiện xét tốt nghiệp', style: Theme.of(context).textTheme.titleLarge),
          if (!graduated) _condition('Sinh viên đang học', studying),
          _condition('Chính sách đã cấu hình', _flag(r, 'policyConfigured')),
          _condition('Phiên bản chương trình hợp lệ', _flag(r, 'validVersion')),
          _condition('Chương trình đủ số tín chỉ yêu cầu', _flag(r, 'curriculumCanMeetRequiredCredits')),
          _condition('Đủ tín chỉ tích lũy', _flag(r, 'hasRequiredCredits')),
          _condition('Đủ tín chỉ thuộc chương trình', _flag(r, 'hasEnoughCurriculumCredits')),
          _condition('Đạt GPA tối thiểu', _flag(r, 'meetsMinimumGpa')),
          _condition('Hoàn thành môn bắt buộc', r['missingRequiredSubjects'] is List ? missing.isEmpty : null),
          _condition('Không còn công nợ học phí', outstanding is num ? outstanding == 0 : null,
            'Khoản phí chưa hoàn tất: ${outstanding ?? "—"}'),
          _condition('Không còn đăng ký đang xử lý', _flag(r, 'hasPendingEnrollments', negate: true)),
          _condition('Đã hoàn thành kết quả học tập', _flag(r, 'hasIncompleteResults', negate: true)),
          _condition('Các học kỳ liên quan đã kết thúc', _flag(r, 'hasOpenSessions', negate: true)),
          if (missing.isNotEmpty) ...[
            const Divider(),
            const Text('Môn bắt buộc chưa đạt', style: TextStyle(fontWeight: FontWeight.bold)),
            for (final m in missing) ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text('${m['name'] ?? "Môn #${m['subjectId']}"}'),
              subtitle: Text('${m['credits'] ?? "—"} tín chỉ'),
            ),
          ],
        ]),
      )),
      if (!graduated) ...[
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('Đây là kết quả rà soát sơ bộ. Admin chịu trách nhiệm kiểm tra và phê duyệt hồ sơ.'),
        ),
        FilledButton.icon(
          onPressed: _busy || !eligible ? null : _approve,
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Phê duyệt tốt nghiệp'),
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Xét tốt nghiệp')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: ListTile(
        leading: const Icon(Icons.person_search_outlined),
        title: Text(_student?.fullName ?? 'Chọn sinh viên'),
        subtitle: _student == null ? null : Text('SV #${_student!.id} • ${_student!.majorName ?? ""}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _busy ? null : _choose,
      )),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: _busy || _student == null ? null : _check,
        icon: const Icon(Icons.fact_check_outlined), label: const Text('Kiểm tra điều kiện')),
      if (_busy) const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
      if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (_review != null) _result(_review!),
    ]),
  );
}
