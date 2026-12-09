import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const Color primary = Color(0xFF496B8D);
  static const Color background = Color(0xFFF5F7F9);
  static const Color textColor = Color(0xFF293746);
  static const Color secondaryText = Color(0xFF7B8794);
  static const Color borderColor = Color(0xFFE7EBEF);

  @override
  Widget build(BuildContext context) {
    return AsyncBody<DashboardData>(
      load: SchoolApi.instance.dashboard,
      builder: (context, d, reload) {
        final collected = d.expectedAmount > 0
            ? (d.paidAmount / d.expectedAmount).clamp(0.0, 1.0)
            : 0.0;

        return Container(
          color: background,
          child: RefreshIndicator(
            onRefresh: reload,
            color: primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                // HEADER
                _buildHeader(reload),

                const SizedBox(height: 22),

                // TỔNG QUAN HỌC PHÍ
                _buildTuitionCard(
                  paidAmount: d.paidAmount,
                  expectedAmount: d.expectedAmount,
                  collected: collected,
                ),

                const SizedBox(height: 25),

                // HỌC PHÍ
                _buildSectionTitle(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Quản lý học phí',
                  subtitle: 'Tình hình thu và xử lý học phí',
                ),

                const SizedBox(height: 12),

                _buildStatGrid(
                  context,
                  items: [
                    _StatData(
                      title: 'Tổng khoản phí',
                      value: '${d.totalFees}',
                      icon: Icons.receipt_long_outlined,
                    ),
                    _StatData(
                      title: 'Đã thanh toán',
                      value: '${d.paidFees}',
                      icon: Icons.check_circle_outline,
                    ),
                    _StatData(
                      title: 'Chưa thanh toán',
                      value: '${d.unpaidFees}',
                      icon: Icons.pending_actions_outlined,
                    ),
                    _StatData(
                      title: 'Đang giữ',
                      value: fmtMoney(d.heldAmount),
                      icon: Icons.lock_clock_outlined,
                    ),
                    _StatData(
                      title: 'Đã chuyển',
                      value: fmtMoney(d.transferredAmount),
                      icon: Icons.send_outlined,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // SINH VIÊN VÀ GIÁO VIÊN
                _buildSectionTitle(
                  icon: Icons.groups_outlined,
                  title: 'Sinh viên và giáo viên',
                  subtitle: 'Thống kê tình trạng học tập và nhân sự',
                ),

                const SizedBox(height: 12),

                _buildStatGrid(
                  context,
                  items: [
                    _StatData(
                      title: 'Tổng sinh viên',
                      value: '${d.totalStudents}',
                      icon: Icons.groups_outlined,
                    ),
                    _StatData(
                      title: 'Đang học',
                      value: '${d.studyingStudents}',
                      icon: Icons.school_outlined,
                    ),
                    _StatData(
                      title: 'Bảo lưu',
                      value: '${d.onLeaveStudents}',
                      icon: Icons.pause_circle_outline,
                    ),
                    _StatData(
                      title: 'Đình chỉ',
                      value: '${d.suspendedStudents}',
                      icon: Icons.block_outlined,
                    ),
                    _StatData(
                      title: 'Thôi học',
                      value: '${d.droppedOutStudents}',
                      icon: Icons.logout_outlined,
                    ),
                    _StatData(
                      title: 'Đã tốt nghiệp',
                      value: '${d.graduatedStudents}',
                      icon: Icons.workspace_premium_outlined,
                    ),
                    _StatData(
                      title: 'Giáo viên',
                      value: '${d.totalTeachers}',
                      icon: Icons.person_outline,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // LỚP HỌC PHẦN
                _buildSectionTitle(
                  icon: Icons.class_outlined,
                  title: 'Lớp học phần',
                  subtitle: 'Theo dõi trạng thái các lớp học phần',
                ),

                const SizedBox(height: 12),

                _buildStatGrid(
                  context,
                  items: [
                    _StatData(
                      title: 'Tổng số lớp',
                      value: '${d.totalClasses}',
                      icon: Icons.class_outlined,
                    ),
                    _StatData(
                      title: 'Dự kiến',
                      value: '${d.plannedClasses}',
                      icon: Icons.edit_calendar_outlined,
                    ),
                    _StatData(
                      title: 'Mở đăng ký',
                      value: '${d.registrationClasses}',
                      icon: Icons.app_registration_outlined,
                    ),
                    _StatData(
                      title: 'Đã xác nhận',
                      value: '${d.confirmedClasses}',
                      icon: Icons.verified_outlined,
                    ),
                    _StatData(
                      title: 'Đang diễn ra',
                      value: '${d.inProgressClasses}',
                      icon: Icons.play_circle_outline,
                    ),
                    _StatData(
                      title: 'Đã kết thúc',
                      value: '${d.completedClasses}',
                      icon: Icons.done_all_outlined,
                    ),
                    _StatData(
                      title: 'Đã huỷ',
                      value: '${d.cancelledClasses}',
                      icon: Icons.cancel_outlined,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // HỌC KỲ
                _buildSectionTitle(
                  icon: Icons.date_range_outlined,
                  title: 'Học kỳ',
                  subtitle: 'Tình hình tổ chức các học kỳ',
                ),

                const SizedBox(height: 12),

                _buildStatGrid(
                  context,
                  items: [
                    _StatData(
                      title: 'Tổng học kỳ',
                      value: '${d.totalSessions}',
                      icon: Icons.calendar_month_outlined,
                    ),
                    _StatData(
                      title: 'Đang diễn ra',
                      value: '${d.activeSessions}',
                      icon: Icons.play_circle_outline,
                    ),
                    _StatData(
                      title: 'Đã kết thúc',
                      value: '${d.completedSessions}',
                      icon: Icons.done_all_outlined,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // THỜI GIAN CẬP NHẬT
                _buildUpdateTime(d.generatedAt),

                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(VoidCallback reload) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Tổng quan hệ thống',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Theo dõi tình hình hoạt động của nhà trường',
                style: TextStyle(fontSize: 13, color: secondaryText),
              ),
            ],
          ),
        ),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: IconButton(
            tooltip: 'Tải lại dữ liệu',
            onPressed: reload,
            icon: const Icon(Icons.refresh_rounded, color: primary),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // TUITION OVERVIEW
  // ============================================================

  Widget _buildTuitionCard({
    required double paidAmount,
    required double expectedAmount,
    required double collected,
  }) {
    final percent = (collected * 100).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF496B8D),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Tổng quan thu học phí',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$percent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 23),

          const Text(
            'Số tiền đã thu',
            style: TextStyle(color: Color(0xFFDCE5ED), fontSize: 13),
          ),

          const SizedBox(height: 6),

          Text(
            fmtMoney(paidAmount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 22),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: collected,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFDCE8F2),
              ),
            ),
          ),

          const SizedBox(height: 13),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tiến độ thu học phí',
                style: TextStyle(color: Color(0xFFDCE5ED), fontSize: 12),
              ),
              Flexible(
                child: Text(
                  'Dự kiến: ${fmtMoney(expectedAmount)}',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF0F5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: primary, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: secondaryText),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // RESPONSIVE STAT GRID
  // ============================================================

  Widget _buildStatGrid(
    BuildContext context, {
    required List<_StatData> items,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final columns = width >= 1100
            ? 4
            : width >= 650
            ? 3
            : width >= 390
            ? 2
            : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 105,
          ),
          itemBuilder: (context, index) {
            return _buildStatCard(items[index]);
          },
        );
      },
    );
  }

  // ============================================================
  // STAT CARD
  // ============================================================

  Widget _buildStatCard(_StatData item) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF2F6),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(item.icon, color: primary, size: 18),
              ),
              const Spacer(),
              const Icon(Icons.more_horiz, color: Color(0xFFB2BBC4), size: 19),
            ],
          ),

          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),

          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: secondaryText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // UPDATE TIME
  // ============================================================

  Widget _buildUpdateTime(DateTime generatedAt) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.update_outlined, size: 15, color: secondaryText),
            const SizedBox(width: 7),
            Text(
              'Cập nhật lúc ${fmtDateTime(generatedAt)}',
              style: const TextStyle(fontSize: 12, color: secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// STAT DATA
// ============================================================

class _StatData {
  final String title;
  final String value;
  final IconData icon;

  const _StatData({
    required this.title,
    required this.value,
    required this.icon,
  });
}
