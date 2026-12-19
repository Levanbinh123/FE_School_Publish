import 'package:flutter/material.dart';

import 'business/grade_corrections_screen.dart';
import 'business/graduation_policy_screen.dart';
import 'business/graduation_review_screen.dart';
import 'business/refunds_screen.dart';
import 'curriculum_screen.dart';
import 'prerequisite_screen.dart';
import 'reconciliation_screen.dart';

/// Entry point only; each operation has an independent screen and loading state.
class BusinessScreen extends StatelessWidget {
  final String role;
  const BusinessScreen({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    Widget item(
      IconData icon,
      String title,
      String subtitle,
      Widget page,
    ) => Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      ),
    );
    Widget section(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Nghiệp vụ bổ sung')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (role == 'Admin') ...[
            section('Quản lý đào tạo'),
            item(
              Icons.settings_outlined,
              'Chính sách tốt nghiệp',
              'GPA tối thiểu và phân loại môn của ngành',
              const GraduationPolicyScreen(),
            ),
            item(
              Icons.menu_book_outlined,
              'Chương trình đào tạo',
              'Tạo phiên bản, công bố và gán sinh viên',
              const CurriculumScreen(),
            ),
            item(
              Icons.account_tree_outlined,
              'Môn học tiên quyết',
              'Thiết lập điều kiện đăng ký học phần',
              const PrerequisiteScreen(),
            ),
            section('Kết quả học tập'),
            item(
              Icons.fact_check_outlined,
              'Yêu cầu sửa điểm',
              'Duyệt yêu cầu và xem lịch sử',
              const GradeCorrectionsScreen(isAdmin: true),
            ),
            item(
              Icons.school_outlined,
              'Xét tốt nghiệp',
              'Kiểm tra điều kiện và phê duyệt',
              const GraduationReviewScreen(),
            ),
            section('Tài chính'),
            item(
              Icons.receipt_long_outlined,
              'Hoàn tiền học phí',
              'Ghi nhận hoàn tiền thực tế và xem lịch sử',
              const RefundsScreen(),
            ),
            item(
              Icons.balance_outlined,
              'Đối soát tài chính',
              'Kiểm tra giao dịch nội bộ theo học kỳ',
              const ReconciliationScreen(),
            ),
          ] else if (role == 'Teacher') ...[
            section('Kết quả học tập'),
            item(
              Icons.history,
              'Lịch sử yêu cầu sửa điểm',
              'Gửi yêu cầu mới từ bảng điểm lớp học phần',
              const GradeCorrectionsScreen(isAdmin: false),
            ),
          ] else
            const Text('Vai trò không được cấp quyền sử dụng mục này.'),
        ],
      ),
    );
  }
}
