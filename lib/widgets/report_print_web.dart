// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;

void openReportPrint(String content) {
  // A separate local document keeps the menu and web app out of the printout.
  final url = html.Url.createObjectUrlFromBlob(
    html.Blob([content], 'text/html;charset=utf-8'),
  );
  try {
    html.AnchorElement(href: url)
      ..target = '_blank'
      ..rel = 'noopener noreferrer'
      ..click();
  } finally {
    Timer(const Duration(minutes: 2), () => html.Url.revokeObjectUrl(url));
  }
}
