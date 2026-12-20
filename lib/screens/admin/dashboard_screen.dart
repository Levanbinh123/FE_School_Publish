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
        note:
            'Tổng phải thu hợp lệ loại trừ khoản đã hủy, chờ hoàn và đã hoàn. '
            'Khoản hoàn được thống kê riêng theo giao dịch; đã đối soát là khoản Admin xác nhận chứng từ thực tế.',
        rows: [
          ReportRow(
            'Tình hình sinh viên',
            'Tổng sinh viên',
            d.totalStudents,
            'người',
          ),
          ReportRow(
            'Tình hình sinh viên',
            'Đang học',
            d.studyingStudents,
            'người',
          ),
          ReportRow(
            'Tình hình sinh viên',
            'Bảo lưu',
            d.onLeaveStudents,
            'người',
          ),
          ReportRow(
            'Tình hình sinh viên',
            'Đình chỉ',
            d.suspendedStudents,
            'người',
          ),
          ReportRow(
            'Tình hình sinh viên',
            'Thôi học',
            d.droppedOutStudents,
            'người',
          ),
          ReportRow(
            'Tình hình sinh viên',
            'Đã tốt nghiệp',
            d.graduatedStudents,
            'người',
          ),
          ReportRow(
            'Đội ngũ giảng viên',
            'Tổng giảng viên',
            d.totalTeachers,
            'người',
          ),
          ReportRow(
            'Tình hình lớp học phần',
            'Tổng lớp học phần',
            d.totalClasses,
            'lớp',
          ),
          ReportRow(
            'Tình hình lớp học phần',
            'Dự kiến',
            d.plannedClasses,
            'lớp',
          ),
          ReportRow(
            'Tình hình lớp học phần',
            'Giai đoạn đăng ký / thanh toán',
            d.registrationClasses,
            'lớp',
          ),
          ReportRow(
            'Tình hình lớp học phần',
            'Đã xác nhận',
            d.confirmedClasses,
            'lớp',
          ),
          ReportRow(
            'Tình hình lớp học phần',
            'Đang học',
            d.inProgressClasses,
            'lớp',
          ),
          ReportRow(
            'Tình hình lớp học phần',
            'Đã hoàn thành',
            d.completedClasses,
            'lớp',
          ),
          ReportRow(
            'Tình hình lớp học phần',
            'Đã hủy',
            d.cancelledClasses,
            'lớp',
          ),
          ReportRow(
            'Tình hình học kỳ',
            'Tổng học kỳ',
            d.totalSessions,
            'học kỳ',
          ),
          ReportRow(
            'Tình hình học kỳ',
            'Đang hoạt động',
            d.activeSessions,
            'học kỳ',
          ),
          ReportRow(
            'Tình hình học kỳ',
            'Đã hoàn thành',
            d.completedSessions,
            'học kỳ',
          ),
          ReportRow(
            'Trạng thái khoản phí',
            'Tổng số khoản phí',
            d.totalFees,
            'khoản',
          ),
          ReportRow(
            'Trạng thái khoản phí',
            'Đã thanh toán',
            d.paidFees,
            'khoản',
          ),
          ReportRow(
            'Trạng thái khoản phí',
            'Chưa thanh toán hợp lệ',
            d.unpaidFees,
            'khoản',
          ),
          ReportRow(
            'Tổng hợp số tiền học phí',
            'Tổng phải thu hợp lệ',
            d.expectedAmount,
            'VNĐ',
          ),
          ReportRow(
            'Tổng hợp số tiền học phí',
            'Số tiền đã thanh toán',
            d.paidAmount,
            'VNĐ',
          ),
          ReportRow(
            'Tổng hợp số tiền học phí',
            'Còn phải thu',
            d.unpaidAmount,
            'VNĐ',
          ),
          ReportRow(
            'Dòng tiền học phí',
            'Chờ đối soát',
            d.transferPendingAmount,
            'VNĐ',
          ),
          ReportRow('Hoàn tiền', 'Chờ hoàn tiền', d.refundPendingAmount, 'VNĐ'),
          ReportRow('Hoàn tiền', 'Đã hoàn tiền', d.refundedAmount, 'VNĐ'),
          ReportRow(
            'Dòng tiền học phí',
            'Đã thu, chưa đối soát (Held)',
            d.heldAmount,
            'VNĐ',
          ),
          ReportRow(
            'Dòng tiền học phí',
            'Đã đối soát',
            d.transferredAmount,
            'VNĐ',
          ),
          ReportRow(
            'Tổng hợp số tiền học phí',
            'Tỷ lệ thu học phí hợp lệ',
            d.expectedAmount > 0 ? d.paidAmount / d.expectedAmount * 100 : null,
            '%',
          ),
        ],
      ),
    );
  }
}
