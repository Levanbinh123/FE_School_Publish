import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

enum _FeeFilter { all, unpaid, paid }

class FeesScreen extends StatefulWidget {
  const FeesScreen({super.key});

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  _FeeFilter _filter = _FeeFilter.all;
  final _query = TextEditingController();

  Timer? _timer;
  int? _waiting;
  bool _elapsed = false;

  @override
  void initState() {
    super.initState();
    final q = Uri.base.queryParameters;
    if (q['gatewayResult'] != 'success' || q['status'] == 'success') return;
    final id = int.tryParse(q['feeId'] ?? '');
    if (id == null || !(q['invoice'] ?? '').startsWith('SPF${id}_')) return;
    _waiting = id;
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (!mounted || _waiting == null) {
        timer.cancel();
        return;
      }
      setState(() {
        _reloadTick++;
        if (timer.tick >= 12) {
          _elapsed = true;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _query.dispose();
    super.dispose();
  }

  bool _openingPayment = false;
  bool _proofBusy = false;
  int _reloadTick = 0;

  static const Color primary = Color(0xFF333333);
  static const Color background = Color(0xFFF8F8F8);
  static const Color muted = Color(0xFF696969);
  static const Color border = Color(0xFFE9E9E9);
  static const Color success = Color(0xFF26845B);
  static const Color danger = Color(0xFFD65353);

  Future<List<FeeItem>> _load() async {
    final list = await SchoolApi.instance.myFees();

    if (mounted && _waiting != null &&
        !list.any((f) => f.id == _waiting && f.isOutstanding)) {
      _timer?.cancel();
      _waiting = null;
    }
    list.sort((a, b) {
      if (a.isPaid != b.isPaid) {
        return a.isPaid ? 1 : -1;
      }
      return a.dueDate.compareTo(b.dueDate);
    });

    return list;
  }

  Future<void> _pay(
    BuildContext context,
    FeeItem fee,
    Future<String> Function(int) createUrl,
    String methodName,
  ) async {
    if (_openingPayment) return;

    setState(() => _openingPayment = true);

    try {
      final url = await createUrl(fee.id);

      if (!context.mounted) return;
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        throw ApiException('Địa chỉ thanh toán không hợp lệ.');
      }
      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: kIsWeb ? '_self' : null,
      );

      if (!context.mounted) return;

      if (ok) {
        showSnack(
          context,
          'Đã mở trang $methodName. Sau khi thanh toán, quay lại ứng dụng để cập nhật học phí.',
        );
      } else {
        showSnack(context, 'Không mở được trang thanh toán.', error: true);
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        showSnack(context, e.message, error: true);
      }
    } catch (_) {
      if (context.mounted) {
        showSnack(
          context,
          'Không thể khởi tạo thanh toán. Vui lòng thử lại.',
          error: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _openingPayment = false);
      }
    }
  }

  Future<void> _choosePayment(BuildContext context, FeeItem fee) async {
    if (_openingPayment) return;

    final method = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final cs = Theme.of(sheetContext).colorScheme;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chọn cách thanh toán',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  '${fee.subjectName} · #${fee.id}',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  '${fee.termAndYear} · ${fee.attemptLabel}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  fmtMoney(fee.totalAmount),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 18),
                _paymentOption(
                  context: sheetContext,
                  icon: Icons.account_balance,
                  title: 'VNPay',
                  subtitle: 'Thanh toán qua cổng VNPay',
                  value: 'vnpay',
                ),
                const SizedBox(height: 10),
                _paymentOption(
                  context: sheetContext,
                  icon: Icons.qr_code_2,
                  title: 'SePay',
                  subtitle: 'Thanh toán bằng QR / ngân hàng',
                  value: 'sepay',
                ),
              ],
            ),
          ),
        );
      },
    );

    if (method == null || !context.mounted || !mounted) return;

    if (method == 'vnpay') {
      await _pay(context, fee, SchoolApi.instance.createVnPayUrl, 'VNPay');
    } else if (method == 'sepay') {
      await _pay(context, fee, SchoolApi.instance.createSePayUrl, 'SePay');
    }
  }

  Widget _paymentOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required String value,
  }) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => Navigator.pop(context, value),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Icon(icon, color: primary, size: 27),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: muted),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        title: const Text(
          'Học phí của tôi',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _proofBusy ? null : () => setState(() => _reloadTick++),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: AsyncBody<List<FeeItem>>(
        key: ValueKey(_reloadTick),
        load: _load,
        builder: (context, fees, reload) {
          final total = fees
              .where((f) => f.isReceivable)
              .fold<double>(0, (sum, fee) => sum + fee.totalAmount);

          final paidFees = fees
              .where((f) => f.isReceivable && f.isPaid)
              .toList();
          final unpaidFees = fees.where((f) => f.isOutstanding).toList();

          final paid = paidFees.fold<double>(
            0,
            (sum, fee) => sum + fee.totalAmount,
          );

          final unpaid = unpaidFees.fold<double>(
            0,
            (sum, fee) => sum + fee.totalAmount,
          );

          final progress = total <= 0 ? 0.0 : (paid / total).clamp(0.0, 1.0);

          final query = _query.text.trim().toLowerCase();
          final filtered = fees.where((fee) {
            final matchesFilter = switch (_filter) {
              _FeeFilter.all => true,
              _FeeFilter.paid => fee.isReceivable && fee.isPaid,
              _FeeFilter.unpaid => fee.isOutstanding,
            };

            final matchesSearch =
                '${fee.subjectName} ${fee.termAndYear} ${fee.attemptLabel} #${fee.id}'
                    .toLowerCase()
                    .contains(query);

            return matchesFilter && matchesSearch;
          }).toList();

          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                if (_waiting != null)
                  Card(child: ListTile(
                    leading: const Icon(Icons.schedule),
                    title: Text(_elapsed ? 'Chưa xác nhận được học phí #$_waiting'
                        : 'Đang xác nhận học phí #$_waiting'),
                    subtitle: Text(_elapsed
                        ? 'Nếu đã chuyển tiền, đừng trả lại lần nữa. Hãy làm mới hoặc gửi mã đơn cho quản trị viên.'
                        : 'Trang tự cập nhật mỗi 10 giây. Nếu đã chuyển tiền, vui lòng không thanh toán lại.'),
                  )),
                _buildOverview(
                  total: total,
                  paid: paid,
                  unpaid: unpaid,
                  progress: progress,
                  paidCount: paidFees.length,
                  unpaidCount: unpaidFees.length,
                ),

                const SizedBox(height: 24),

                const Text(
                  'Các khoản học phí',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F1F1F),
                  ),
                ),

                const SizedBox(height: 12),

                _buildSearch(),

                const SizedBox(height: 12),

                _buildFilters(
                  all: fees.length,
                  paid: paidFees.length,
                  unpaid: unpaidFees.length,
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    const Spacer(),
                    Text(
                      '${filtered.length} khoản học phí',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                if (filtered.isEmpty)
                  _buildEmpty()
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 900) {
                        return _buildFeeTable(filtered, reload);
                      }
                      return Column(
                        children: [
                          for (final fee in filtered)
                            _buildFeeCard(context, fee, reload),
                        ],
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ======================== OVERVIEW ========================

  Widget _buildOverview({
    required double total,
    required double paid,
    required double unpaid,
    required double progress,
    required int paidCount,
    required int unpaidCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CÒN PHẢI THANH TOÁN',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            fmtMoney(unpaid),
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: danger,
            ),
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              _overviewNumber('Tổng học phí', fmtMoney(total)),
              const Spacer(),
              _overviewNumber(
                'Đã đóng',
                fmtMoney(paid),
                color: success,
                alignEnd: true,
              ),
            ],
          ),

          const SizedBox(height: 14),

          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: const Color(0xFFF0F0F0),
              valueColor: const AlwaysStoppedAnimation<Color>(success),
            ),
          ),

          const SizedBox(height: 8),

          Wrap(
            spacing: 14,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'Đã thanh toán ${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 11, color: muted),
              ),
              Text(
                '$paidCount/${paidCount + unpaidCount} khoản đã đóng',
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 13),

          Row(
            children: [
              const Icon(Icons.info_outline, size: 17, color: muted),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  unpaidCount == 0
                      ? 'Bạn đã hoàn thành các khoản học phí.'
                      : 'Bạn còn $unpaidCount khoản chưa thanh toán.',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewNumber(
    String title,
    String value, {
    Color color = const Color(0xFF1F1F1F),
    bool alignEnd = false,
  }) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: muted, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ======================== SEARCH ========================

  Widget _buildSearch() {
    return TextField(
      controller: _query,
      decoration: InputDecoration(
        hintText: 'Tìm môn, học kỳ, hình thức học...',
        hintStyle: const TextStyle(fontSize: 13),
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _query.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(_query.clear);
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary),
        ),
      ),
      onChanged: (value) {
        setState(() {});
      },
    );
  }

  // ======================== FILTERS ========================

  Widget _buildFilters({
    required int all,
    required int paid,
    required int unpaid,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _filterChip('Tất cả', all, _FeeFilter.all),
          const SizedBox(width: 8),
          _filterChip('Chưa đóng', unpaid, _FeeFilter.unpaid),
          const SizedBox(width: 8),
          _filterChip('Đã đóng', paid, _FeeFilter.paid),
        ],
      ),
    );
  }

  Widget _filterChip(String label, int count, _FeeFilter filter) {
    final selected = _filter == filter;

    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      label: Text('$label ($count)'),
      selectedColor: const Color(0xFFEDEDED),
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? primary : border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        color: selected ? primary : muted,
      ),
      onSelected: (_) {
        setState(() => _filter = filter);
      },
    );
  }

  // ======================== FEE CARD ========================

  Future<void> _uploadProof(FeeItem fee, Future<void> Function() reload) async {
    if (_proofBusy || !fee.canUploadStudentEvidence) return;
    setState(() => _proofBusy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['png', 'jpg', 'jpeg', 'pdf'],
        withData: true,
      );
      if (!mounted || result == null) return;
      final file = result.files.single;
      if (file.bytes == null ||
          file.size <= 0 ||
          file.size > 2 * 1024 * 1024 ||
          ![
            'png',
            'jpg',
            'jpeg',
            'pdf',
          ].contains(file.extension?.toLowerCase())) {
        showSnack(
          context,
          'Chọn ảnh PNG, JPG hoặc PDF tối đa 2 MB.',
          error: true,
        );
        return;
      }
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            fee.studentEvidence == null
                ? 'Nộp minh chứng thanh toán'
                : 'Thay minh chứng',
          ),
          content: Text(
            """${fee.subjectName} · #${fee.id} · ${fmtMoney(fee.totalAmount)}
${fee.termAndYear} · ${fee.attemptLabel}
Tệp: ${file.name}

Minh chứng chỉ hỗ trợ kiểm tra, không tự xác nhận đã thanh toán. Chỉ gửi thông tin giao dịch liên quan; che số dư và thông tin không cần thiết.""",
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Gửi minh chứng'),
            ),
          ],
        ),
      );
      if (!mounted || confirm != true) return;
      await SchoolApi.instance.uploadStudentPaymentEvidence(
        fee.id,
        file.bytes!,
        file.name,
      );
      if (mounted) {
        showSnack(
          context,
          'Đã nộp minh chứng. Trạng thái thanh toán không thay đổi.',
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) {
        try {
          await reload();
        } catch (_) {}
        if (mounted) setState(() => _proofBusy = false);
      }
    }
  }

  Future<void> _downloadProof(FeeItem fee) async {
    final proof = fee.studentEvidence;
    if (_proofBusy || proof == null) return;
    setState(() => _proofBusy = true);
    try {
      final bytes = await SchoolApi.instance.downloadStudentPaymentEvidence(
        fee.id,
      );
      final dot = proof.fileName.lastIndexOf('.');
      await FileSaver.instance.saveFile(
        name: dot > 0 ? proof.fileName.substring(0, dot) : proof.fileName,
        fileExtension: dot > 0 ? proof.fileName.substring(dot + 1) : 'bin',
        bytes: bytes,
        mimeType: MimeType.other,
      );
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _proofBusy = false);
    }
  }

  Widget _proofPanel(FeeItem fee, Future<void> Function() reload) {
    final proof = fee.studentEvidence;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 24),
        Row(
          children: [
            const Icon(Icons.receipt_long_outlined, size: 18),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Minh chứng thanh toán',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              proof == null ? 'Chưa nộp' : 'Đã nộp',
              style: TextStyle(color: proof == null ? muted : success),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (proof != null)
          Text(
            '${proof.fileName} • ${proof.uploadedAt == null ? "—" : fmtDateTime(proof.uploadedAt!)}',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        if (fee.canUploadStudentEvidence)
          Text(
            fee.isPaid
                ? 'Không bắt buộc khi đã thanh toán thành công.'
                : 'Đã chuyển tiền nhưng chưa cập nhật? Gửi minh chứng để Admin kiểm tra; không thanh toán lại khi chưa kiểm tra.',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        Wrap(
          spacing: 8,
          children: [
            if (fee.canUploadStudentEvidence)
              OutlinedButton.icon(
                onPressed: _proofBusy ? null : () => _uploadProof(fee, reload),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(proof == null ? 'Nộp minh chứng' : 'Thay tệp'),
              ),
            if (proof != null)
              TextButton.icon(
                onPressed: _proofBusy ? null : () => _downloadProof(fee),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Tải xuống'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _payButton(FeeItem fee) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: primary,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    onPressed: _openingPayment || fee.id == _waiting ? null : () => _choosePayment(context, fee),
    icon: _openingPayment
        ? const SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : const Icon(Icons.payment, size: 16),
    label: const Text('Thanh toán', style: TextStyle(fontSize: 12)),
  );

  Widget _buildFeeTable(List<FeeItem> fees, Future<void> Function() reload) {
    Widget cell(String title, [String? detail]) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        if (detail != null) ...[
          const SizedBox(height: 4),
          Text(detail, style: const TextStyle(fontSize: 12, color: muted)),
        ],
      ],
    );
    Widget line(
      Widget subject,
      Widget term,
      Widget kind,
      Widget amount,
      Widget status,
      Widget action,
    ) => Row(
      children: [
        Expanded(flex: 24, child: subject),
        const SizedBox(width: 10),
        Expanded(flex: 17, child: term),
        const SizedBox(width: 10),
        Expanded(flex: 16, child: kind),
        const SizedBox(width: 10),
        Expanded(flex: 22, child: amount),
        const SizedBox(width: 10),
        Expanded(flex: 21, child: status),
        SizedBox(
          width: 145,
          child: Align(alignment: Alignment.centerRight, child: action),
        ),
      ],
    );

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: const Color(0xFFEEEEEE),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: line(
              cell('Môn học'),
              cell('Học kỳ'),
              cell('Hình thức'),
              cell('Học phí'),
              cell('Trạng thái'),
              cell('Thao tác'),
            ),
          ),
          for (final fee in fees) ...[
            const Divider(height: 1),
            Padding(
              key: ValueKey('fee-${fee.id}'),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(
                    cell(
                      fee.subjectName,
                      '#${fee.id} · ${fee.credits} tín chỉ',
                    ),
                    cell(
                      fee.termLabel,
                      fee.academicYear?.isEmpty == true ||
                              fee.termLabel.contains(fee.academicYear ?? '')
                          ? null
                          : fee.academicYear,
                    ),
                    cell(fee.attemptLabel),
                    cell(
                      fmtMoney(fee.totalAmount),
                      '${fmtMoney(fee.pricePerCredit)} / tín chỉ',
                    ),
                    cell(
                      fee.statusLabel,
                      fee.isPaid
                          ? [
                              if (fee.paidAt != null) fmtDateTime(fee.paidAt!),
                              if (fee.paymentMethod != null) fee.paymentMethod!,
                            ].join(' · ')
                          : fee.isOutstanding
                          ? 'Hạn ${fmtDate(fee.dueDate)}'
                          : null,
                    ),
                    fee.canPay
                        ? _payButton(fee)
                        : fee.isPaid
                        ? const Icon(Icons.verified, color: success, size: 22)
                        : const Text('—'),
                  ),
                  if (fee.canUploadStudentEvidence ||
                      fee.studentEvidence != null)
                    _proofPanel(fee, reload),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFeeCard(
    BuildContext context,
    FeeItem fee,
    Future<void> Function() reload,
  ) {
    final paid = fee.isPaid;
    final color = paid ? success : danger;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  fee.subjectName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      paid ? Icons.check_circle : Icons.schedule,
                      size: 13,
                      color: color,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      fee.statusLabel,
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          Text(
            '${fee.termAndYear} · ${fee.attemptLabel}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            'Khoản thu #${fee.id}',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _infoTag(Icons.school_outlined, '${fee.credits} tín chỉ'),
              const SizedBox(width: 14),
              Expanded(
                child: _infoTag(Icons.event_outlined, fmtDate(fee.dueDate)),
              ),
            ],
          ),

          const SizedBox(height: 13),

          const Divider(height: 1),
          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Số tiền',
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      fmtMoney(fee.totalAmount),
                      style: const TextStyle(
                        color: Color(0xFF1F1F1F),
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${fmtMoney(fee.pricePerCredit)} / tín chỉ',
                      style: const TextStyle(color: muted, fontSize: 10),
                    ),
                    if (paid && fee.paidAt != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Đã thanh toán ${fmtDateTime(fee.paidAt!)}',
                        style: const TextStyle(color: success, fontSize: 10),
                      ),
                    ],
                    if (paid && fee.paymentMethod != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Phương thức: ${fee.paymentMethod}',
                        style: const TextStyle(color: muted, fontSize: 10),
                      ),
                    ],
                  ],
                ),
              ),

              if (fee.canPay)
                _payButton(fee)
              else if (paid)
                const Icon(Icons.verified, color: success, size: 27),
            ],
          ),
          if (fee.canUploadStudentEvidence || fee.studentEvidence != null)
            _proofPanel(fee, reload),
        ],
      ),
    );
  }

  Widget _infoTag(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: muted),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(fontSize: 11, color: muted)),
      ],
    );
  }

  // ======================== EMPTY ========================

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 42, color: muted),
          SizedBox(height: 12),
          Text(
            'Không tìm thấy khoản học phí',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 5),
          Text(
            'Thử thay đổi từ khóa hoặc bộ lọc.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
