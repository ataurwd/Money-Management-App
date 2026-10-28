import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

class BackupFileHelper {
  /// Shares or downloads file depending on platform
  static Future<void> exportFile({
    required String content,
    required String fileName,
    required String mimeType,
  }) async {
    final bytes = utf8.encode(content);
    final xFile = XFile.fromData(
      Uint8List.fromList(bytes),
      mimeType: mimeType,
      name: fileName,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: [xFile],
        subject: fileName,
      ),
    );
  }

  /// Picks a JSON backup file and returns its string content
  static Future<String?> pickJsonBackupFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.any,
    );

    if (files.isEmpty) {
      return null;
    }

    final file = files.first;
    final bytes = await file.xFile.readAsBytes();
    return utf8.decode(bytes);
  }
}
