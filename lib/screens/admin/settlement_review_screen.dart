import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';

import '../../core/models.dart';
import '../../core/school_api.dart';
import '../../widgets/common.dart';

/// Review payment records, inspect real external evidence, then confirm in one request.
/// Local records never claim to be a live bank statement.
class SettlementReviewScreen extends StatefulWidget {
  final int feeId;
  final Future<SettlementReviewData> Function(int)? loadReview;
  const SettlementReviewScreen({
    super.key,
    required this.feeId,
    this.loadReview,
  });

  @override
  State<SettlementReviewScreen> createState() => _SettlementReviewScreenState();
}

class _SettlementReviewScreenState extends State<SettlementReviewScreen> {
  static const maxEvidenceBytes = 2 * 1024 * 1024;
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  PlatformFile? _file;
  bool _checked = false;
  bool _busy = false;
  final Map<int, SePayVerificationItem> _providerChecks = {};
  int? _checkingPayment;
  String? _error;
  late Future<SettlementReviewData> _future;

  @override
  void initState() {
    super.initState();
    _future = (widget.loadReview ?? SchoolApi.instance.settlementReview)(
      widget.feeId,
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = (widget.loadReview ?? SchoolApi.instance.settlementReview)(
        widget.feeId,
      );
      _checked = false;
      _providerChecks.clear();
    });
  }

  double? get _actualAmount =>
      double.tryParse(_amount.text.trim().replaceAll(',', '.'));

  String? _automaticGatewayReference(SettlementReviewData data) {
    for (final t in data.transactions) {
      if (t.provider != 'SEPAY' ||
          t.status != 'Paid' ||
          t.transactionReference != data.fee.transactionId)
        continue;
      final match = _providerChecks[t.id]?.verifiedReferenceFor(data.fee);
      if (match != null) return match;
    }
    return null;
  }

  bool _ready(SettlementReviewData data) =>
      data.canConfirm &&
      !_busy &&
      _file?.bytes != null &&
      _checked &&
      (_reference.text.trim().isNotEmpty ||
          _automaticGatewayReference(data) != null) &&
      _reference.text.trim().length <= 80 &&
      _actualAmount != null &&
      _actualAmount == data.fee.totalAmount &&
      _actualAmount == data.recordedAmount;

  Future<void> _chooseFile() async {
    if (_busy) return;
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
          file.size > maxEvidenceBytes ||
          ![
            'png',
            'jpg',
            'jpeg',
            'pdf',
          ].contains(file.extension?.toLowerCase())) {
        setState(
          () => _error = 'Chọn chứng từ PNG, JPG hoặc PDF không quá 2 MB.',
        );
        return;
      }
      setState(() {
        _file = file;
        _checked = false;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Không thể chọn chứng từ: $e');
    }
  }

  Future<void> _submit(SettlementReviewData data) async {
    if (!_ready(data)) return;
    final file = _file!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SchoolApi.instance.confirmSettlement(
        widget.feeId,
        amount: _actualAmount!,
        reference: _reference.text.trim(),
        evidenceBytes: file.bytes!,
        evidenceName: file.name,
      );
      if (!mounted) return;
      _amount.clear();
      _reference.clear();
      setState(() {
        _file = null;
        _checked = false;
      });
      showSnack(context, 'Đã xác nhận đối soát và lưu chứng từ.');
      _reload();
    } catch (e) {
      if (mounted) {
        setState(() => _error = '$e');
        // Reload state after a network timeout or concurrent decision so that
        // an already-saved confirmation isn't displayed as a new operation.
        _reload();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(SettlementEvidenceItem evidence) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await SchoolApi.instance.settlementEvidence(widget.feeId);
      final dot = evidence.fileName.lastIndexOf('.');
      final ext = dot > 0
          ? evidence.fileName.substring(dot + 1).toLowerCase()
          : 'bin';
      final name = dot > 0
          ? evidence.fileName.substring(0, dot)
          : evidence.fileName;
      await FileSaver.instance.saveFile(
        name: name,
        bytes: bytes,
        fileExtension: ext,
        mimeType: MimeType.other,
      );
      if (mounted) showSnack(context, 'Đã yêu cầu tải chứng từ.');
    } catch (e) {
      if (mounted) setState(() => _error = 'Không thể tải chứng từ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadStatement(SettlementReviewData data) async {
    if (_busy || !data.canDownloadStatement) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await SchoolApi.instance.settlementStatement(widget.feeId);
      final code = data.fee.settlementCode ?? 'doi-soat-${widget.feeId}';
      await FileSaver.instance.saveFile(
        name: code,
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );
      if (mounted) showSnack(context, 'Đã yêu cầu tải phiếu đối soát PDF.');
    } catch (e) {
      if (mounted) setState(() => _error = 'Không thể tải phiếu PDF: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadStudentEvidence(
    StudentPaymentEvidenceItem proof,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await SchoolApi.instance.adminStudentPaymentEvidence(
        widget.feeId,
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifySePay(int paymentId) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _checkingPayment = paymentId;
      _providerChecks.remove(paymentId);
      _checked = false;
    });
    try {
      final result = await SchoolApi.instance.verifySePayPayment(
        widget.feeId,
        paymentId,
      );
      if (mounted) setState(() => _providerChecks[paymentId] = result);
    } catch (e) {
      if (mounted)
        showSnack(context, 'Không tra cứu được SePay: $e', error: true);
    } finally {
      if (mounted)
        setState(() {
          _checkingPayment = null;
          _busy = false;
        });
    }
  }

  Widget _studentProof(SettlementReviewData data) {
    final proof = data.fee.studentEvidence;
    return _panel('Minh chứng sinh viên', [
      if (proof == null)
        const Text(
          'Chưa nộp minh chứng. Không bắt buộc nếu cổng thanh toán đã xác nhận.',
        )
      else ...[
        const Row(
          children: [
            Icon(Icons.description_outlined),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đã nộp • Chưa xác minh tính xác thực',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        _pair('Tên tệp', proof.fileName),
        _pair(
          'Ngày nộp',
          proof.uploadedAt == null ? null : fmtDateTime(proof.uploadedAt!),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _downloadStudentEvidence(proof),
          icon: const Icon(Icons.download_outlined),
          label: const Text('Tải minh chứng sinh viên'),
        ),
        const Text(
          'Chỉ là tài liệu hỗ trợ. Không tự đánh dấu đã thanh toán hoặc đối soát.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    ]);
  }

  Widget _comparisonRow(
    String label,
    String? local,
    String? remote, {
    bool header = false,
  }) {
    final style = TextStyle(
      fontWeight: header ? FontWeight.w700 : FontWeight.normal,
      fontSize: 12,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: style)),
          const SizedBox(width: 6),
          Expanded(flex: 3, child: Text(local ?? '—', style: style)),
          const SizedBox(width: 6),
          Expanded(flex: 3, child: Text(remote ?? '—', style: style)),
        ],
      ),
    );
  }

  Widget _gatewayPanel(SettlementReviewData data, SettlementTransactionItem t) {
    final result = _providerChecks[t.id];
    final checking = _checkingPayment == t.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 20),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _verifySePay(t.id),
          icon: checking
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.compare_arrows_outlined),
          label: Text(
            checking
                ? 'Đang tra cứu...'
                : result == null
                ? 'Đối chiếu trực tiếp SePay'
                : 'Tra cứu lại SePay',
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 8),
          Text(
            result.statusLabel,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: result.fullyMatched
                  ? Colors.green.shade800
                  : Colors.orange.shade900,
            ),
          ),
          Text(result.message),
          const SizedBox(height: 6),
          Text(
            '${result.environment} • ${result.checkedAtUtc == null ? "—" : fmtDateTime(result.checkedAtUtc!.toLocal())}',
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
          const Divider(),
          _comparisonRow('', 'Nội bộ', 'SePay', header: true),
          _comparisonRow('Hóa đơn', result.localInvoice, result.remoteInvoice),
          _comparisonRow('Mã đơn', result.localOrderId, result.remoteOrderId),
          _comparisonRow(
            'Giao dịch',
            result.localTransactionReference,
            result.remoteTransactionReference,
          ),
          _comparisonRow(
            'Số tiền',
            fmtMoney(result.localAmount),
            result.remoteTransactionAmount == null
                ? (result.remoteOrderAmount == null
                      ? null
                      : fmtMoney(result.remoteOrderAmount!))
                : fmtMoney(result.remoteTransactionAmount!),
          ),
          _comparisonRow(
            'Trạng thái',
            result.localStatus,
            result.remoteOrderStatus,
          ),
          _pair('Trạng thái giao dịch SePay', result.remoteTransactionStatus),
          _pair('Thời gian giao dịch SePay', result.remoteTransactionDate),
          if (data.canConfirm &&
              result.amountMatched &&
              t.status == 'Paid' &&
              t.transactionReference == data.fee.transactionId &&
              result.remoteTransactionAmount == data.fee.totalAmount)
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _amount.text = result.remoteTransactionAmount!.toString();
                      _checked = false;
                    }),
              icon: const Icon(Icons.input),
              label: const Text('Điền số tiền đã tra cứu'),
            ),
          const Text(
            'Dữ liệu từ Cổng thanh toán SePay, không phải sao kê tài khoản ngân hàng. '
            'Chỉ xác nhận sau khi kiểm tra khoản thu thực tế.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ],
    );
  }

  Widget _panel(String title, List<Widget> children) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );

  Widget _pair(String label, String? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(color: Colors.black54)),
        ),
        Expanded(
          flex: 3,
          child: SelectableText(
            value ?? '—',
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );

  Widget _amountCard(String label, double? amount) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 6),
          Text(
            amount == null ? 'Chưa khớp' : fmtMoney(amount),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    ),
  );

  Widget _summary(SettlementReviewData data) {
    final f = data.fee;
    final matched = data.internalDifference == 0 && data.recordedAmount != null;
    return _panel('Kiểm tra số tiền', [
      Wrap(
        spacing: 10,
        runSpacing: 4,
        children: [
          Text(
            f.studentName ?? 'SV #${f.studentId}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text('• ${f.subjectName}'),
          Text('• ${f.sessionName ?? 'HK #${f.sessionId}'}'),
          Text('• ${f.methodLabel}'),
        ],
      ),
      const Divider(height: 24),
      LayoutBuilder(
        builder: (context, c) => c.maxWidth >= 470
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _amountCard('Học phí', f.totalAmount),
                  _amountCard('Khoản thu ghi nhận', data.recordedAmount),
                  _amountCard('Chênh lệch nội bộ', data.internalDifference),
                ],
              )
            : Column(
                children: [
                  _pair('Học phí', fmtMoney(f.totalAmount)),
                  _pair(
                    'Khoản thu ghi nhận',
                    data.recordedAmount == null
                        ? 'Chưa khớp'
                        : fmtMoney(data.recordedAmount!),
                  ),
                  _pair(
                    'Chênh lệch nội bộ',
                    data.internalDifference == null
                        ? '—'
                        : fmtMoney(data.internalDifference!),
                  ),
                ],
              ),
      ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            matched ? Icons.check_circle_outline : Icons.info_outline,
            size: 19,
            color: matched ? Colors.green.shade800 : Colors.orange.shade800,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              matched
                  ? 'Số tiền trong dữ liệu nội bộ khớp. Cần kiểm tra chứng từ thực tế.'
                  : 'Khoản thu chưa khớp với học phí hoặc không có giao dịch hợp lệ.',
            ),
          ),
        ],
      ),
      if (!data.canConfirm &&
          data.blockReason != null &&
          f.fundsStatus != 'Transferred') ...[
        const Divider(height: 20),
        Text(
          data.blockReason!,
          style: TextStyle(color: Colors.orange.shade900),
        ),
      ],
    ]);
  }

  String _refundActor(FeeItem fee, SettlementTransactionItem t) {
    final operation = switch (t.provider) {
      'CASH' => 'RefundCash',
      'SEPAY' => 'RefundSePay',
      'VNPAY' => 'RefundVnPay',
      _ => '',
    };
    for (final action in fee.adminActions) {
      if (action.operation == operation && action.paymentId == t.id) {
        return action.actorLabel;
      }
    }
    return 'Chưa có thông tin (dữ liệu cũ)';
  }

  Widget _transactions(
    SettlementReviewData data,
  ) => _panel('Lịch sử giao dịch (${data.transactions.length})', [
    if (data.transactions.isEmpty) const Text('Chưa có bản ghi thanh toán.'),
    for (final t in data.transactions)
      Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ExpansionTile(
          initiallyExpanded: data.transactions.length == 1,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          leading: Icon(
            t.provider == 'CASH'
                ? Icons.payments_outlined
                : Icons.receipt_long_outlined,
          ),
          title: Text('${t.providerLabel} · ${fmtMoney(t.amount)}'),
          subtitle: Text(
            '${t.statusLabel} · ${t.transactionReference ?? t.orderReference ?? 'Chưa có mã'}',
            overflow: TextOverflow.ellipsis,
          ),
          children: [
            _pair('Mã sinh viên', '#${t.studentId}'),
            _pair('Mã hóa đơn / đơn hàng', t.orderReference),
            if (t.providerOrderId != null)
              _pair('Mã đơn tại SePay', t.providerOrderId),
            _pair('Mã giao dịch / phiếu thu', t.transactionReference),
            _pair('Phương thức', t.method),
            if (t.provider == 'CASH' && t.paidAt != null)
              _pair(
                'Người ghi nhận thu',
                data.fee.latestAction('CashCollection')?.actorLabel ??
                    'Chưa có thông tin (dữ liệu cũ)',
              ),
            _pair(
              'Thời điểm tạo',
              t.createdAt == null ? null : fmtDateTime(t.createdAt!),
            ),
            _pair(
              'Ngày thanh toán',
              t.paidAt == null ? null : fmtDateTime(t.paidAt!),
            ),
            if (t.refundedAt != null)
              _pair('Ngày hoàn tiền', fmtDateTime(t.refundedAt!)),
            if (t.refundReference != null)
              _pair('Mã hoàn tiền', t.refundReference),
            if (t.refundedAt != null)
              _pair('Người xác nhận hoàn', _refundActor(data.fee, t)),
            if (t.provider == 'SEPAY') _gatewayPanel(data, t),
          ],
        ),
      ),
  ]);

  Widget _confirmation(SettlementReviewData data) {
    final f = data.fee;
    final file = _file;
    final actual = _actualAmount;
    final automaticReference = _automaticGatewayReference(data);
    final mismatch =
        actual != null &&
        (actual != f.totalAmount || actual != data.recordedAmount);
    if (data.evidence != null || f.transferredAt != null) {
      final evidence = data.evidence;
      return _panel('Hồ sơ đối soát đã lưu', [
        Row(
          children: [
            const Icon(Icons.verified_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                f.fundsLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const Divider(height: 24),
        _pair('Mã phiếu đối soát', f.settlementCode ?? 'Chưa cấp (dữ liệu cũ)'),
        if (f.settlementGatewayReference != null)
          _pair(
            'Mã giao dịch SePay đã đối chiếu',
            f.settlementGatewayReference,
          ),
        _pair('Mã chứng từ ngân hàng / phiếu thu', f.settlementReference),
        _pair(
          'Người đối soát',
          f.latestAction('Settlement')?.fullName ??
              f.latestAction('Settlement')?.actorLabel ??
              'Chưa có thông tin (dữ liệu cũ)',
        ),
        if (f.latestAction('Settlement') != null)
          _pair(
            'Tài khoản',
            f.latestAction('Settlement')!.userName ??
                f.latestAction('Settlement')!.userId,
          ),
        _pair(
          'Ngày đối soát',
          f.transferredAt == null ? null : fmtDateTime(f.transferredAt!),
        ),
        if (data.canDownloadStatement) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : () => _downloadStatement(data),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Tải phiếu đối soát PDF (A4)'),
          ),
          const Text(
            'Phiếu nội bộ lấy từ hồ sơ đã xác nhận, không thay thế sao kê hoặc biên lai.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ] else
          const Text(
            'Chưa đủ hồ sơ để xuất phiếu PDF (mã, chứng từ hoặc lịch sử xác nhận còn thiếu).',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        if (evidence != null) ...[
          const Divider(height: 26),
          const Text(
            'Chứng từ thực tế',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.description_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Text(evidence.fileName, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          _pair(
            'Dung lượng',
            '${(evidence.sizeBytes / 1024).toStringAsFixed(1)} KB',
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _download(evidence),
            icon: const Icon(Icons.download_outlined),
            label: const Text('Tải chứng từ gốc'),
          ),
        ] else
          const Text(
            'Khoản đã đối soát ở phiên bản trước, không có tệp đính kèm.',
          ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ]);
    }
    if (!data.canConfirm)
      return _panel('Xác nhận đối soát', [
        const Icon(Icons.lock_outline, size: 30),
        const SizedBox(height: 10),
        Text(
          data.blockReason ?? 'Chưa đủ điều kiện xác nhận đối soát.',
          textAlign: TextAlign.center,
        ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ]);
    return _panel('Xác nhận chứng từ thực tế', [
      _pair('Mã phiếu đối soát', 'Tự sinh khi lưu thành công'),
      const Divider(height: 20),
      if (f.paymentMethod == 'SEPAY') ...[
        _pair(
          'Mã giao dịch SePay tự động',
          automaticReference ?? 'Tra cứu trực tiếp SePay để lấy mã',
        ),
        if (automaticReference != null)
          const Text(
            'Mã giao dịch đã khớp. Mã chứng từ ngân hàng có thể bỏ trống; vẫn phải đính kèm chứng từ và kiểm tra khoản thực nhận.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        const Divider(height: 20),
      ],
      const Text(
        'Đối chiếu sao kê hoặc phiếu thu trước khi nhập số tiền. Không thực hiện chuyển tiền.',
      ),
      if (f.paymentMethod == 'SEPAY')
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'Khi lưu, hệ thống tra cứu lại SePay. Nếu SePay xác nhận sai lệch hoặc chưa thanh toán, không thể đối soát. Vẫn cần chứng từ thực tế.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ),
      const SizedBox(height: 14),
      TextField(
        controller: _amount,
        enabled: !_busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: InputDecoration(
          labelText: 'Số tiền thực nhận (VNĐ)',
          hintText: 'Nhập số tiền trên chứng từ',
          errorText: mismatch ? 'Số tiền không khớp dữ liệu học phí.' : null,
        ),
        onChanged: (_) => setState(() {
          _checked = false;
          _error = null;
        }),
      ),
      if (actual != null) ...[
        const SizedBox(height: 8),
        _pair('Chênh lệch thực nhận', fmtMoney(actual - f.totalAmount)),
      ],
      const SizedBox(height: 14),
      TextField(
        controller: _reference,
        enabled: !_busy,
        maxLength: 80,
        decoration: InputDecoration(
          labelText: automaticReference == null
              ? 'Mã chứng từ ngân hàng / phiếu thu'
              : 'Mã chứng từ ngân hàng (nếu có)',
          hintText: 'Mã in trên chứng từ thực tế',
          helperText: automaticReference == null
              ? 'Bắt buộc nếu chưa có mã SePay khớp chính xác.'
              : 'Có thể bỏ trống; mã SePay được lưu riêng.',
          helperMaxLines: 2,
        ),
        onChanged: (_) => setState(() {
          _checked = false;
          _error = null;
        }),
      ),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: _busy ? null : _chooseFile,
        icon: const Icon(Icons.upload_file_outlined),
        label: Text(file == null ? 'Chọn chứng từ' : 'Thay tệp chứng từ'),
      ),
      const SizedBox(height: 6),
      const Text(
        'PNG, JPG hoặc PDF • Tối đa 2 MB',
        style: TextStyle(fontSize: 12, color: Colors.black54),
      ),
      if (file != null) ...[
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.insert_drive_file_outlined),
            const SizedBox(width: 8),
            Expanded(child: Text(file.name, overflow: TextOverflow.ellipsis)),
            IconButton(
              tooltip: 'Bỏ tệp đã chọn',
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _file = null;
                      _checked = false;
                    }),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        if (['png', 'jpg', 'jpeg'].contains(file.extension?.toLowerCase()) &&
            file.bytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.memory(
              file.bytes!,
              height: 175,
              cacheWidth: 800,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Không thể xem trước ảnh. Hãy chọn ảnh hợp lệ.'),
              ),
            ),
          ),
      ],
      const Divider(height: 24),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _checked,
        onChanged: _busy ? null : (v) => setState(() => _checked = v == true),
        title: const Text(
          'Tôi đã kiểm tra chứng từ và xác nhận khoản thu thực tế khớp.',
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      FilledButton.icon(
        onPressed: _ready(data) ? () => _submit(data) : null,
        icon: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.fact_check_outlined),
        label: Text(_busy ? 'Đang xử lý...' : 'Lưu chứng từ và xác nhận'),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Kiểm tra giao dịch #${widget.feeId}'),
      actions: [
        IconButton(
          tooltip: 'Tải lại dữ liệu',
          onPressed: _busy ? null : _reload,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<SettlementReviewData>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (snap.hasError || !snap.hasData)
          return ErrorView(
            message: '${snap.error ?? 'Không có dữ liệu'}',
            onRetry: _reload,
          );
        final data = snap.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final details = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _summary(data),
                        const SizedBox(height: 12),
                        _transactions(data),
                        const SizedBox(height: 12),
                        _studentProof(data),
                      ],
                    );
                    final confirm = _confirmation(data);
                    return c.maxWidth >= 970
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: details),
                              const SizedBox(width: 14),
                              Expanded(flex: 4, child: confirm),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              details,
                              const SizedBox(height: 12),
                              confirm,
                            ],
                          );
                  },
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
