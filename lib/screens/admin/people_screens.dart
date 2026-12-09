import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/crud.dart';
import '../../widgets/form_sheet.dart';

// ============================================================
// THEME
// ============================================================

const _primary = Color(0xFF393939);
const _background = Color(0xFFF7F7F7);
const _border = Color(0xFFEAEAEA);
const _muted = Color(0xFF696969);
const _text = Color(0xFF1D1D1D);

// ============================================================
// WIDGET DÙNG CHUNG
// ============================================================

Widget _personAvatar(String name, {IconData icon = Icons.person_outline}) {
  final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  return Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFF0F0F0),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      initial,
      style: const TextStyle(
        color: _primary,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

Widget _infoChip(IconData icon, String text) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: _muted),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ),
    ],
  );
}

Widget _sectionCard({required Widget child}) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _border),
    ),
    child: child,
  );
}

// ============================================================
// DANH SÁCH PHÂN TRANG
// ============================================================

class _PagedScreen<T> extends StatefulWidget {
  final String title;
  final bool searchable;
  final Future<PagedList<T>> Function(int page, String? search) fetch;
  final Widget Function(
    BuildContext context,
    T item,
    Future<void> Function() reload,
  )
  itemBuilder;
  final Future<bool?> Function(BuildContext context)? onAdd;
  final List<Widget> appBarActions;

  const _PagedScreen({
    required this.title,
    required this.fetch,
    required this.itemBuilder,
    this.searchable = false,
    this.onAdd,
    this.appBarActions = const [],
  });

  @override
  State<_PagedScreen<T>> createState() => _PagedScreenState<T>();
}

class _PagedScreenState<T> extends State<_PagedScreen<T>> {
  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();

  final List<T> _items = [];

  int _page = 0;
  int _total = 0;
  bool _loading = false;
  String? _error;

  bool get _hasMore => _items.length < _total;

  @override
  void initState() {
    super.initState();

    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;

    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200 &&
        _hasMore &&
        !_loading) {
      _load();
    }
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;

    setState(() {
      _loading = true;
      _error = null;

      if (reset) {
        _items.clear();
        _page = 0;
        _total = 0;
      }
    });

    try {
      final nextPage = _page + 1;

      final result = await widget.fetch(
        nextPage,
        _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _page = nextPage;
        _total = result.totalItems;
        _items.addAll(result.items);
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _add() async {
    final changed = await widget.onAdd!(context);

    if (changed == true && mounted) {
      await _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 18,
        title: Text(
          widget.title,
          style: const TextStyle(
            color: _text,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          ...widget.appBarActions,
          if (widget.appBarActions.isNotEmpty) const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _border),
        ),
      ),
      floatingActionButton: widget.onAdd == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _add,
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              elevation: 2,
              icon: const Icon(Icons.add, size: 20),
              label: const Text(
                'Thêm mới',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
      body: Column(
        children: [
          if (widget.searchable) _buildSearch(),
          if (_items.isNotEmpty) _buildCount(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchCtrl,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _load(reset: true),
        decoration: InputDecoration(
          hintText: 'Tìm kiếm theo tên hoặc mã...',
          hintStyle: const TextStyle(color: _muted, fontSize: 13),
          prefixIcon: const Icon(Icons.search, color: _muted, size: 21),
          suffixIcon: IconButton(
            tooltip: 'Xóa tìm kiếm',
            onPressed: () {
              _searchCtrl.clear();
              _load(reset: true);
            },
            icon: const Icon(Icons.close, size: 19, color: _muted),
          ),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: _border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: _border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: _primary, width: 1.3),
          ),
        ),
      ),
    );
  }

  Widget _buildCount() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 5, 17, 8),
      child: Row(
        children: [
          const Icon(Icons.people_outline, size: 16, color: _muted),
          const SizedBox(width: 7),
          Text(
            '${_items.length} / $_total kết quả',
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Tải lại',
            onPressed: () => _load(reset: true),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.refresh, size: 19, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error!, onRetry: () => _load(reset: true));
    }

    if (_items.isEmpty && !_loading) {
      return const EmptyView('Không có dữ liệu');
    }

    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      color: _primary,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(14, 5, 14, widget.onAdd == null ? 20 : 90),
        itemCount: _items.length + 1,
        itemBuilder: (context, index) {
          if (index < _items.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: widget.itemBuilder(
                context,
                _items[index],
                () => _load(reset: true),
              ),
            );
          }

          if (_loading) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
            );
          }

          if (_error != null) {
            return Center(
              child: TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text('Thử lại: $_error'),
              ),
            );
          }

          return const SizedBox(height: 16);
        },
      ),
    );
  }
}

// ============================================================
// SINH VIÊN
// ============================================================

class StudentsListScreen extends StatelessWidget {
  /// Admin: thêm / sửa / xoá. Kế toán: chỉ xem.
  final bool canManage;

  const StudentsListScreen({super.key, this.canManage = false});

  Future<bool?> _create(BuildContext context) async {
    List<MajorItem> majors;

    try {
      majors = await SchoolApi.instance.majors();
    } catch (e) {
      if (context.mounted) showSnack(context, '$e', error: true);
      return false;
    }

    if (!context.mounted) return false;

    if (majors.isEmpty) {
      showSnack(
        context,
        'Hãy tạo ngành học trước khi thêm sinh viên.',
        error: true,
      );
      return false;
    }

    final v = await showFormSheet(
      context,
      title: 'Thêm sinh viên',
      note:
          'Hệ thống tự tạo tài khoản đăng nhập bằng email và mật khẩu bên dưới.',
      fields: [
        const FieldSpec('first', 'Họ và tên đệm'),
        const FieldSpec('last', 'Tên'),
        const FieldSpec('dob', 'Ngày sinh', kind: FieldKind.date),
        FieldSpec(
          'join',
          'Ngày nhập học',
          kind: FieldKind.date,
          initial: DateTime.now(),
        ),
        FieldSpec(
          'major',
          'Ngành học',
          kind: FieldKind.dropdown,
          options: [for (final m in majors) Opt(m.id, m.name)],
        ),
        const FieldSpec(
          'year',
          'Năm học hiện tại',
          kind: FieldKind.integer,
          initial: 1,
          min: 1,
          max: 10,
        ),
        const FieldSpec(
          'email',
          'Email (dùng để đăng nhập)',
          kind: FieldKind.email,
        ),
        const FieldSpec(
          'pwd',
          'Mật khẩu (tối thiểu 6 ký tự)',
          kind: FieldKind.password,
          minLength: 6,
        ),
      ],
    );

    if (v == null || !context.mounted) return false;

    return runAction(
      context,
      () => SchoolApi.instance.createStudent(
        firstName: v['first'],
        lastName: v['last'],
        dob: v['dob'],
        dateOfJoin: v['join'],
        yearLevel: v['year'],
        majorId: v['major'],
        email: v['email'],
        password: v['pwd'],
      ),
    );
  }

  Future<bool?> _edit(BuildContext context, StudentRow row) async {
    StudentDetail d;

    try {
      d = await SchoolApi.instance.studentById(row.id);
    } catch (e) {
      if (context.mounted) showSnack(context, '$e', error: true);
      return false;
    }

    if (!context.mounted) return false;

    final v = await showFormSheet(
      context,
      title: 'Sửa thông tin sinh viên',
      note: 'Ngành học, năm học và mật khẩu không thay đổi tại đây.',
      fields: [
        FieldSpec('first', 'Họ và tên đệm', initial: d.firstName),
        FieldSpec('last', 'Tên', initial: d.lastName),
        FieldSpec('dob', 'Ngày sinh', kind: FieldKind.date, initial: d.dob),
        FieldSpec(
          'join',
          'Ngày nhập học',
          kind: FieldKind.date,
          initial: d.dateOfJoin,
        ),
        const FieldSpec('email', 'Email', kind: FieldKind.email),
      ],
    );

    if (v == null || !context.mounted) return false;

    return runAction(
      context,
      () => SchoolApi.instance.updateStudent(
        d.id,
        firstName: v['first'],
        lastName: v['last'],
        dob: v['dob'],
        dateOfJoin: v['join'],
        yearLevel: d.yearLevel,
        majorId: d.majorId,
        email: v['email'],
      ),
    );
  }

  Future<bool?> _delete(BuildContext context, StudentRow s) async {
    if (!await confirmDialog(
      context,
      'Xoá sinh viên',
      'Xoá sinh viên "${s.fullName}"? Thao tác này không thể hoàn tác.',
      okText: 'Xoá',
    )) {
      return false;
    }

    if (!context.mounted) return false;

    return runAction(context, () => SchoolApi.instance.deleteStudent(s.id));
  }

  @override
  Widget build(BuildContext context) {
    return _PagedScreen<StudentRow>(
      title: 'Sinh viên',
      searchable: true,
      onAdd: canManage ? _create : null,
      fetch: (page, search) =>
          SchoolApi.instance.students(page: page, search: search),
      itemBuilder: (context, s, reload) {
        return _sectionCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                _personAvatar(s.fullName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.fullName.isEmpty ? 'Chưa có tên' : s.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 5,
                        children: [
                          if (s.keyId != null && s.keyId!.isNotEmpty)
                            _infoChip(Icons.badge_outlined, s.keyId!),
                          if (s.majorName != null)
                            _infoChip(Icons.school_outlined, s.majorName!),
                          _infoChip(
                            Icons.layers_outlined,
                            'Năm ${s.yearLevel}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (canManage)
                  PopupMenuButton<String>(
                    tooltip: 'Thao tác',
                    icon: const Icon(Icons.more_vert, color: _muted),
                    onSelected: (action) async {
                      final changed = action == 'edit'
                          ? await _edit(context, s)
                          : await _delete(context, s);

                      if (changed == true) await reload();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 19),
                            SizedBox(width: 9),
                            Text('Chỉnh sửa'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 19,
                            ),
                            SizedBox(width: 9),
                            Text(
                              'Xóa sinh viên',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// GIÁO VIÊN
// ============================================================

class TeachersListScreen extends StatelessWidget {
  const TeachersListScreen({super.key});

  Future<bool?> _create(BuildContext context) async {
    final v = await showFormSheet(
      context,
      title: 'Thêm giáo viên',
      note:
          'Hệ thống tự tạo tài khoản giáo viên với email và mật khẩu bên dưới.',
      fields: [
        const FieldSpec('first', 'Họ và tên đệm'),
        const FieldSpec('last', 'Tên'),
        const FieldSpec('dob', 'Ngày sinh', kind: FieldKind.date),
        FieldSpec(
          'join',
          'Ngày vào làm',
          kind: FieldKind.date,
          initial: DateTime.now(),
        ),
        const FieldSpec('email', 'Email', kind: FieldKind.email),
        const FieldSpec('user', 'Tên đăng nhập', hint: 'Có thể trùng email'),
        const FieldSpec(
          'pwd',
          'Mật khẩu (tối thiểu 6 ký tự)',
          kind: FieldKind.password,
          minLength: 6,
        ),
        const FieldSpec('qual', 'Trình độ (vd: Thạc sĩ)'),
        const FieldSpec(
          'exp',
          'Số năm kinh nghiệm',
          kind: FieldKind.integer,
          initial: 0,
          min: 0,
          max: 60,
        ),
      ],
    );

    if (v == null || !context.mounted) return false;

    return runAction(
      context,
      () => SchoolApi.instance.createTeacher(
        firstName: v['first'],
        lastName: v['last'],
        dob: v['dob'],
        dateOfJoin: v['join'],
        email: v['email'],
        userName: v['user'],
        password: v['pwd'],
        experience: v['exp'],
        qualification: v['qual'],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _PagedScreen<TeacherRow>(
      title: 'Giáo viên',
      onAdd: _create,
      appBarActions: [
        IconButton(
          tooltip: 'Gán giáo viên vào học kỳ',
          icon: const Icon(Icons.assignment_ind_outlined, color: _primary),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AssignTeachersScreen()),
            );
          },
        ),
      ],
      fetch: (page, _) => SchoolApi.instance.teachers(page: page),
      itemBuilder: (context, t, reload) {
        return _sectionCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                _personAvatar(t.fullName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.fullName.isEmpty ? 'Chưa có tên' : t.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 5,
                        children: [
                          _infoChip(
                            Icons.school_outlined,
                            t.qualification.isEmpty
                                ? 'Chưa cập nhật trình độ'
                                : t.qualification,
                          ),
                          _infoChip(
                            Icons.work_outline,
                            '${t.yearsOfExperience} năm kinh nghiệm',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// GÁN GIÁO VIÊN VÀO HỌC KỲ
// ============================================================

class AssignTeachersScreen extends StatefulWidget {
  const AssignTeachersScreen({super.key});

  @override
  State<AssignTeachersScreen> createState() => _AssignTeachersScreenState();
}

class _AssignTeachersScreenState extends State<AssignTeachersScreen> {
  List<SessionItem> _sessions = [];
  List<TeacherRow> _teachers = [];

  final Set<int> _picked = {};

  int? _sessionId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final sessions = await SchoolApi.instance.sessions();
      final teachers = await SchoolApi.instance.teachers(page: 1, size: 200);

      sessions.sort((a, b) => b.start.compareTo(a.start));

      if (!mounted) return;

      setState(() {
        _sessions = sessions;
        _teachers = teachers.items;
        _sessionId ??= sessions.isEmpty ? null : sessions.first.id;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_sessionId == null || _picked.isEmpty || _saving) return;

    setState(() => _saving = true);

    final ok = await runAction(
      context,
      () => SchoolApi.instance.assignTeachersToSession(
        _sessionId!,
        _picked.toList(),
      ),
    );

    if (!mounted) return;

    setState(() => _saving = false);

    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'Gán giáo viên',
          style: TextStyle(
            color: _text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _border),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5))
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : _buildContent(),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 47,
          child: FilledButton(
            onPressed: (_saving || _sessionId == null || _picked.isEmpty)
                ? null
                : _save,
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              _saving ? 'Đang lưu...' : 'Gán ${_picked.length} giáo viên',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: _sectionCard(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Học kỳ',
                    style: TextStyle(
                      color: _text,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: _sessionId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: 'Chọn học kỳ',
                      isDense: true,
                      filled: true,
                      fillColor: _background,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: const BorderSide(color: _border),
                      ),
                    ),
                    items: [
                      for (final s in _sessions)
                        DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            '${s.name} - ${s.academicYear}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _sessionId = v),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 5, 17, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Danh sách giáo viên',
                  style: TextStyle(
                    color: _text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${_picked.length} đã chọn',
                style: const TextStyle(
                  color: _primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _teachers.isEmpty
              ? const EmptyView('Chưa có giáo viên')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  itemCount: _teachers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final teacher = _teachers[index];
                    final selected = _picked.contains(teacher.id);

                    return _sectionCard(
                      child: CheckboxListTile(
                        value: selected,
                        activeColor: _primary,
                        controlAffinity: ListTileControlAffinity.trailing,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 3,
                        ),
                        secondary: _personAvatar(teacher.fullName),
                        title: Text(
                          teacher.fullName,
                          style: const TextStyle(
                            color: _text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          teacher.qualification.isEmpty
                              ? 'Chưa cập nhật trình độ'
                              : teacher.qualification,
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _picked.add(teacher.id);
                            } else {
                              _picked.remove(teacher.id);
                            }
                          });
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ============================================================
// TẠO TÀI KHOẢN KẾ TOÁN
// ============================================================

/// Admin tạo tài khoản Kế toán mới.
Future<void> showCreateAccountant(BuildContext context) async {
  final v = await showFormSheet(
    context,
    title: 'Tạo tài khoản kế toán',
    fields: const [
      FieldSpec('name', 'Họ và tên'),
      FieldSpec('email', 'Email đăng nhập', kind: FieldKind.email),
      FieldSpec(
        'pwd',
        'Mật khẩu (tối thiểu 6 ký tự)',
        kind: FieldKind.password,
        minLength: 6,
      ),
    ],
  );

  if (v == null || !context.mounted) return;

  await runAction(
    context,
    () => SchoolApi.instance.createAccountant(v['name'], v['email'], v['pwd']),
  );
}
