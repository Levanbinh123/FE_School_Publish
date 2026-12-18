import 'package:flutter/material.dart';

import '../business_screen.dart';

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
            color: Color(0xFF343434),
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
          side: const BorderSide(color: Color(0xFFEAEAEA)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFEFEFEF),
            child: Icon(icon, color: const Color(0xFF343434)),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Color(0xFF1D1D1D),
            ),
          ),
          subtitle: Text(
            sub,
            style: const TextStyle(fontSize: 12, color: Color(0xFF696969)),
          ),
          trailing: const Icon(Icons.chevron_right, color: Color(0xFF696969)),
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => page));
          },
        ),
      );
    }

    return Container(
      color: const Color(0xFFF6F6F6),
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
            tile(
              Icons.class_outlined,
              'Lớp / phòng học',
              'Tạo lớp, sửa tên và xem các lớp học phần',
              const ClassesScreen(),
            ),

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
                side: const BorderSide(color: Color(0xFFEAEAEA)),
              ),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFEFEF),
                  child: Icon(Icons.badge_outlined, color: Color(0xFF343434)),
                ),
                title: const Text('Tài khoản kế toán'),
                subtitle: const Text('Tạo tài khoản đăng nhập cho kế toán'),
                trailing: const Icon(Icons.add),
                onTap: () => showCreateAccountant(context),
              ),
            ),
          ],

          header('Nghiệp vụ'),
          tile(
            Icons.fact_check_outlined,
            'Nghiệp vụ bổ sung',
            isAdmin
                ? 'Chương trình đào tạo, sửa điểm và xét tốt nghiệp'
                : 'Hoàn tiền học phí và đối soát tài chính',
            BusinessScreen(role: isAdmin ? 'Admin' : 'Accountant'),
          ),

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
