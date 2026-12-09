import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/data/repositories/class_repository.dart';
import 'package:school_ma/data/services/class_service.dart';

import 'package:school_ma/screens/class/class_form_dialog.dart';
import 'package:school_ma/screens/class/class_header.dart';
import 'package:school_ma/screens/class/class_list.dart';
import 'package:school_ma/screens/class/class_search_bar.dart';

import 'package:school_ma/viewmodels/class/class_cubit.dart';
import 'package:school_ma/viewmodels/class/class_state.dart';

class ClassScreen extends StatelessWidget {
  const ClassScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ClassCubit(
        classRepository: ClassRepository(classService: ClassService()),
      )..getClasses(),
      child: const _ClassScreenView(),
    );
  }
}

class _ClassScreenView extends StatefulWidget {
  const _ClassScreenView();

  @override
  State<_ClassScreenView> createState() => _ClassScreenViewState();
}

class _ClassScreenViewState extends State<_ClassScreenView> {
  String _searchQuery = '';

  Future<void> _showClassForm({int? classId}) async {
    final cubit = context.read<ClassCubit>();
    final currentState = cubit.state;

    ClassModel? selectedClass;

    if (classId != null) {
      for (final item in currentState.classes) {
        if (item.id == classId) {
          selectedClass = item;
          break;
        }
      }
    }

    if (classId != null && selectedClass == null) return;

    await showDialog<bool>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: ClassFormDialog(classItem: selectedClass),
      ),
    );
  }

  Future<void> _confirmDelete(int id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Xóa lớp học'),
          content: Text('Bạn có chắc muốn xóa lớp "$name" không?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final success = await context.read<ClassCubit>().deleteClass(id);

    if (!mounted) return;

    if (!success) {
      final message = context.read<ClassCubit>().state.errorMessage;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message.isEmpty ? 'Không thể xóa lớp học.' : message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Xóa lớp học thành công.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: BlocBuilder<ClassCubit, ClassState>(
          builder: (context, state) {
            final query = _searchQuery.trim().toLowerCase();

            final filteredClasses = state.classes.where((item) {
              return item.name.toLowerCase().contains(query);
            }).toList();

            return LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 650;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(isMobile ? 16 : 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // =========================
                          // PAGE HEADER
                          // =========================
                          _buildPageHeader(context, isMobile),

                          const SizedBox(height: 28),

                          // =========================
                          // STATISTICS
                          // =========================
                          _buildStatistics(
                            total: state.classes.length,
                            isMobile: isMobile,
                          ),

                          const SizedBox(height: 28),

                          // =========================
                          // CLASS MANAGEMENT
                          // =========================
                          Container(
                            padding: EdgeInsets.all(isMobile ? 14 : 22),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.035),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildListHeader(isMobile),

                                const SizedBox(height: 18),

                                ClassSearchBar(
                                  onChanged: (value) {
                                    setState(() {
                                      _searchQuery = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 20),

                                _buildContent(context, state, filteredClasses),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  // =====================================================
  // PAGE HEADER
  // =====================================================

  Widget _buildPageHeader(BuildContext context, bool isMobile) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quản lý lớp học',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172B4D),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Quản lý thông tin và danh sách các lớp học.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),

        const SizedBox(width: 10),

        IconButton(
          tooltip: 'Tải lại danh sách',
          onPressed: () {
            context.read<ClassCubit>().getClasses();
          },
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF315D96),
            padding: const EdgeInsets.all(13),
          ),
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  // =====================================================
  // STATISTICS
  // =====================================================

  Widget _buildStatistics({required int total, required bool isMobile}) {
    return Row(
      children: [
        Expanded(
          child: _StatisticCard(
            title: 'Tổng số lớp học',
            value: total.toString(),
            icon: Icons.groups_outlined,
            iconColor: const Color(0xFF315D96),
            iconBackground: const Color(0xFFE8F0FE),
          ),
        ),
        if (!isMobile) ...[
          const SizedBox(width: 16),
          const Expanded(
            child: _StatisticCard(
              title: 'Quản lý',
              value: 'Lớp học',
              icon: Icons.school_outlined,
              iconColor: Color(0xFF16866A),
              iconBackground: Color(0xFFE3F5EF),
            ),
          ),
        ],
      ],
    );
  }

  // =====================================================
  // LIST HEADER
  // =====================================================

  Widget _buildListHeader(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Danh sách lớp học',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172B4D),
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Thêm, chỉnh sửa và quản lý lớp học',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        ClassHeader(onAdd: () => _showClassForm()),
      ],
    );
  }

  // =====================================================
  // CONTENT
  // =====================================================

  Widget _buildContent(
    BuildContext context,
    ClassState state,
    List<ClassModel> filteredClasses,
  ) {
    if (state.status == ClassStatus.loading) {
      return const Padding(
        padding: EdgeInsets.all(50),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.status == ClassStatus.failure) {
      return _buildError(context, state.errorMessage);
    }

    if (filteredClasses.isEmpty) {
      return _buildEmpty();
    }

    return ClassList(
      classes: filteredClasses,
      onEdit: (item) {
        _showClassForm(classId: item.id);
      },
      onDelete: (item) {
        _confirmDelete(item.id, item.name);
      },
    );
  }

  // =====================================================
  // ERROR
  // =====================================================

  Widget _buildError(BuildContext context, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 12),
          Text(
            message.isEmpty ? 'Không thể tải danh sách lớp học.' : message,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              context.read<ClassCubit>().getClasses();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // EMPTY
  // =====================================================

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          Icon(Icons.school_outlined, size: 55, color: Colors.grey.shade400),
          const SizedBox(height: 14),
          Text(
            _searchQuery.isNotEmpty
                ? 'Không tìm thấy lớp học phù hợp.'
                : 'Chưa có lớp học nào.',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// STATISTIC CARD
// =====================================================

class _StatisticCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  const _StatisticCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172B4D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
