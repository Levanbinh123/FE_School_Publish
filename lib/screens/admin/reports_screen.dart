import 'package:flutter/material.dart';

import 'academic_report_screen.dart';
import 'tuition_report_screen.dart';

/// Academic reporting is Admin-only, matching the existing API authorization.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, required this.isAdmin});
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    if (!isAdmin) return const TuitionReportScreen();
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const Material(
            color: Colors.white,
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Học phí'),
                Tab(text: 'Học tập theo học kỳ'),
                Tab(text: 'Học tập theo năm học'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                TuitionReportScreen(),
                AcademicSessionPicker(),
                AcademicYearPicker(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
