import 'package:flutter/material.dart';

import 'assignments_screen.dart';
import 'attendance_screen.dart';

const Color _tabPrimary = Color(0xFF8FA8B8);
const Color _tabMuted = Color(0xFF9299A1);
const Color _tabBackground = Color(0xFFFAFBFC);

class ClassLearningScreen extends StatelessWidget {
  final int classSessionId;

  const ClassLearningScreen({super.key, required this.classSessionId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Container(
        color: _tabBackground,
        child: Column(
          children: [
            Material(
              color: Colors.white,
              child: TabBar(
                indicatorColor: _tabPrimary,
                indicatorWeight: 2,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: _tabPrimary,
                unselectedLabelColor: _tabMuted,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                dividerColor: const Color(0xFFEDF0F2),
                tabs: const [
                  Tab(
                    icon: Icon(Icons.assignment_outlined, size: 19),
                    text: 'Bài tập',
                  ),
                  Tab(
                    icon: Icon(Icons.fact_check_outlined, size: 19),
                    text: 'Điểm danh',
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  AssignmentsScreen(
                    key: ValueKey('assignments_$classSessionId'),
                    classSessionId: classSessionId,
                  ),
                  AttendanceScreen(
                    key: ValueKey('attendance_$classSessionId'),
                    classSessionId: classSessionId,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
