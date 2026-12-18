import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';
import '../../widgets/report_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.loader, this.saveExcel});

  final Future<DashboardData> Function()? loader;
  final ReportExcelSaver? saveExcel;

  @override
  Widget build(BuildContext context) {
    return AsyncBody<DashboardData>(
      load: loader ?? SchoolApi.instance.dashboard,
      builder: (context, d, reload) => ReportSheet(
        title: 'Tổng quan hệ thống',
        scope: 'Toàn hệ thống đào tạo',
        filePrefix: 'TongQuan',
        generatedAt: d.generatedAt,
        reload: reload,
        saveExcel: saveExcel,
        note: 'Khoản phí chưa Paid có thể bao gồm khoản đã hủy. '
            'Xem mục Báo cáo để tra cứu học phí theo học kỳ.',
        rows: [
          ReportRow('Sinh viên', 'Tổng sinh viên', d.totalStudents, 'người'),
          ReportRow('Sinh viên', 'Đang học', d.studyingStudents, 'người'),
          ReportRow('Sinh viên', 'Bảo lưu', d.onLeaveStudents, 'người'),
          ReportRow('Sinh viên', 'Đình chỉ', d.suspendedStudents, 'người'),
          ReportRow('Sinh viên', 'Thôi học', d.droppedOutStudents, 'người'),
          ReportRow('Sinh viên', 'Đã tốt nghiệp', d.graduatedStudents, 'người'),
          ReportRow('Giảng viên', 'Tổng giảng viên', d.totalTeachers, 'người'),
          ReportRow('Lớp học phần', 'Tổng lớp học phần', d.totalClasses, 'lớp'),
          ReportRow('Lớp học phần', 'Dự kiến', d.plannedClasses, 'lớp'),
          ReportRow('Lớp học phần', 'Giai đoạn đăng ký / thanh toán', d.registrationClasses, 'lớp'),
          ReportRow('Lớp học phần', 'Đã xác nhận', d.confirmedClasses, 'lớp'),
          ReportRow('Lớp học phần', 'Đang học', d.inProgressClasses, 'lớp'),
          ReportRow('Lớp học phần', 'Đã hoàn thành', d.completedClasses, 'lớp'),
          ReportRow('Lớp học phần', 'Đã hủy', d.cancelledClasses, 'lớp'),
          ReportRow('Học kỳ', 'Tổng học kỳ', d.totalSessions, 'học kỳ'),
          ReportRow('Học kỳ', 'Đang hoạt động', d.activeSessions, 'học kỳ'),
          ReportRow('Học kỳ', 'Đã hoàn thành', d.completedSessions, 'học kỳ'),
          ReportRow('Học phí', 'Tổng số khoản phí', d.totalFees, 'khoản'),
          ReportRow('Học phí', 'Đã thanh toán', d.paidFees, 'khoản'),
          ReportRow('Học phí', 'Chưa có trạng thái Paid', d.unpaidFees, 'khoản'),
          ReportRow('Học phí', 'Tổng số tiền theo hệ thống', d.expectedAmount, 'VNĐ'),
          ReportRow('Học phí', 'Số tiền đã thanh toán', d.paidAmount, 'VNĐ'),
          ReportRow('Học phí', 'Tiền đang giữ', d.heldAmount, 'VNĐ'),
          ReportRow('Học phí', 'Tiền đã chuyển', d.transferredAmount, 'VNĐ'),
          ReportRow('Học phí', 'Tỷ lệ thanh toán học phí',
            d.expectedAmount > 0 ? d.paidAmount / d.expectedAmount * 100 : null, '%'),
        ],
      ),
    );
  }
}
