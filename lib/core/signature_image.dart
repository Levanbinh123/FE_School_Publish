import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Backend accepts a PNG data URL with decoded bytes of at most 1 MiB.
const signatureMaxBytes = 1024 * 1024;
const signatureInputMaxBytes = 8 * 1024 * 1024;
const _pngHeader = <int>[137, 80, 78, 71, 13, 10, 26, 10];

bool _isPng(Uint8List bytes) {
  if (bytes.length < _pngHeader.length) return false;
  for (var i = 0; i < _pngHeader.length; i++) {
    if (bytes[i] != _pngHeader[i]) return false;
  }
  return true;
}

/// Decode the selected image to detect corrupt files. Preserve a valid small
/// PNG as-is, otherwise convert the first (and only) frame to PNG.
Future<Uint8List> prepareSignaturePng(Uint8List bytes) async {
  if (bytes.isEmpty || bytes.length > signatureInputMaxBytes) {
    throw const FormatException('Ảnh chữ ký phải có dung lượng từ 1 byte đến 8 MB.');
  }

  final codec = await ui.instantiateImageCodec(
    bytes,
    targetWidth: 1000,
    allowUpscaling: false,
  );
  try {
    if (codec.frameCount != 1) {
      throw const FormatException('Vui lòng chọn ảnh chữ ký tĩnh.');
    }
    final frame = await codec.getNextFrame();
    try {
      if (_isPng(bytes) && bytes.length <= signatureMaxBytes) return bytes;

      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw const FormatException('Không thể chuyển ảnh chữ ký sang PNG.');
      }
      final png = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      if (!_isPng(png) || png.length > signatureMaxBytes) {
        throw const FormatException(
          'Ảnh PNG sau khi chuyển đổi vượt quá 1 MB. Vui lòng chọn ảnh nhỏ hơn.',
        );
      }
      return png;
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

String signatureDataUrl(Uint8List png) {
  if (!_isPng(png) || png.length > signatureMaxBytes) {
    throw const FormatException('Ảnh chữ ký phải là PNG và không vượt quá 1 MB.');
  }
  return 'data:image/png;base64,${base64Encode(png)}';
}
