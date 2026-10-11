import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import 'web_helper.dart';

class PdfDownloader {
  static Future<void> downloadPdfBytes({
    required Uint8List bytes,
    required String filename,
    required String title,
  }) async {
    if (kIsWeb) {
      downloadWebBytes(bytes, '$filename.pdf');
    } else {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: '$filename.pdf')],
          subject: title,
        ),
      );
    }
  }

  static Future<void> sharePdfBytes({
    required Uint8List bytes,
    required String filename,
    required String title,
  }) async {
    if (kIsWeb) {
      downloadWebBytes(bytes, '$filename.pdf');
    } else {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: '$filename.pdf')],
          subject: title,
          text: 'Medical Analysis Report: $title',
        ),
      );
    }
  }
}
