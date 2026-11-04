import 'dart:io';
import 'package:path_provider/path_provider.dart';

class AudioStorage {
  static Future<String> getAudioFilePath() async {
    final dir = await getTemporaryDirectory();
    return '${dir.path}/speech_${DateTime.now().millisecondsSinceEpoch}.wav';
  }

  static Future<List<int>?> readAndCleanBytes(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        try {
          await file.delete();
        } catch (_) {}
        return bytes;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> deleteFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
