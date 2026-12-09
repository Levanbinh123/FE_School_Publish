import '../business_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../account_screen.dart';

import 'admin_fees_screen.dart';
import 'dashboard_screen.dart';
import 'manage_screen.dart';
import 'tuition_report_screen.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _index = 0;
  bool _sidebarExpanded = true;

  // Bảng màu xanh ghi dịu, đồng bộ Dashboard.
  static const Color _primaryColor = Color(0xFF3B3B3B);
  static const Color _backgroundColor = Color(0xFFF7F7F7);
  static const Color _borderColor = Color(0xFFEAEAEA);
  static const Color _textColor = Color(0xFF1F1F1F);
  static const Color _secondaryTextColor = Color(0xFF696969);
  static const Color _selectedColor = Color(0xFFEFEFEF);

  static const List<String> _titles = [
    'Tổng quan',
    'Học phí',
    'Báo cáo',
    'Quản lý',
    'Tài khoản',
  ];

  static const List<String> _mobileTitles = [
    'Tổng quan',
    'Học phí',
    'Báo cáo',
    'Quản lý',
    'Tôi',
  ];

  static const List<IconData> _icons = [
    Icons.dashboard_outlined,
    Icons.receipt_long_outlined,
    Icons.bar_chart_outlined,
    Icons.apps_outlined,
    Icons.person_outline,
  ];

  static const List<IconData> _selectedIcons = [
    Icons.dashboard_rounded,
    Icons.receipt_long_rounded,
    Icons.bar_chart_rounded,
    Icons.apps_rounded,
    Icons.person_rounded,
  ];

  void _selectPage(int index) {
    if (index < 0 || index >= _titles.length) return;

    setState(() {
      _index = index;
    });
  }

  // ============================================================
  // LOGO
  // ============================================================

  Widget _buildLogo({required bool expanded, required bool isAdmin}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: expanded ? 20 : 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _primaryColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          if (expanded) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SCHOOL MA',
                    style: TextStyle(
                      color: _textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isAdmin ? 'Cổng quản trị viên' : 'Cổng kế toán',
                    style: const TextStyle(
                      color: _secondaryTextColor,
                      fontSize: 12,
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

  // ============================================================
  // MENU ITEM
  // ============================================================

  Widget _buildMenuItem({
    required int index,
    required bool expanded,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final icon = selected ? _selectedIcons[index] : _icons[index];

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Tooltip(
        message: expanded ? '' : _titles[index],
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: expanded ? 13 : 0),
            decoration: BoxDecoration(
              color: selected ? _selectedColor : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: expanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected ? _primaryColor : _secondaryTextColor,
                ),
                if (expanded) ...[
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(
                      _titles[index],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selected ? _primaryColor : _textColor,
                      ),
                    ),
                  ),
                  if (selected)
                    Container(
                      width: 3,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _primaryColor,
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
  }

  // ============================================================
  // SIDEBAR - WEB
  // ============================================================

  Widget _buildSidebar({required bool expanded, required bool isAdmin}) {
    return Container(
      width: expanded ? 248 : 76,
      color: Colors.white,
      child: Column(
        children: [
          const SizedBox(height: 22),

          _buildLogo(expanded: expanded, isAdmin: isAdmin),

          const SizedBox(height: 32),

          if (expanded)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 12, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'MENU CHÍNH',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: _secondaryTextColor,
                  ),
                ),
              ),
            ),

          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
              itemCount: _titles.length,
              itemBuilder: (context, index) {
                return _buildMenuItem(
                  index: index,
                  expanded: expanded,
                  selected: _index == index,
                  onTap: () => _selectPage(index),
                );
              },
            ),
          ),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 15),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: _borderColor)),
            ),
            child: expanded
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.school_outlined,
                        size: 16,
                        color: _secondaryTextColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isAdmin ? 'Admin Portal' : 'Accountant Portal',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _secondaryTextColor,
                        ),
                      ),
                    ],
                  )
                : const Icon(Icons.school_outlined, color: _secondaryTextColor),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DRAWER - MOBILE
  // ============================================================

  Widget _buildDrawer({required bool isAdmin}) {
    return Drawer(
      backgroundColor: Colors.white,
      width: 280,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),

            _buildLogo(expanded: true, isAdmin: isAdmin),

            const SizedBox(height: 25),
            const Divider(color: _borderColor),

            const Padding(
              padding: EdgeInsets.fromLTRB(20, 15, 12, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'MENU CHÍNH',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: _secondaryTextColor,
                  ),
                ),
              ),
            ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _titles.length,
                itemBuilder: (context, index) {
                  return _buildMenuItem(
                    index: index,
                    expanded: true,
                    selected: _index == index,
                    onTap: () {
                      _selectPage(index);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),

            const Divider(color: _borderColor),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                isAdmin ? 'Admin Portal' : 'Accountant Portal',
                style: const TextStyle(
                  fontSize: 12,
                  color: _secondaryTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // APP BAR
  // ============================================================

  PreferredSizeWidget _buildAppBar({
    required bool isWebLayout,
    required bool isAdmin,
  }) {
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,

      leading: Builder(
        builder: (scaffoldContext) {
          return IconButton(
            tooltip: isWebLayout
                ? (_sidebarExpanded ? 'Thu gọn menu' : 'Mở rộng menu')
                : 'Mở menu',
            icon: Icon(
              isWebLayout ? Icons.menu_rounded : Icons.menu,
              color: _textColor,
            ),
            onPressed: () {
              if (isWebLayout) {
                setState(() {
                  _sidebarExpanded = !_sidebarExpanded;
                });
              } else {
                Scaffold.of(scaffoldContext).openDrawer();
              }
            },
          );
        },
      ),

      title: Text(
        _titles[_index],
        style: const TextStyle(
          color: _textColor,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),

      actions: [
 IconButton(tooltip: 'Nghiệp vụ bổ sung', icon: const Icon(Icons.fact_check_outlined), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BusinessScreen(role: isAdmin ? 'Admin' : 'Accountant')))),
        Padding(
          padding: const EdgeInsets.only(right: 18),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _backgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borderColor),
              ),
              child: Row(
                children: [
                  Icon(
                    isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.account_balance_wallet_outlined,
                    size: 17,
                    color: _primaryColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isAdmin ? 'Admin' : 'Kế toán',
                    style: const TextStyle(
                      color: _textColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthProvider>().session!;
    final isAdmin = session.isAdmin;

    final pages = <Widget>[
      const DashboardScreen(),
      const AdminFeesScreen(),
      const TuitionReportScreen(),
      ManageScreen(isAdmin: isAdmin),
      AccountScreen(session: session),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWebLayout = constraints.maxWidth >= 800;

        return Scaffold(
          backgroundColor: _backgroundColor,

          appBar: _buildAppBar(isWebLayout: isWebLayout, isAdmin: isAdmin),

          drawer: !isWebLayout ? _buildDrawer(isAdmin: isAdmin) : null,

          body: isWebLayout
              ? Row(
                  children: [
                    _buildSidebar(expanded: _sidebarExpanded, isAdmin: isAdmin),

                    const VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: _borderColor,
                    ),

                    Expanded(
                      child: IndexedStack(index: _index, children: pages),
                    ),
                  ],
                )
              : SafeArea(
                  child: IndexedStack(index: _index, children: pages),
                ),

          bottomNavigationBar: !isWebLayout
              ? NavigationBar(
                  height: 68,
                  backgroundColor: Colors.white,
                  elevation: 0,
                  selectedIndex: _index,
                  indicatorColor: _selectedColor,
                  onDestinationSelected: _selectPage,
                  destinations: List.generate(
                    _titles.length,
                    (index) => NavigationDestination(
                      icon: Icon(_icons[index], color: _secondaryTextColor),
                      selectedIcon: const Icon(
                        Icons.circle,
                        color: _primaryColor,
                        size: 9,
                      ),
                      label: _mobileTitles[index],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}
