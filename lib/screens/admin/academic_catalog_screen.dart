import 'package:flutter/material.dart';

import 'catalog_screens.dart';

class AcademicCatalogScreen extends StatelessWidget {
  final bool isAdmin;

  const AcademicCatalogScreen({super.key, required this.isAdmin});

  static const Color _primary = Color(0xFF315F91);
  static const Color _background = Color(0xFFF5F6F8);

  @override
  Widget build(BuildContext context) {
    final tabs = <Tab>[
      const Tab(icon: Icon(Icons.school_outlined), text: 'Ngành học'),
      const Tab(icon: Icon(Icons.menu_book_outlined), text: 'Môn học'),
    ];

    final pages = <Widget>[
      const MajorsScreen(),
      SubjectsScreen(canManage: isAdmin),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          title: const Text('Quản lý danh mục học tập'),
          backgroundColor: Colors.white,
          foregroundColor: _primary,
          elevation: 0,
          bottom: TabBar(
            tabs: tabs,
            labelColor: _primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: _primary,
            indicatorWeight: 3,
          ),
        ),
        body: TabBarView(children: pages),
      ),
    );
  }
}
