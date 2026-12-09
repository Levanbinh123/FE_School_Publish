import 'package:flutter/material.dart';

import 'package:school_ma/screens/class/class_screen.dart';
import 'package:school_ma/screens/class_session/class_session_screen.dart';
import 'package:school_ma/screens/major/major_screen.dart';
import 'package:school_ma/screens/major_subject/major_subject_screen.dart';
import 'package:school_ma/screens/session/session_screen.dart';
import 'package:school_ma/screens/student/student_screen.dart';
import 'package:school_ma/screens/study_perius/schedule_screen.dart';
import 'package:school_ma/screens/study_perius/study_period_screen.dart';
import 'package:school_ma/screens/subject/subject_screen.dart';
import 'package:school_ma/screens/teacher/teacher_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<_MenuItem> _menuItems = [
    _MenuItem(
      title: 'Tổng quan',
      icon: Icons.dashboard_outlined,
      group: 'CHUNG',
    ),
    _MenuItem(
      title: 'Học sinh',
      icon: Icons.people_outline,
      group: 'QUẢN LÝ NHÂN SỰ',
    ),
    _MenuItem(
      title: 'Giáo viên',
      icon: Icons.person_outline,
      group: 'QUẢN LÝ NHÂN SỰ',
    ),
    _MenuItem(
      title: 'Lớp học',
      icon: Icons.groups_outlined,
      group: 'QUẢN LÝ ĐÀO TẠO',
    ),
    _MenuItem(
      title: 'Môn học',
      icon: Icons.menu_book_outlined,
      group: 'QUẢN LÝ ĐÀO TẠO',
    ),
    _MenuItem(
      title: 'Ngành học',
      icon: Icons.school_outlined,
      group: 'QUẢN LÝ ĐÀO TẠO',
    ),
    _MenuItem(
      title: 'Chương trình đào tạo',
      icon: Icons.library_books_outlined,
      group: 'QUẢN LÝ ĐÀO TẠO',
    ),
    _MenuItem(
      title: 'Năm học',
      icon: Icons.calendar_month_outlined,
      group: 'QUẢN LÝ HỌC TẬP',
    ),
    _MenuItem(
      title: 'Tiết học',
      icon: Icons.date_range_outlined,
      group: 'QUẢN LÝ HỌC TẬP',
    ),
    _MenuItem(
      title: 'Thời khóa biểu',
      icon: Icons.calendar_view_week_outlined,
      group: 'QUẢN LÝ HỌC TẬP',
    ),
    _MenuItem(
      title: 'Lớp học phần',
      icon: Icons.class_outlined,
      group: 'QUẢN LÝ HỌC TẬP',
    ),
  ];

  void _selectPage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildPage() {
    switch (_selectedIndex) {
      case 1:
        return const StudentScreen();
      case 2:
        return const TeacherScreenView();
      case 3:
        return const ClassScreen();
      case 4:
        return const SubjectScreen();
      case 5:
        return const MajorScreen();
      case 6:
        return const MajorSubjectScreen();
      case 7:
        return const SessionScreen();
      case 8:
        return const StudyPeriodScreen();
      case 9:
        return const ScheduleScreen();
      case 10:
        return const ClassSessionScreen();
      default:
        return _DashboardPage(onNavigate: _selectPage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Row(
          children: [
            _buildSidebar(),
            Expanded(child: _buildPage()),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // SIDEBAR
  // =====================================================

  Widget _buildSidebar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.of(context).size.width;
        final compact = screenWidth < 900;

        return Container(
          width: compact ? 76 : 255,
          color: const Color(0xFF172B4D),
          child: Column(
            children: [
              const SizedBox(height: 24),

              // LOGO
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: compact
                    ? const Icon(Icons.school, color: Colors.white, size: 34)
                    : const Row(
                        children: [
                          Icon(Icons.school, color: Colors.white, size: 34),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'SchoolProject',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 30),

              const Divider(color: Colors.white24, indent: 16, endIndent: 16),

              // MENU
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  itemCount: _menuItems.length,
                  itemBuilder: (context, index) {
                    final item = _menuItems[index];

                    final selected = _selectedIndex == index;

                    final showGroup =
                        index == 0 || _menuItems[index - 1].group != item.group;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showGroup && !compact)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 18, 8, 8),
                            child: Text(
                              item.group,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),

                        Tooltip(
                          message: compact ? item.title : '',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _selectPage(index),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 0 : 12,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFF315D96)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: compact
                                    ? MainAxisAlignment.center
                                    : MainAxisAlignment.start,
                                children: [
                                  Icon(
                                    item.icon,
                                    color: selected
                                        ? Colors.white
                                        : Colors.white70,
                                    size: 21,
                                  ),
                                  if (!compact) ...[
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : Colors.white70,
                                          fontSize: 13,
                                          fontWeight: selected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const Divider(color: Colors.white24, indent: 16, endIndent: 16),

              // FOOTER
              Padding(
                padding: const EdgeInsets.all(16),
                child: compact
                    ? const Icon(Icons.settings_outlined, color: Colors.white70)
                    : const Row(
                        children: [
                          Icon(Icons.settings_outlined, color: Colors.white70),
                          SizedBox(width: 12),
                          Text(
                            'School Management',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================
// MENU MODEL
// =====================================================

class _MenuItem {
  final String title;
  final IconData icon;
  final String group;

  const _MenuItem({
    required this.title,
    required this.icon,
    required this.group,
  });
}

// =====================================================
// DASHBOARD
// =====================================================

class _DashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const _DashboardPage({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final features = [
      _DashboardItem(
        title: 'Học sinh',
        description: 'Quản lý hồ sơ học sinh',
        icon: Icons.people_outline,
        index: 1,
      ),
      _DashboardItem(
        title: 'Giáo viên',
        description: 'Quản lý thông tin giáo viên',
        icon: Icons.person_outline,
        index: 2,
      ),
      _DashboardItem(
        title: 'Lớp học',
        description: 'Quản lý danh sách lớp',
        icon: Icons.groups_outlined,
        index: 3,
      ),

      _DashboardItem(
        title: 'Môn học',
        description: 'Quản lý môn học',
        icon: Icons.menu_book_outlined,
        index: 4,
      ),
      _DashboardItem(
        title: 'Ngành học',
        description: 'Quản lý ngành đào tạo',
        icon: Icons.school_outlined,
        index: 5,
      ),
      _DashboardItem(
        title: 'Chương trình đào tạo',
        description: 'Phân công môn học theo ngành',
        icon: Icons.library_books_outlined,
        index: 6,
      ),
      _DashboardItem(
        title: 'Năm học',
        description: 'Quản lý năm học',
        icon: Icons.calendar_month_outlined,
        index: 8,
      ),
      _DashboardItem(
        title: 'Tiết học',
        description: 'Quản lý thời gian học',
        icon: Icons.date_range_outlined,
        index: 9,
      ),
      _DashboardItem(
        title: 'Thời khóa biểu',
        description: 'Quản lý lịch học',
        icon: Icons.calendar_view_week_outlined,
        index: 10,
      ),
      _DashboardItem(
        title: 'Lớp học phần',
        description: 'Quản lý lớp học phần',
        icon: Icons.class_outlined,
        index: 11,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tổng quan hệ thống',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172B4D),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Chào mừng đến với hệ thống quản lý trường thần học.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),

            const SizedBox(height: 28),

            const Text(
              'Các chức năng quản lý',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 18),

            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1100
                    ? 4
                    : constraints.maxWidth >= 650
                    ? 3
                    : 2;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: features.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.35,
                  ),
                  itemBuilder: (context, index) {
                    final item = features[index];

                    return _DashboardCard(
                      item: item,
                      onTap: () => onNavigate(item.index),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// DASHBOARD ITEM
// =====================================================

class _DashboardItem {
  final String title;
  final String description;
  final IconData icon;
  final int index;

  const _DashboardItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.index,
  });
}

// =====================================================
// DASHBOARD CARD
// =====================================================

class _DashboardCard extends StatelessWidget {
  final _DashboardItem item;
  final VoidCallback onTap;

  const _DashboardCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 32, color: const Color(0xFF315D96)),
              const SizedBox(height: 14),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
