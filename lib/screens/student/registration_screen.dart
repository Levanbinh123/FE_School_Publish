import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';

// ======================================================
// BẢNG MÀU NHẸ NHÀNG
// ======================================================
const Color _primary = Color(0xFF404040);
const Color _primaryLight = Color(0xFFDEDEDE);

const Color _success = Color(0xFF52765F);
const Color _successLight = Color(0xFFD4E3D8);

const Color _danger = Color(0xFF985858);

const Color _warning = Color(0xFF80663D);

const Color _background = Color(0xFFF2F2F2);
const Color _surface = Colors.white;

const Color _text = Color(0xFF181818);
const Color _muted = Color(0xFF3C3C3C);
const Color _border = Color(0xFFD6D6D6);
// ======================================================
// MÀN HÌNH ĐĂNG KÝ HỌC PHẦN
// ======================================================

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  late final AppLifecycleListener _lifecycle;
  late Future<SessionItem?> _sessionFuture;

  int _reloadTick = 0;

  @override
  void initState() {
    super.initState();
    _sessionFuture = _loadActiveSession();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (ModalRoute.of(context)?.isCurrent == true) _refresh();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<SessionItem?> _loadActiveSession() async {
    return SchoolApi.instance.currentActiveSession();
  }

  void _reloadLists() {
    if (!mounted) return;

    setState(() {
      _reloadTick++;
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _sessionFuture = _loadActiveSession();
      _reloadTick++;
    });

    // FutureBuilder hiển thị lỗi mạng và nút thử lại.
    try {
      await _sessionFuture;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: FutureBuilder<SessionItem?>(
          future: _sessionFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: _primary),
              );
            }

            if (snapshot.hasError) {
              return _MessageView(
                icon: Icons.error_outline,
                title: 'Không thể tải học kỳ',
                message: snapshot.error.toString(),
                actionText: 'Thử lại',
                onAction: _refresh,
              );
            }

            final session = snapshot.data;

            if (session == null) {
              return _MessageView(
                icon: Icons.event_busy_outlined,
                title: 'Chưa có học kỳ đang diễn ra',
                message:
                    'Hiện tại chưa có học kỳ nào được mở. '
                    'Vui lòng quay lại sau.',
                actionText: 'Tải lại',
                onAction: _refresh,
              );
            }

            return Column(
              children: [
                _SessionHeader(session: session),
                Expanded(
                  child: DefaultTabController(
                    key: ValueKey(_reloadTick),
                    length: 2,
                    child: Column(
                      children: [
                        Container(
                          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _border),
                          ),
                          child: const TabBar(
                            labelColor: _text,
                            unselectedLabelColor: _muted,
                            indicatorColor: _primary,
                            indicatorSize: TabBarIndicatorSize.tab,
                            indicatorWeight: 2.5,
                            dividerColor: Colors.transparent,
                            tabs: [
                              Tab(
                                icon: Icon(Icons.menu_book_outlined),
                                text: 'Lớp có thể đăng ký',
                              ),
                              Tab(
                                icon: Icon(Icons.fact_check_outlined),
                                text: 'Lớp đã đăng ký',
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _AvailableTab(
                                key: ValueKey('available_$_reloadTick'),
                                sessionId: session.id,
                                onChanged: _reloadLists,
                              ),
                              _MineTab(
                                key: ValueKey('mine_$_reloadTick'),
                                sessionId: session.id,
                                onChanged: _reloadLists,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ======================================================
// HEADER HỌC KỲ
// ======================================================

class _SessionHeader extends StatelessWidget {
  final SessionItem session;

  const _SessionHeader({required this.session});

  String _date(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: _primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.school_outlined,
                  color: _primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Đăng ký học phần',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.name,
                      style: const TextStyle(fontSize: 14, color: _muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _successLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, size: 14, color: _success),
                    SizedBox(width: 5),
                    Text(
                      'Đang diễn ra',
                      style: TextStyle(
                        fontSize: 12,
                        color: _success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 14),
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _HeaderInfo(
                icon: Icons.calendar_today_outlined,
                label: 'Thời gian',
                value: '${_date(session.start)} - ${_date(session.end)}',
              ),
              _HeaderInfo(
                icon: Icons.stars_outlined,
                label: 'Số tín chỉ tối đa',
                value: '${session.maxCredits} tín chỉ',
              ),
              if (session.academicYear.isNotEmpty)
                _HeaderInfo(
                  icon: Icons.school_outlined,
                  label: 'Năm học',
                  value: session.academicYear,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HeaderInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: _muted),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: _muted)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _text,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ======================================================
// TAB LỚP CÓ THỂ ĐĂNG KÝ
// ======================================================

class _AvailableTab extends StatefulWidget {
  final int sessionId;
  final VoidCallback onChanged;

  const _AvailableTab({
    super.key,
    required this.sessionId,
    required this.onChanged,
  });

  @override
  State<_AvailableTab> createState() => _AvailableTabState();
}

class _AvailableTabState extends State<_AvailableTab> {
  late Future<List<ClassSessionItem>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = SchoolApi.instance.availableClassSessions(widget.sessionId);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _register(ClassSessionItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Xác nhận đăng ký', style: TextStyle(color: _text)),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Đăng ký ${item.subjectName} · ${item.className}?'),
              const SizedBox(height: 10),
              _AttemptLabel(item.attempt),
              if (item.attempt.kind != 'New') ...[
                const SizedBox(height: 12),
                const Text(
                  'Lần học này có tính học phí. GPA tích lũy dùng điểm cao nhất của môn và chỉ tính tín chỉ một lần.',
                  style: TextStyle(fontSize: 14, color: _muted),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Đóng', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final message = await SchoolApi.instance.registerClassSession(item.id);

      if (!mounted) return;

      _showMessage(message);
      widget.onChanged();
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString());
      if (e is ApiException && e.statusCode == 409) widget.onChanged();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _text,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _primary,
      onRefresh: _refresh,
      child: FutureBuilder<List<ClassSessionItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _primary),
            );
          }

          if (snapshot.hasError) {
            return _MessageView(
              icon: Icons.error_outline,
              title: 'Không tải được danh sách lớp',
              message: snapshot.error.toString(),
              actionText: 'Thử lại',
              onAction: _refresh,
            );
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const _MessageView(
              icon: Icons.menu_book_outlined,
              title: 'Chưa có lớp học phần',
              message:
                  'Hiện tại không có lớp học phần nào phù hợp '
                  'để bạn đăng ký.',
            );
          }

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _ListHeader(title: 'Danh sách lớp học phần', count: items.length),
              const SizedBox(height: 12),
              ...items.map(
                (item) => _AvailableCard(
                  item: item,
                  onRegister: () => _register(item),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ======================================================
// CARD LỚP CÓ THỂ ĐĂNG KÝ
// ======================================================

class _AttemptLabel extends StatelessWidget {
  const _AttemptLabel(this.attempt);
  final StudyAttempt attempt;

  @override
  Widget build(BuildContext context) {
    final highlight = attempt.kind == 'Improvement';
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: highlight ? _primary : _background,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            attempt.label,
            style: TextStyle(
              color: highlight ? Colors.white : _text,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (attempt.previous.isNotEmpty)
          Text(
            'Điểm tốt nhất trước đó · ${attempt.previous}',
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
      ],
    );
  }
}

class _AvailableCard extends StatelessWidget {
  final ClassSessionItem item;
  final VoidCallback onRegister;

  const _AvailableCard({required this.item, required this.onRegister});

  String _date(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = item.maxStudents - item.enrolledCount;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.subjectName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _text,
                    ),
                  ),
                ),
                const Icon(Icons.menu_book_outlined, color: _primary),
              ],
            ),
            const SizedBox(height: 10),
            _AttemptLabel(item.attempt),
            const SizedBox(height: 12),
            _InfoLine(
              icon: Icons.groups_outlined,
              label: 'Lớp học phần',
              value: item.className,
            ),
            if (item.teacherName != null && item.teacherName!.isNotEmpty)
              _InfoLine(
                icon: Icons.person_outline,
                label: 'Giảng viên',
                value: item.teacherName!,
              ),
            _InfoLine(
              icon: Icons.people_outline,
              label: 'Sĩ số',
              value: '${item.enrolledCount}/${item.maxStudents}',
            ),
            _InfoLine(
              icon: Icons.event_outlined,
              label: 'Thời gian học',
              value: '${_date(item.startDate)} - ${_date(item.endDate)}',
            ),
            _InfoLine(
              icon: Icons.how_to_reg_outlined,
              label: 'Thời gian đăng ký',
              value:
                  '${_date(item.registrationStart)} - '
                  '${_date(item.registrationEnd)}',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    remaining > 0 ? 'Còn $remaining chỗ' : 'Đã đủ số lượng',
                    style: TextStyle(
                      fontSize: 13,
                      color: remaining > 0 ? _success : _danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: remaining > 0 ? onRegister : null,
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Đăng ký'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    disabledBackgroundColor: _border,
                    foregroundColor: Colors.white,
                    disabledForegroundColor: _muted,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// TAB LỚP ĐÃ ĐĂNG KÝ
// ======================================================

class _MineTab extends StatefulWidget {
  final int sessionId;
  final VoidCallback onChanged;

  const _MineTab({super.key, required this.sessionId, required this.onChanged});

  @override
  State<_MineTab> createState() => _MineTabState();
}

class _MineTabState extends State<_MineTab> {
  late Future<List<EnrollItem>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = SchoolApi.instance.myEnrollments(widget.sessionId);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  String _classSessionStatusName(int? status) {
    const names = {
      0: 'Dự kiến',
      1: 'Đang mở đăng ký',
      2: 'Đã đầy',
      3: 'Đã xác nhận',
      4: 'Đang diễn ra',
      5: 'Đã hoàn thành',
      6: 'Đã hủy',
      7: 'Đã đóng đăng ký',
      8: 'Chờ duyệt thanh toán',
      9: 'Đang mở thanh toán',
      10: 'Đã đóng thanh toán',
    };

    if (status == null) {
      return 'Không xác định';
    }

    return names[status] ?? 'Trạng thái không hợp lệ';
  }

  Future<void> _showCancelBlockedDialog(int? status) async {
    final statusName = _classSessionStatusName(status);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: _warning),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Không thể hủy đăng ký',
                  style: TextStyle(color: _text),
                ),
              ),
            ],
          ),
          content: Text(
            status == null
                ? 'Không lấy được trạng thái của lớp học phần. '
                      'Bạn vui lòng tải lại danh sách trước khi thử lại.'
                : 'Lớp học phần hiện có trạng thái "$statusName". '
                      'Bạn không thể hủy đăng ký ở trạng thái này.',
            style: const TextStyle(color: _muted),
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Đã hiểu'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _cancel(EnrollItem item) async {
    final classSessionId = item.classSessionId;

    if (classSessionId == null) {
      _showMessage('Không tìm thấy mã lớp học phần.');
      return;
    }

    // Chỉ cho hủy khi ClassSession đang mở đăng ký hoặc đã đầy.
    final status = item.classSessionStatus;

    if (status != 1 && status != 2) {
      await _showCancelBlockedDialog(status);
      return;
    }

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Hủy đăng ký', style: TextStyle(color: _text)),
          content: Text(
            'Bạn có chắc chắn muốn hủy đăng ký '
            '"${item.subjectName}" không?',
            style: const TextStyle(color: _muted),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Không', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: _danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Xác nhận hủy'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final message = await SchoolApi.instance.cancelRegistration(
        classSessionId,
      );

      if (!mounted) return;

      _showMessage(message);
      widget.onChanged();
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString());
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _text,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _primary,
      onRefresh: _refresh,
      child: FutureBuilder<List<EnrollItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _primary),
            );
          }

          if (snapshot.hasError) {
            return _MessageView(
              icon: Icons.error_outline,
              title: 'Không tải được danh sách đăng ký',
              message: snapshot.error.toString(),
              actionText: 'Thử lại',
              onAction: _refresh,
            );
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const _MessageView(
              icon: Icons.assignment_outlined,
              title: 'Chưa đăng ký học phần',
              message:
                  'Bạn chưa đăng ký lớp học phần nào '
                  'trong học kỳ này.',
            );
          }

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _ListHeader(title: 'Học phần đã đăng ký', count: items.length),
              const SizedBox(height: 12),
              ...items.map(
                (item) =>
                    _EnrollmentCard(item: item, onCancel: () => _cancel(item)),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ======================================================
// CARD LỚP ĐÃ ĐĂNG KÝ
// ======================================================

class _EnrollmentCard extends StatelessWidget {
  final EnrollItem item;
  final VoidCallback onCancel;

  const _EnrollmentCard({required this.item, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_outline, color: _success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.subjectName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _AttemptLabel(item.attempt),
            if (item.className != null && item.className!.isNotEmpty) ...[
              const SizedBox(height: 10),
              _InfoLine(
                icon: Icons.groups_outlined,
                label: 'Lớp học phần',
                value: item.className!,
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                // Luôn hiển thị nút.
                // Việc kiểm tra trạng thái diễn ra trong _cancel.
                onPressed: onCancel,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hủy đăng ký'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _danger,
                  side: const BorderSide(color: Color(0xFFEDE3E3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// HEADER DANH SÁCH
// ======================================================

class _ListHeader extends StatelessWidget {
  final String title;
  final int count;

  const _ListHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _text,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count lớp',
            style: const TextStyle(
              color: _primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ======================================================
// DÒNG THÔNG TIN
// ======================================================

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: _muted),
          const SizedBox(width: 8),
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: _text,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// TRẠNG THÁI RỖNG / LỖI
// ======================================================

class _MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionText;
  final Future<void> Function()? onAction;

  const _MessageView({
    required this.icon,
    required this.title,
    required this.message,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 70),
        Icon(icon, size: 58, color: _muted),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: _muted),
        ),
        if (actionText != null && onAction != null) ...[
          const SizedBox(height: 20),
          Center(
            child: FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh),
              label: Text(actionText!),
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
