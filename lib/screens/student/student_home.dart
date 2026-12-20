import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../account_screen.dart';
import '../schedule_screen.dart';

import 'class_learning_screen.dart';
import 'fees_screen.dart';
import 'registration_screen.dart';
import 'scores_screen.dart';
import 'graduation_screen.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  int _index = 0;

  // Trạng thái ẩn/hiện sidebar trên web.
  bool _sidebarExpanded = true;

  // Màn hình bài tập và điểm danh.
  bool _showingClassLearning = false;
  int? _selectedClassSessionId;

  static const _titles = [
    'Lịch học',
    'Đăng ký học phần',
    'Điểm số',
    'Học phí',
    'Tài khoản',
  ];

  static const _icons = [
    Icons.calendar_month_outlined,
    Icons.app_registration_outlined,
    Icons.grade_outlined,
    Icons.payments_outlined,
    Icons.person_outline,
  ];

  static const _selectedIcons = [
    Icons.calendar_month,
    Icons.app_registration,
    Icons.grade,
    Icons.payments,
    Icons.person,
  ];

  void _openClassLearning(int classSessionId) {
    setState(() {
      _selectedClassSessionId = classSessionId;
      _showingClassLearning = true;
    });
  }

  void _backToSchedule() {
    setState(() {
      _showingClassLearning = false;
      _selectedClassSessionId = null;
      _index = 0;
    });
  }

  void _selectPage(int index) {
    setState(() {
      _index = index;
      _showingClassLearning = false;
      _selectedClassSessionId = null;
    });
  }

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
                          'Cổng sinh viên',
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

          // Các mục điều hướng.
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

          // Thông tin cuối sidebar.
          Divider(color: colors.outlineVariant, height: 1),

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
                        'Student Portal',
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

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthProvider>().session!;
    final colors = Theme.of(context).colorScheme;

    final pages = <Widget>[
      ScheduleScreen(
        teacher: false,
        isVisible: _index == 0,
        onOpenAssignments: _openClassLearning,
      ),
      _index == 1 ? const RegistrationScreen() : const SizedBox.shrink(),
      _index == 2 ? const ScoresScreen() : const SizedBox.shrink(),
      _index == 3 ? const FeesScreen() : const SizedBox.shrink(),
      AccountScreen(session: session),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWebLayout = constraints.maxWidth >= 800;

        return Scaffold(
          backgroundColor: colors.surfaceContainerLowest,

          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 1,
            backgroundColor: colors.surface,
            leading: !isWebLayout && !_showingClassLearning ? null : IconButton(
              tooltip: _showingClassLearning
                  ? 'Quay lại lịch học'
                  : isWebLayout
                  ? (_sidebarExpanded ? 'Thu gọn menu' : 'Mở rộng menu')
                  : 'Mở menu',
              icon: Icon(_showingClassLearning ? Icons.arrow_back : Icons.menu),
              onPressed: () {
                if (_showingClassLearning) {
                  _backToSchedule();
                } else if (isWebLayout) {
                  setState(() {
                    _sidebarExpanded = !_sidebarExpanded;
                  });
                }
              },
            ),
            title: Text(
              _showingClassLearning ? 'Bài tập và điểm danh' : _titles[_index],
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
            ),
            actions: [
              IconButton(tooltip: 'Kết quả tốt nghiệp', icon: const Icon(Icons.school_outlined), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GraduationScreen()))),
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

          // Giao diện web: sidebar bên trái.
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
                          ? ClassLearningScreen(
                              key: ValueKey(_selectedClassSessionId),
                              classSessionId: _selectedClassSessionId!,
                            )
                          : IndexedStack(index: _index, children: pages),
                    ),
                  ],
                )
              // Giao diện điện thoại: Drawer và NavigationBar.
              : _buildMobileLayout(pages: pages, colors: colors),

          bottomNavigationBar: !isWebLayout
              ? NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: _selectPage,
                  destinations: List.generate(
                    _titles.length,
                    (index) => NavigationDestination(
                      icon: Icon(_icons[index]),
                      selectedIcon: Icon(_selectedIcons[index]),
                      label: [
                        'Lịch',
                        'Đăng ký',
                        'Điểm',
                        'Học phí',
                        'Tôi',
                      ][index],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildMobileLayout({
    required List<Widget> pages,
    required ColorScheme colors,
  }) {
    return _showingClassLearning
        ? ClassLearningScreen(
            key: ValueKey(_selectedClassSessionId),
            classSessionId: _selectedClassSessionId!,
          )
        : IndexedStack(index: _index, children: pages);
  }
}
