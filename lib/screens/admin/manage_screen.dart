import 'package:flutter/material.dart';

import 'academic_catalog_screen.dart';
import 'academic_report_screen.dart';
import 'catalog_screens.dart';
import 'classes_screen.dart';
import 'class_management_screen.dart';
import 'leaves_screen.dart';
import 'people_screens.dart';
import 'training_management_screen.dart';

class ManageScreen extends StatelessWidget {
  final bool isAdmin;

  const ManageScreen({super.key, required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    Widget header(String text) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF315F91),
          ),
        ),
      );
    }

    Widget tile(IconData icon, String title, String sub, Widget page) {
      return Card(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFE7EAEE)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFEAF0F6),
            child: Icon(icon, color: const Color(0xFF315F91)),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Color(0xFF263445),
            ),
          ),
          subtitle: Text(
            sub,
            style: const TextStyle(fontSize: 12, color: Color(0xFF77818D)),
          ),
          trailing: const Icon(Icons.chevron_right, color: Color(0xFF77818D)),
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => page));
          },
        ),
      );
    }

    return Container(
      color: const Color(0xFFF5F6F8),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          // ==================== ĐÀO TẠO ====================

          header('Đào tạo'),

          tile(
            Icons.school_outlined,
            'Quản lý đào tạo',
            'Quản lý năm học, học kỳ và đơn giá tín chỉ',
            TrainingManagementScreen(isAdmin: isAdmin),
          ),

          tile(
            Icons.category_outlined,
            'Ngành học và môn học',
            'Quản lý ngành đào tạo và danh mục môn học',
            AcademicCatalogScreen(isAdmin: isAdmin),
          ),

          // ==================== LỚP HỌC ====================
          if (isAdmin) ...[
            // tile(
            //   Icons.class_outlined,
            //   'Lớp',
            //   'Quản lý lớp và danh sách lớp học phần',
            //   const ClassesScreen(),
            // ),

            tile(
              Icons.calendar_view_week_outlined,
              'Quản lý lớp học',
              'Lớp học phần, thời khóa biểu và tiết học',
              const ClassManagementScreen(),
            ),
          ],

          // ==================== CON NGƯỜI ====================
          header('Con người'),

          tile(
            Icons.groups_outlined,
            'Sinh viên',
            isAdmin
                ? 'Thêm, sửa, xoá, tìm kiếm sinh viên'
                : 'Tìm kiếm danh sách sinh viên',
            StudentsListScreen(canManage: isAdmin),
          ),

          if (isAdmin) ...[
            tile(
              Icons.person_pin_outlined,
              'Giáo viên',
              'Thêm giáo viên, gán vào học kỳ',
              const TeachersListScreen(),
            ),

            tile(
              Icons.pause_circle_outline,
              'Đơn bảo lưu',
              'Duyệt, từ chối, xác nhận quay lại',
              const LeavesScreen(),
            ),

            Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE7EAEE)),
              ),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEAF0F6),
                  child: Icon(Icons.badge_outlined, color: Color(0xFF315F91)),
                ),
                title: const Text('Tài khoản kế toán'),
                subtitle: const Text('Tạo tài khoản đăng nhập cho kế toán'),
                trailing: const Icon(Icons.add),
                onTap: () => showCreateAccountant(context),
              ),
            ),
          ],

          // ==================== BÁO CÁO ====================
          if (isAdmin) ...[
            header('Báo cáo'),

            tile(
              Icons.analytics_outlined,
              'Báo cáo học tập',
              'Tỷ lệ đạt, điểm trung bình, GPA theo học kỳ và năm học',
              const SessionReportListScreen(),
            ),
          ],
        ],
      ),
    );
  }
}
