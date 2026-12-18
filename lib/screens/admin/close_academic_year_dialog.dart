import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/signature_image.dart';

/// Submits the PNG data URL only after the Admin confirms closure.
/// Backend continues to enforce the Admin role and completed-year conditions.
class CloseAcademicYearDialog extends StatefulWidget {
  final AcademicYearItem year;
  final Future<String> Function(String signature) onSubmit;

  const CloseAcademicYearDialog({
    super.key,
    required this.year,
    required this.onSubmit,
  });

  @override
  State<CloseAcademicYearDialog> createState() => _CloseAcademicYearDialogState();
}

class _CloseAcademicYearDialogState extends State<CloseAcademicYearDialog> {
  Uint8List? _png;
  String? _fileName;
  String? _error;
  bool _picking = false;
  bool _submitting = false;

  bool get _busy => _picking || _submitting;

  Future<void> _pickSignature() async {
    if (_busy) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
        allowMultiple: false,
        withData: true,
      );
      if (!mounted || result == null) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        throw const FormatException(
          'Không đọc được ảnh chữ ký. Vui lòng chọn lại.',
        );
      }
      final png = await prepareSignaturePng(bytes);

      if (!mounted) return;
      setState(() {
        _png = png;
        _fileName = file.name;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        // A failed replacement must not leave an old signature ready to submit.
        _png = null;
        _fileName = null;
        _error = e is FormatException
            ? e.message.toString()
            : 'Không đọc được ảnh chữ ký. Vui lòng chọn ảnh PNG, JPG hoặc WEBP hợp lệ.';
      });
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    final png = _png;
    if (_busy || png == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final message = await widget.onSubmit(signatureDataUrl(png));
      if (mounted) Navigator.pop(context, message);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể đóng năm học. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final png = _png;
    return AlertDialog(
      title: Text('Ký và đóng năm học ${widget.year.displayName}'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Đóng năm học sẽ khóa điểm và dữ liệu, không thể hoàn tác. '
                'Khi nhấn Ký và đóng năm học, bạn xác nhận đã rà soát toàn bộ dữ liệu.',
              ),
              const SizedBox(height: 16),
              if (png != null) ...[
                Container(
                  height: 155,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Image.memory(
                    png,
                    fit: BoxFit.contain,
                    semanticLabel: 'Ảnh chữ ký đã chọn',
                  ),
                ),
                const SizedBox(height: 8),
                Text(_fileName ?? '', overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickSignature,
                icon: _picking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_outlined),
                label: Text(png == null ? 'Chọn ảnh chữ ký' : 'Đổi ảnh chữ ký'),
              ),
              const SizedBox(height: 6),
              Text(
                'PNG, JPG, JPEG hoặc WEBP. Ảnh gửi lên tối đa 1 MB.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton.icon(
          onPressed: png == null || _busy ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.lock_outline),
          label: Text(
            _submitting ? 'Đang đóng năm học...' : 'Ký và đóng năm học',
          ),
        ),
      ],
    );
  }
}
