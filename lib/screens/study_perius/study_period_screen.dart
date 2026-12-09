import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/study_period/study_period.dart';
import 'package:school_ma/viewmodels/study_period/study_period_cubit.dart';
import 'package:school_ma/viewmodels/study_period/study_period_state.dart';

class StudyPeriodScreen extends StatefulWidget {
  const StudyPeriodScreen({super.key});

  @override
  State<StudyPeriodScreen> createState() => _StudyPeriodScreenState();
}

class _StudyPeriodScreenState extends State<StudyPeriodScreen> {
  final _backgroundColor = const Color(0xFFF5F7FB);
  final _primaryColor = const Color(0xFF315D96);
  final _textColor = const Color(0xFF172B4D);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<StudyPeriodCubit>().loadPeriods();
      }
    });
  }

  Future<void> _showPeriodDialog({StudyPeriod? period}) async {
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: period?.name ?? '');

    final numberController = TextEditingController(
      text: period?.periodNumber.toString() ?? '',
    );

    final startController = TextEditingController(
      text: period == null ? '' : _formatTime(period.startTime),
    );

    final endController = TextEditingController(
      text: period == null ? '' : _formatTime(period.endTime),
    );

    bool isActive = period?.isActive ?? true;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                period == null ? 'Thêm tiết học' : 'Cập nhật tiết học',
                style: TextStyle(
                  color: _textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 420,
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Tên tiết học',
                            hintText: 'Ví dụ: Tiết 1',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.book_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập tên tiết học.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: numberController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Số thứ tự tiết',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.format_list_numbered),
                          ),
                          validator: (value) {
                            final number = int.tryParse(value?.trim() ?? '');

                            if (number == null || number <= 0) {
                              return 'Số tiết phải lớn hơn 0.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: startController,
                          decoration: const InputDecoration(
                            labelText: 'Giờ bắt đầu',
                            hintText: '07:00',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.access_time),
                          ),
                          validator: _validateTime,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: endController,
                          decoration: const InputDecoration(
                            labelText: 'Giờ kết thúc',
                            hintText: '07:45',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.access_time_filled),
                          ),
                          validator: _validateTime,
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeColor: _primaryColor,
                          title: const Text('Đang hoạt động'),
                          value: isActive,
                          onChanged: (value) {
                            setDialogState(() {
                              isActive = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _primaryColor),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          final start = _normalizeTime(startController.text);
                          final end = _normalizeTime(endController.text);

                          if (_toMinutes(end) <= _toMinutes(start)) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Giờ kết thúc phải sau giờ bắt đầu.',
                                ),
                              ),
                            );
                            return;
                          }

                          final model = StudyPeriod(
                            id: period?.id ?? 0,
                            name: nameController.text.trim(),
                            periodNumber: int.parse(
                              numberController.text.trim(),
                            ),
                            startTime: start,
                            endTime: end,
                            isActive: isActive,
                          );

                          setDialogState(() {
                            isSaving = true;
                          });

                          final cubit = this.context.read<StudyPeriodCubit>();

                          final success = period == null
                              ? await cubit.createPeriod(model)
                              : await cubit.updatePeriod(model);

                          if (!dialogContext.mounted) return;

                          if (success) {
                            Navigator.pop(dialogContext);
                          } else {
                            setDialogState(() {
                              isSaving = false;
                            });
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Lưu'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    numberController.dispose();
    startController.dispose();
    endController.dispose();
  }

  Future<void> _confirmDelete(StudyPeriod period) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Xóa tiết học?'),
          content: Text('Bạn có chắc muốn xóa "${period.name}" không?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await context.read<StudyPeriodCubit>().deletePeriod(period.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StudyPeriodCubit, StudyPeriodState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.message!)));
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: _backgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            title: Text(
              'Quản lý tiết học',
              style: TextStyle(
                color: _textColor,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Tải lại',
                onPressed: () {
                  context.read<StudyPeriodCubit>().loadPeriods();
                },
                icon: Icon(Icons.refresh, color: _primaryColor),
              ),
              const SizedBox(width: 12),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: _primaryColor,
            foregroundColor: Colors.white,
            onPressed: state.status == StudyPeriodStatus.submitting
                ? null
                : () => _showPeriodDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Thêm tiết'),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(state.periods.length),
                const SizedBox(height: 20),
                Expanded(child: _buildContent(state)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(int total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.access_time, color: _primaryColor, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Danh sách tiết học',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Quản lý thời gian bắt đầu và kết thúc của từng tiết.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              Text(
                '$total',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
              Text(
                'Tổng tiết',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent(StudyPeriodState state) {
    if (state.status == StudyPeriodStatus.loading && state.periods.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == StudyPeriodStatus.failure && state.periods.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 45),
            const SizedBox(height: 12),
            Text(state.message ?? 'Có lỗi xảy ra.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                context.read<StudyPeriodCubit>().loadPeriods();
              },
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    if (state.periods.isEmpty) {
      return const Center(child: Text('Chưa có tiết học nào.'));
    }

    return ListView.builder(
      itemCount: state.periods.length,
      itemBuilder: (context, index) {
        final period = state.periods[index];

        return Card(
          elevation: 1,
          color: Colors.white,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: _primaryColor.withOpacity(0.1),
              child: Text(
                '${period.periodNumber}',
                style: TextStyle(
                  color: _primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              period.name,
              style: TextStyle(color: _textColor, fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _infoItem(Icons.login, _formatTime(period.startTime)),
                  _infoItem(Icons.logout, _formatTime(period.endTime)),
                  _infoItem(
                    period.isActive
                        ? Icons.check_circle_outline
                        : Icons.pause_circle_outline,
                    period.isActive ? 'Đang hoạt động' : 'Đã tắt',
                    color: period.isActive ? Colors.green : Colors.grey,
                  ),
                ],
              ),
            ),
            trailing: PopupMenuButton<String>(
              enabled: state.status != StudyPeriodStatus.submitting,
              onSelected: (value) {
                if (value == 'edit') {
                  _showPeriodDialog(period: period);
                } else if (value == 'delete') {
                  _confirmDelete(period);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoItem(IconData icon, String text, {Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color ?? Colors.grey),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(fontSize: 12, color: color ?? Colors.grey.shade700),
        ),
      ],
    );
  }

  String? _validateTime(String? value) {
    if (value == null ||
        !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(value.trim())) {
      return 'Nhập giờ theo định dạng HH:mm, ví dụ 07:45.';
    }

    return null;
  }

  String _normalizeTime(String value) {
    return '${value.trim()}:00';
  }

  String _formatTime(String value) {
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  int _toMinutes(String value) {
    final parts = value.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}
