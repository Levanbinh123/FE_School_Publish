import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

enum _FeeFilter { all, unpaid, paid, overdue, other }

class AdminFeesScreen extends StatefulWidget {
  const AdminFeesScreen({super.key});

  @override
  State<AdminFeesScreen> createState() => _AdminFeesScreenState();
}

class _AdminFeesScreenState extends State<AdminFeesScreen> {
  int _tick = 0;
  String _query = '';
  _FeeFilter _filter = _FeeFilter.all;

  bool _match(FeeItem f) {
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty &&
        !(f.studentName ?? '').toLowerCase().contains(q) &&
        !f.subjectName.toLowerCase().contains(q) &&
        !f.id.toString().contains(q)) {
      return false;
    }
    switch (_filter) {
      case _FeeFilter.all:
        return true;
      case _FeeFilter.paid:
        return f.isPaid;
      case _FeeFilter.unpaid:
        return f.status.toLowerCase() == 'unpaid';
      case _FeeFilter.overdue:
        return f.overdue;
      case _FeeFilter.other:
        final s = f.status.toLowerCase();
        return s != 'paid' && s != 'unpaid';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Tìm theo sinh viên, môn học hoặc mã...',
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              for (final e in const {
                _FeeFilter.all: 'Tất cả',
                _FeeFilter.unpaid: 'Chưa thanh toán',
                _FeeFilter.paid: 'Đã thanh toán',
                _FeeFilter.overdue: 'Quá hạn',
                _FeeFilter.other: 'Khác',
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: _filter == e.key,
                    onSelected: (_) => setState(() => _filter = e.key),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: AsyncBody<List<FeeItem>>(
              key: ValueKey(_tick),
              load: () async {
                final l = await SchoolApi.instance.allFees();
                l.sort((a, b) => b.dueDate.compareTo(a.dueDate));
                return l;
              },
              builder: (context, all, reload) {
                final items = all.where(_match).toList();
                final total = items.fold<double>(0, (s, f) => s + f.amount);
                if (items.isEmpty) {
                  return const EmptyView('Không có khoản học phí phù hợp',
                      icon: Icons.receipt_long);
                }
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                  itemCount: items.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                            '${items.length} khoản • Tổng ${fmtMoney(total)}',
                            style: TextStyle(color: Theme.of(context).hintColor)),
                      );
                    }
                    final f = items[i - 1];
                    return Card(
                      child: ListTile(
                        title: Text(f.studentName ?? 'Sinh viên #${f.studentId}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${f.subjectName}\nHạn ${fmtDate(f.dueDate)} • ${fmtMoney(f.amount)}'),
                        isThreeLine: true,
                        trailing: _statusChip(context, f),
                        onTap: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => FeeDetailScreen(fee: f)));
                          setState(() => _tick++);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Thêm khoản phí'),
        onPressed: () async {
          final ok = await Navigator.push<bool>(
              context, MaterialPageRoute(builder: (_) => const CreateFeeScreen()));
          if (ok == true) setState(() => _tick++);
        },
      ),
    );
  }

  Widget _statusChip(BuildContext context, FeeItem f) {
    if (f.isPaid) return StatusChip(f.statusLabel, Colors.green.shade700);
    if (f.overdue) return StatusChip('Quá hạn', Theme.of(context).colorScheme.error);
    return StatusChip(f.statusLabel, Colors.orange.shade800);
  }
}

// ======================= CHI TIẾT / SỬA / XOÁ =======================
class FeeDetailScreen extends StatefulWidget {
  final FeeItem fee;
  const FeeDetailScreen({super.key, required this.fee});

  @override
  State<FeeDetailScreen> createState() => _FeeDetailScreenState();
}

class _FeeDetailScreenState extends State<FeeDetailScreen> {
  late FeeItem _fee = widget.fee;

  Future<void> _edit() async {
    var status = ['Unpaid', 'Paid', 'Pending'].contains(_fee.status)
        ? _fee.status
        : 'Unpaid';
    var due = _fee.dueDate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Cập nhật khoản phí'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: status,
              decoration: const InputDecoration(labelText: 'Trạng thái'),
              items: const [
                DropdownMenuItem(value: 'Unpaid', child: Text('Chưa thanh toán')),
                DropdownMenuItem(value: 'Paid', child: Text('Đã thanh toán')),
                DropdownMenuItem(value: 'Pending', child: Text('Đang xử lý')),
              ],
              onChanged: (v) => setLocal(() => status = v ?? status),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text('Hạn: ${fmtDate(due)}'),
              onPressed: () async {
                final d = await showDatePicker(
                  context: ctx,
                  initialDate: due,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (d != null) setLocal(() => due = d);
              },
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Huỷ')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Lưu')),
          ],
        ),
      ),
    );
    if (saved != true) return;

    if (status == 'Paid' && !_fee.isPaid) {
      final ok = await confirmDialog(
        context,
        'Đánh dấu đã thanh toán?',
        'Thao tác này ghi nhận khoản phí là ĐÃ THANH TOÁN mà không qua cổng thanh toán. Chỉ dùng khi đã thu tiền thực tế.',
      );
      if (!ok) return;
    }
    try {
      await SchoolApi.instance.updateFee(_fee, status: status, dueDate: due);
      final fresh = await SchoolApi.instance.feeById(_fee.id);
      if (!mounted) return;
      setState(() => _fee = fresh);
      showSnack(context, 'Đã cập nhật khoản phí');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context, 'Xoá khoản phí',
        'Xoá khoản phí #${_fee.id} của ${_fee.studentName ?? 'sinh viên'}? Không thể hoàn tác.',
        okText: 'Xoá');
    if (!ok) return;
    try {
      await SchoolApi.instance.deleteFee(_fee.id);
      if (!mounted) return;
      showSnack(context, 'Đã xoá khoản phí');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  Widget _row(String k, String v) => ListTile(
        dense: true,
        title: Text(k, style: TextStyle(color: Theme.of(context).hintColor)),
        trailing: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final f = _fee;
    return Scaffold(
      appBar: AppBar(
        title: Text('Khoản phí #${f.id}'),
        actions: [
          IconButton(icon: const Icon(Icons.edit), tooltip: 'Sửa', onPressed: _edit),
          IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Xoá',
              onPressed: _delete),
        ],
      ),
      body: ListView(children: [
        _row('Sinh viên', f.studentName ?? '#${f.studentId}'),
        _row('Môn học', f.subjectName),
        _row('Học kỳ (ID)', '${f.sessionId}'),
        _row('Số tín chỉ', '${f.credits}'),
        _row('Đơn giá / tín chỉ', fmtMoney(f.pricePerCredit)),
        _row('Số tiền', fmtMoney(f.amount)),
        _row('Hạn đóng', fmtDate(f.dueDate)),
        _row('Trạng thái', f.statusLabel),
        if (f.paymentMethod != null) _row('Phương thức', f.paymentMethod!),
        if (f.transactionId != null) _row('Mã giao dịch', f.transactionId!),
        if (f.paidAt != null) _row('Thời điểm đóng', fmtDateTime(f.paidAt!)),
      ]),
    );
  }
}

// ======================= THÊM KHOẢN PHÍ =======================
class CreateFeeScreen extends StatefulWidget {
  const CreateFeeScreen({super.key});

  @override
  State<CreateFeeScreen> createState() => _CreateFeeScreenState();
}

class _CreateFeeScreenState extends State<CreateFeeScreen> {
  late Future<List<List<dynamic>>> _lookups;
  StudentRow? _student;
  SubjectItem? _subject;
  SessionItem? _session;
  DateTime _due = DateTime.now().add(const Duration(days: 14));
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _lookups = Future.wait<List<dynamic>>([
      SchoolApi.instance.subjects(),
      SchoolApi.instance.sessions(),
    ]);
  }

  Future<void> _pickStudent() async {
    final s = await showDialog<StudentRow>(
        context: context, builder: (_) => const _StudentPickerDialog());
    if (s != null) setState(() => _student = s);
  }

  Future<void> _save() async {
    if (_student == null || _subject == null || _session == null) {
      showSnack(context, 'Vui lòng chọn đủ sinh viên, môn học và học kỳ', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await SchoolApi.instance.createFee(
        studentId: _student!.id,
        subjectId: _subject!.id,
        sessionId: _session!.id,
        dueDate: _due,
      );
      if (!mounted) return;
      showSnack(context, 'Đã tạo khoản phí');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thêm khoản phí')),
      body: FutureBuilder<List<List<dynamic>>>(
        future: _lookups,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorView(
              message: '${snap.error}',
              onRetry: () => setState(() {
                _lookups = Future.wait<List<dynamic>>([
                  SchoolApi.instance.subjects(),
                  SchoolApi.instance.sessions(),
                ]);
              }),
            );
          }
          final subjects = snap.data![0].cast<SubjectItem>();
          final sessions = snap.data![1].cast<SessionItem>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.person_search),
                label: Text(_student == null
                    ? 'Chọn sinh viên'
                    : '${_student!.fullName}${_student!.keyId != null ? ' (${_student!.keyId})' : ''}'),
                onPressed: _pickStudent,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SubjectItem>(
                value: _subject,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Môn học'),
                items: [
                  for (final s in subjects)
                    DropdownMenuItem(
                        value: s,
                        child: Text('${s.name} (${s.credits} TC)',
                            overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _subject = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SessionItem>(
                value: _session,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Học kỳ'),
                items: [
                  for (final s in sessions)
                    DropdownMenuItem(
                        value: s,
                        child: Text('${s.name} – ${s.academicYear}',
                            overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _session = v),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text('Hạn đóng: ${fmtDate(_due)}'),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _due,
                    firstDate: DateTime.now().subtract(const Duration(days: 30)),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                  );
                  if (d != null) setState(() => _due = d);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Số tiền được backend tự tính = số tín chỉ × đơn giá của học kỳ đã chọn '
                '(cần đã khai báo "Đơn giá tín chỉ" cho học kỳ đó).',
                style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Tạo khoản phí'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StudentPickerDialog extends StatefulWidget {
  const _StudentPickerDialog();

  @override
  State<_StudentPickerDialog> createState() => _StudentPickerDialogState();
}

class _StudentPickerDialogState extends State<_StudentPickerDialog> {
  final _ctrl = TextEditingController();
  List<StudentRow> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await SchoolApi.instance.students(size: 30, search: _ctrl.text);
      setState(() => _results = r.items);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Chọn sinh viên'),
      content: SizedBox(
        width: double.maxFinite,
        height: 380,
        child: Column(children: [
          TextField(
            controller: _ctrl,
            decoration: InputDecoration(
              hintText: 'Tìm theo tên / mã SV',
              isDense: true,
              suffixIcon:
                  IconButton(icon: const Icon(Icons.search), onPressed: _search),
            ),
            onSubmitted: (_) => _search(),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final s = _results[i];
                return ListTile(
                  title: Text(s.fullName),
                  subtitle: Text(
                      '${s.keyId ?? 'ID ${s.id}'}${s.majorName != null ? ' • ${s.majorName}' : ''}'),
                  onTap: () => Navigator.pop(context, s),
                );
              },
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
      ],
    );
  }
}
