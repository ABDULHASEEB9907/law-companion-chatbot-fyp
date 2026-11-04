import 'package:http/http.dart' as http;

class AudioStorage {
  static Future<String> getAudioFilePath() async {
    // On web, path must be empty string for record package to record to Blob
    return '';
  }

  static Future<List<int>?> readAndCleanBytes(String blobUrl) async {
    try {
      final response = await http.get(Uri.parse(blobUrl));
      if (response.statusCode == 200) {
        return response.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> deleteFile(String path) async {}
}
