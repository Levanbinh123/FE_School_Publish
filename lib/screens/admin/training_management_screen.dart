import 'package:flutter/material.dart';

import 'academic_years_screen.dart';
import 'sessions_screen.dart';
import 'study_level_screen.dart';
import 'tuition_rates_screen.dart';

class TrainingManagementScreen extends StatelessWidget {
  final bool isAdmin;

  const TrainingManagementScreen({super.key, required this.isAdmin});

  static const Color _primary = Color(0xFF343434);
  static const Color _background = Color(0xFFF6F6F6);

  @override
  Widget build(BuildContext context) {
    final tabs = <Tab>[
      if (isAdmin)
        const Tab(icon: Icon(Icons.calendar_month_outlined), text: 'Năm học'),
      const Tab(icon: Icon(Icons.date_range_outlined), text: 'Học kỳ'),
      if (isAdmin)
        const Tab(icon: Icon(Icons.school_outlined), text: 'Xét trình độ'),
      const Tab(icon: Icon(Icons.payments_outlined), text: 'Đơn giá tín chỉ'),
    ];

    final pages = <Widget>[
      if (isAdmin) const AcademicYearsScreen(embedded: true),
      SessionsScreen(canManage: isAdmin, embedded: true),
      if (isAdmin) const StudyLevelScreen(),
      const TuitionRatesScreen(embedded: true),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quản lý đào tạo',
                style: TextStyle(
                  color: Color(0xFF1D1D1D),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Năm học, học kỳ và học phí',
                style: TextStyle(
                  color: Color(0xFF696969),
                  fontSize: 11,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: _primary,
            unselectedLabelColor: const Color(0xFF696969),
            indicatorColor: _primary,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            tabs: tabs,
          ),
        ),
        body: TabBarView(children: pages),
      ),
    );
  }
}
