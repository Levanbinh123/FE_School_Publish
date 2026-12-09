import 'package:flutter/material.dart';

import 'classes_screen.dart';
import 'schedules_screen.dart';

class ClassManagementScreen extends StatelessWidget {
  const ClassManagementScreen({super.key});

  static const Color _primary = Color(0xFF343434);
  static const Color _background = Color(0xFFF6F6F6);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          title: const Text('Quản lý lớp học'),
          backgroundColor: Colors.white,
          foregroundColor: _primary,
          elevation: 0,
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: _primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: _primary,
            indicatorWeight: 3,
            tabs: [
              Tab(icon: Icon(Icons.menu_book_outlined), text: 'Lớp học phần'),
              Tab(
                icon: Icon(Icons.calendar_month_outlined),
                text: 'Thời khóa biểu',
              ),
              Tab(icon: Icon(Icons.schedule_outlined), text: 'Tiết học'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ClassSessionsScreen(embedded: true),
            SchedulesScreen(embedded: true),
            StudyPeriodsScreen(embedded: true),
          ],
        ),
      ),
    );
  }
}
