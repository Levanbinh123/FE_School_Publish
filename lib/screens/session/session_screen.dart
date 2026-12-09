import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/session/session_model.dart';
import 'package:school_ma/data/models/session/create_session_request.dart';
import 'package:school_ma/data/models/session/tuition_rate_model.dart';

import 'package:school_ma/viewmodels/session/session_cubit.dart';
import 'package:school_ma/viewmodels/session/session_state.dart';

import 'package:school_ma/viewmodels/session/tuition_rate_cubit.dart';
import 'package:school_ma/viewmodels/session/tuition_rate_state.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SessionCubit>().getAllSessions();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSessionDialog,
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Thêm Session'),
      ),
      body: SafeArea(
        child: BlocConsumer<SessionCubit, SessionState>(
          listener: (context, state) {
            if (state is SessionSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.green,
                ),
              );
            }

            if (state is SessionError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          builder: (context, state) {
            final sessions = state is SessionLoaded
                ? state.sessions
                : <SessionModel>[];

            final filteredSessions = sessions.where((session) {
              final query = _searchQuery.toLowerCase();

              return session.name.toLowerCase().contains(query) ||
                  session.academicYear.toLowerCase().contains(query) ||
                  'học kỳ ${session.semesterNumber}'.contains(query) ||
                  session.statusText.toLowerCase().contains(query);
            }).toList();

            return Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: _buildBody(state, filteredSessions, sessions.length),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE8ECF3))),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: Color(0xFF2563EB),
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quản lý Session',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172033),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Quản lý kỳ học và học phí theo kỳ',
                  style: TextStyle(fontSize: 13, color: Color(0xFF8993A4)),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Làm mới',
            onPressed: () {
              context.read<SessionCubit>().getAllSessions();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody(
    SessionState state,
    List<SessionModel> sessions,
    int totalSessions,
  ) {
    if (state is SessionInitial || state is SessionLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is SessionError) {
      return _buildError(state.message);
    }

    return RefreshIndicator(
      onRefresh: () async {
        await context.read<SessionCubit>().getAllSessions();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 100),
        children: [
          _buildStats(totalSessions),
          const SizedBox(height: 22),

          _buildSearchBar(),
          const SizedBox(height: 20),

          Row(
            children: [
              const Text(
                'Danh sách Session',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172033),
                ),
              ),
              const Spacer(),
              Text(
                '$totalSessions Session',
                style: const TextStyle(color: Color(0xFF8993A4), fontSize: 13),
              ),
            ],
          ),

          const SizedBox(height: 14),

          if (sessions.isEmpty)
            _buildEmpty(
              icon: Icons.calendar_today_outlined,
              title: 'Chưa có Session',
              subtitle: 'Thêm Session đầu tiên để bắt đầu quản lý kỳ học.',
            )
          else if (sessions.isEmpty && _searchQuery.isNotEmpty)
            _buildEmpty(
              icon: Icons.search_off,
              title: 'Không tìm thấy Session',
              subtitle: 'Thử tìm kiếm bằng từ khóa khác.',
            )
          else
            ...sessions.map(
              (session) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildSessionCard(session),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // STATS
  // ============================================================

  Widget _buildStats(int total) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng số Session',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$total',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.trending_up_rounded,
            color: Colors.white70,
            size: 28,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE8ECF3)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            _searchQuery = value.trim();
          });
        },
        decoration: InputDecoration(
          hintText: 'Tìm kiếm Session...',
          prefixIcon: const Icon(Icons.search, color: Color(0xFF8993A4)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                  icon: const Icon(Icons.close),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SESSION CARD
  // ============================================================

  Widget _buildSessionCard(SessionModel session) {
    final sessionName = session.name.isEmpty
        ? 'Session #${session.id}'
        : session.name;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECF3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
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
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sessionName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172033),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Session ID: ${session.id}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8993A4),
                      ),
                    ),
                  ],
                ),
              ),

              PopupMenuButton<String>(
                onSelected: (value) {
                  _handleSessionAction(value, session);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'tuition',
                    child: Row(
                      children: [
                        Icon(Icons.payments_outlined, color: Colors.green),
                        SizedBox(width: 8),
                        Text('Thiết lập học phí'),
                      ],
                    ),
                  ),

                  if (session.status == SessionStatus.planned)
                    const PopupMenuItem(
                      value: 'activate',
                      child: Row(
                        children: [
                          Icon(Icons.play_circle_outline, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Kích hoạt Session'),
                        ],
                      ),
                    ),

                  if (session.status == SessionStatus.active)
                    const PopupMenuItem(
                      value: 'complete',
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, color: Colors.green),
                          SizedBox(width: 8),
                          Text('Hoàn thành Session'),
                        ],
                      ),
                    ),

                  if (session.isFinalSemester &&
                      session.status == SessionStatus.completed &&
                      !session.isAcademicYearClosed)
                    const PopupMenuItem(
                      value: 'close',
                      child: Row(
                        children: [
                          Icon(Icons.lock_outline, color: Colors.deepOrange),
                          SizedBox(width: 8),
                          Text('Đóng năm học'),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildTag(
                'Năm học: ${session.academicYear}',
                const Color(0xFFEFF6FF),
                const Color(0xFF1D4ED8),
              ),
              _buildTag(
                'Học kỳ ${session.semesterNumber}',
                const Color(0xFFF3E8FF),
                const Color(0xFF7E22CE),
              ),
              _buildTag(
                session.statusText,
                _statusBackground(session.status),
                _statusForeground(session.status),
              ),
              if (session.isFinalSemester)
                _buildTag(
                  'Học kỳ cuối',
                  const Color(0xFFFFEDD5),
                  const Color(0xFFC2410C),
                ),
              if (session.isAcademicYearClosed)
                _buildTag(
                  'Đã đóng năm học',
                  const Color(0xFFDCFCE7),
                  const Color(0xFF15803D),
                ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFE8ECF3)),
          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.event_available_outlined,
                  label: 'Thời gian',
                  value:
                      '${_formatDate(session.start)} - ${_formatDate(session.end)}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.credit_score_outlined,
                  label: 'Tín chỉ tối đa',
                  value: '${session.maxCredits}',
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                _showTuitionRateDialog(
                  sessionId: session.id,
                  sessionName: sessionName,
                );
              },
              icon: const Icon(Icons.payments_outlined, size: 18),
              label: const Text('Thiết lập / chỉnh học phí'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF15803D),
                side: const BorderSide(color: Color(0xFFBBF7D0)),
                backgroundColor: const Color(0xFFF0FDF4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SESSION ACTIONS
  // ============================================================

  Future<void> _handleSessionAction(String action, SessionModel session) async {
    final cubit = context.read<SessionCubit>();

    switch (action) {
      case 'tuition':
        await _showTuitionRateDialog(
          sessionId: session.id,
          sessionName: session.name,
        );
        break;

      case 'activate':
        await cubit.activateSession(session.id);
        break;

      case 'complete':
        await cubit.completeSession(session.id);
        break;

      case 'close':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Đóng năm học?'),
              content: Text(
                'Bạn có chắc muốn đóng năm học '
                '${session.academicYear}?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Xác nhận'),
                ),
              ],
            );
          },
        );

        if (confirmed == true && mounted) {
          await cubit.closeAcademicYear(session.id);
        }
        break;
    }
  }

  // ============================================================
  // TAG
  // ============================================================

  Widget _buildTag(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _statusBackground(SessionStatus status) {
    switch (status) {
      case SessionStatus.planned:
        return const Color(0xFFFEF3C7);
      case SessionStatus.active:
        return const Color(0xFFDCFCE7);
      case SessionStatus.completed:
        return const Color(0xFFE2E8F0);
    }
  }

  Color _statusForeground(SessionStatus status) {
    switch (status) {
      case SessionStatus.planned:
        return const Color(0xFFB45309);
      case SessionStatus.active:
        return const Color(0xFF15803D);
      case SessionStatus.completed:
        return const Color(0xFF475569);
    }
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Color(0xFF8993A4), fontSize: 11),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // EMPTY
  // ============================================================

  Widget _buildEmpty({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECF3)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF8993A4), fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ERROR
  // ============================================================

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 50, color: Colors.red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () {
                context.read<SessionCubit>().getAllSessions();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ADD SESSION DIALOG
  // ============================================================

  Future<void> _showAddSessionDialog() async {
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController();
    final academicYearController = TextEditingController();
    final semesterController = TextEditingController(text: '1');
    final maxCreditsController = TextEditingController(text: '30');

    DateTime? startDate;
    DateTime? endDate;

    bool isFinalSemester = false;
    bool isSaving = false;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                title: const Text(
                  'Thêm Session',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                content: SizedBox(
                  width: 420,
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextFormField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              labelText: 'Tên Session',
                              hintText: 'Ví dụ: Học kỳ 1',
                              prefixIcon: Icon(Icons.school),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Vui lòng nhập tên Session';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          TextFormField(
                            controller: academicYearController,
                            decoration: const InputDecoration(
                              labelText: 'Năm học',
                              hintText: 'Ví dụ: 2026-2027',
                              prefixIcon: Icon(Icons.date_range),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final year = (value ?? '').trim();

                              if (!RegExp(r'^\d{4}-\d{4}$').hasMatch(year)) {
                                return 'Năm học phải có dạng 2026-2027';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          TextFormField(
                            controller: semesterController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Số học kỳ',
                              prefixIcon: Icon(Icons.format_list_numbered),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final number = int.tryParse(value?.trim() ?? '');

                              if (number == null || number <= 0) {
                                return 'Số học kỳ phải lớn hơn 0';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 8),

                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Học kỳ cuối năm'),
                            subtitle: const Text(
                              'Đánh dấu nếu đây là học kỳ cuối cùng '
                              'của năm học',
                            ),
                            value: isFinalSemester,
                            onChanged: isSaving
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      isFinalSemester = value;
                                    });
                                  },
                          ),

                          const SizedBox(height: 8),

                          TextFormField(
                            controller: maxCreditsController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Số tín chỉ tối đa',
                              prefixIcon: Icon(Icons.credit_score),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final credits = int.tryParse(value?.trim() ?? '');

                              if (credits == null || credits <= 0) {
                                return 'Số tín chỉ phải lớn hơn 0';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 14),

                          _buildDatePickerTile(
                            title: 'Ngày bắt đầu',
                            date: startDate,
                            icon: Icons.calendar_today,
                            enabled: !isSaving,
                            onTap: () async {
                              final date = await showDatePicker(
                                context: dialogContext,
                                initialDate: startDate ?? DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );

                              if (date != null) {
                                setDialogState(() {
                                  startDate = date;

                                  if (endDate != null &&
                                      endDate!.isBefore(date)) {
                                    endDate = null;
                                  }
                                });
                              }
                            },
                          ),

                          const Divider(),

                          _buildDatePickerTile(
                            title: 'Ngày kết thúc',
                            date: endDate,
                            icon: Icons.event,
                            enabled: !isSaving,
                            onTap: () async {
                              final date = await showDatePicker(
                                context: dialogContext,
                                initialDate:
                                    endDate ?? startDate ?? DateTime.now(),
                                firstDate: startDate ?? DateTime(2020),
                                lastDate: DateTime(2100),
                              );

                              if (date != null) {
                                setDialogState(() {
                                  endDate = date;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('Hủy'),
                  ),

                  ElevatedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            if (startDate == null || endDate == null) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Vui lòng chọn ngày bắt đầu và kết thúc',
                                  ),
                                ),
                              );
                              return;
                            }

                            if (!endDate!.isAfter(startDate!)) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Ngày kết thúc phải sau ngày bắt đầu',
                                  ),
                                ),
                              );
                              return;
                            }

                            final request = CreateSessionRequest(
                              name: nameController.text.trim(),
                              start: startDate!,
                              end: endDate!,
                              maxCredits: int.parse(
                                maxCreditsController.text.trim(),
                              ),
                              academicYear: academicYearController.text.trim(),
                              semesterNumber: int.parse(
                                semesterController.text.trim(),
                              ),
                              isFinalSemester: isFinalSemester,
                            );

                            setDialogState(() {
                              isSaving = true;
                            });

                            final cubit = this.context.read<SessionCubit>();

                            await cubit.addSession(request);

                            if (!dialogContext.mounted) return;

                            if (cubit.state is SessionError) {
                              final error = cubit.state as SessionError;

                              setDialogState(() {
                                isSaving = false;
                              });

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(error.message),
                                  backgroundColor: Colors.red,
                                ),
                              );

                              return;
                            }
                          },
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(isSaving ? 'Đang lưu...' : 'Lưu'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
      academicYearController.dispose();
      semesterController.dispose();
      maxCreditsController.dispose();
    }
  }

  Widget _buildDatePickerTile({
    required String title,
    required DateTime? date,
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: const Color(0xFF64748B)),
      title: Text(title),
      subtitle: Text(date == null ? 'Chưa chọn ngày' : _formatDate(date)),
      trailing: const Icon(Icons.edit_calendar),
      onTap: enabled ? onTap : null,
    );
  }

  // ============================================================
  // TUITION RATE DIALOG
  // ============================================================

  Future<void> _showTuitionRateDialog({
    required int sessionId,
    required String sessionName,
  }) async {
    final cubit = context.read<TuitionRateCubit>();

    await cubit.loadRates();

    if (!mounted) return;

    final state = cubit.state;

    if (state is! TuitionRateLoaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state is TuitionRateError
                ? state.message
                : 'Không tải được dữ liệu học phí',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    TuitionRateModel? existingRate;

    for (final rate in state.rates) {
      if (rate.sessionId == sessionId) {
        existingRate = rate;
        break;
      }
    }

    final priceController = TextEditingController(
      text: existingRate == null
          ? ''
          : existingRate.pricePerCredit.toStringAsFixed(0),
    );

    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                title: Text(
                  existingRate == null
                      ? 'Thiết lập học phí'
                      : 'Chỉnh sửa học phí',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                content: SizedBox(
                  width: 420,
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.school,
                            color: Color(0xFF16A34A),
                          ),
                          title: Text(sessionName),
                          subtitle: Text('Session ID: $sessionId'),
                        ),

                        const SizedBox(height: 16),

                        TextFormField(
                          controller: priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Giá một tín chỉ (VNĐ)',
                            hintText: 'Ví dụ: 500000',
                            prefixIcon: Icon(Icons.payments),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final price = double.tryParse((value ?? '').trim());

                            if (price == null || price <= 0) {
                              return 'Giá phải lớn hơn 0';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 12),

                        Text(
                          existingRate == null
                              ? 'Session này chưa có mức học phí.'
                              : 'Giá hiện tại: '
                                    '${_formatMoney(existingRate.pricePerCredit)} VNĐ/tín chỉ',
                          style: const TextStyle(
                            color: Color(0xFF8993A4),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('Hủy'),
                  ),

                  ElevatedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            final price = double.parse(
                              priceController.text.trim(),
                            );

                            setDialogState(() {
                              isSaving = true;
                            });

                            try {
                              if (existingRate == null) {
                                await cubit.createRate(
                                  sessionId: sessionId,
                                  pricePerCredit: price,
                                );
                              } else {
                                await cubit.updateRate(
                                  id: existingRate!.id,
                                  pricePerCredit: price,
                                );
                              }

                              if (!dialogContext.mounted) return;

                              final result = cubit.state;

                              if (result is TuitionRateError) {
                                setDialogState(() {
                                  isSaving = false;
                                });

                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(result.message),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              if (result is! TuitionRateLoaded &&
                                  result is! TuitionRateSuccess) {
                                setDialogState(() {
                                  isSaving = false;
                                });
                                return;
                              }

                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    existingRate == null
                                        ? 'Thiết lập học phí thành công'
                                        : 'Cập nhật học phí thành công',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                isSaving = false;
                              });

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text('Lỗi: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(isSaving ? 'Đang lưu...' : 'Lưu học phí'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      priceController.dispose();
    }
  }

  // ============================================================
  // FORMAT
  // ============================================================

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatMoney(double amount) {
    return amount
        .toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.');
  }
}
