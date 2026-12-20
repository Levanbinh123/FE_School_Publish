import '../business_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../../core/models.dart';

import '../account_screen.dart';
import '../schedule_screen.dart';

import 'teacher_class_learning_screen.dart';
import 'teacher_scores_screen.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // 0: Lịch dạy
  // 1: Điểm số
  // 2: Tài khoản
  int _index = 0;

  // Sidebar trên giao diện Web.
  bool _sidebarExpanded = true;

  // Lớp học phần đang được chọn.
  ScheduleItem? _selectedSchedule;

  bool get _showingClassLearning => _selectedSchedule != null;

  // Ba chức năng chính của giảng viên.
  static const List<String> _titles = ['Lịch dạy', 'Điểm số', 'Tài khoản'];

  static const List<String> _shortTitles = ['Lịch', 'Điểm', 'Tôi'];

  static const List<IconData> _icons = [
    Icons.calendar_month_outlined,
    Icons.grade_outlined,
    Icons.person_outline,
  ];

  static const List<IconData> _selectedIcons = [
    Icons.calendar_month,
    Icons.grade,
    Icons.person,
  ];

  // ============================================================
  // MỞ LỚP HỌC PHẦN
  // ============================================================

  void _openClassLearning(ScheduleItem schedule) {
    setState(() {
      _selectedSchedule = schedule;
    });

    _scaffoldKey.currentState?.closeDrawer();
  }

  // ============================================================
  // QUAY LẠI LỊCH DẠY
  // ============================================================

  void _backToSchedule() {
    setState(() {
      _selectedSchedule = null;
      _index = 0;
    });
  }

  // ============================================================
  // CHUYỂN TRANG
  // ============================================================

  void _selectPage(int index) {
    if (index < 0 || index >= _titles.length) return;

    setState(() {
      _index = index;
      _selectedSchedule = null;
    });

    _scaffoldKey.currentState?.closeDrawer();
  }

  // ============================================================
  // SIDEBAR
  // ============================================================

  Widget _buildSidebar({required bool expanded, required ColorScheme colors}) {
    return Container(
      width: expanded ? 250 : 76,
      color: colors.surface,
      child: Column(
        children: [
          const SizedBox(height: 20),

          // Logo và tên hệ thống.
          Padding(
            padding: EdgeInsets.symmetric(horizontal: expanded ? 18 : 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.school, color: colors.onPrimary, size: 25),
                ),
                if (expanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SCHOOL MA',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          'Cổng giảng viên',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 28),

          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'MENU CHÍNH',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),

          // Ba chức năng chính.
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
              itemCount: _titles.length,
              itemBuilder: (context, index) {
                final selected = !_showingClassLearning && _index == index;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Tooltip(
                    message: expanded ? '' : _titles[index],
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _selectPage(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 48,
                        padding: EdgeInsets.symmetric(
                          horizontal: expanded ? 14 : 0,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? colors.primaryContainer
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: expanded
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? _selectedIcons[index] : _icons[index],
                              color: selected
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                              size: 22,
                            ),
                            if (expanded) ...[
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  _titles[index],
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    color: selected
                                        ? colors.primary
                                        : colors.onSurface,
                                  ),
                                ),
                              ),
                              if (selected)
                                Container(
                                  width: 4,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Divider(color: colors.outlineVariant, height: 1),

          // Chân sidebar.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: expanded
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Teacher Portal',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  )
                : Icon(Icons.school_outlined, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CÁC TRANG CHÍNH
  // ============================================================

  List<Widget> _buildPages(session) {
    return [
      // Trang 0: Lịch dạy.
      ScheduleScreen(
        teacher: true,
        isVisible: _index == 0,
        onOpenClassLearning: _openClassLearning,
      ),

      // Trang 1: Điểm số.
      _index == 1 ? const TeacherScoresScreen() : const SizedBox.shrink(),

      // Trang 2: Tài khoản.
      AccountScreen(session: session),
    ];
  }

  // ============================================================
  // LỚP HỌC PHẦN ĐƯỢC CHỌN
  // ============================================================

  Widget _buildClassLearning() {
    final schedule = _selectedSchedule!;

    return TeacherClassLearningScreen(
      key: ValueKey('class_${schedule.id}'),
      schedule: schedule,
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthProvider>().session;
    final colors = Theme.of(context).colorScheme;

    if (session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWebLayout = constraints.maxWidth >= 800;

        final pages = _buildPages(session);

        final pageTitle = _showingClassLearning
            ? 'Quản lý lớp học phần'
            : _titles[_index];

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: colors.surfaceContainerLowest,

          // Drawer trên điện thoại.
          drawer: !isWebLayout
              ? Drawer(
                  width: 270,
                  child: SafeArea(
                    child: _buildSidebar(expanded: true, colors: colors),
                  ),
                )
              : null,

          // ====================================================
          // APP BAR
          // ====================================================
          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 1,
            backgroundColor: colors.surface,

            leading: IconButton(
              tooltip: _showingClassLearning
                  ? 'Quay lại lịch dạy'
                  : isWebLayout
                  ? (_sidebarExpanded ? 'Thu gọn menu' : 'Mở rộng menu')
                  : 'Mở menu',
              icon: Icon(
                _showingClassLearning
                    ? Icons.arrow_back
                    : isWebLayout
                    ? Icons.menu_open
                    : Icons.menu,
              ),
              onPressed: () {
                if (_showingClassLearning) {
                  _backToSchedule();
                } else if (isWebLayout) {
                  setState(() {
                    _sidebarExpanded = !_sidebarExpanded;
                  });
                } else {
                  _scaffoldKey.currentState?.openDrawer();
                }
              },
            ),

            title: Text(
              pageTitle,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
            ),

            actions: [
 IconButton(tooltip: 'Nghiệp vụ bổ sung', icon: const Icon(Icons.fact_check_outlined), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BusinessScreen(role: 'Teacher')))),
              if (isWebLayout)
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Center(
                    child: CircleAvatar(
                      radius: 17,
                      backgroundColor: colors.primaryContainer,
                      child: Icon(
                        Icons.person,
                        color: colors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // ====================================================
          // BODY
          // ====================================================
          body: isWebLayout
              ? Row(
                  children: [
                    _buildSidebar(expanded: _sidebarExpanded, colors: colors),

                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: colors.outlineVariant,
                    ),

                    Expanded(
                      child: _showingClassLearning
                          ? _buildClassLearning()
                          : IndexedStack(index: _index, children: pages),
                    ),
                  ],
                )
              : _showingClassLearning
              ? _buildClassLearning()
              : IndexedStack(index: _index, children: pages),

          // ====================================================
          // NAVIGATION BAR MOBILE
          // ====================================================
          bottomNavigationBar: !isWebLayout && !_showingClassLearning
              ? NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: _selectPage,
                  destinations: List.generate(
                    _titles.length,
                    (index) => NavigationDestination(
                      icon: Icon(_icons[index]),
                      selectedIcon: Icon(_selectedIcons[index]),
                      label: _shortTitles[index],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}
