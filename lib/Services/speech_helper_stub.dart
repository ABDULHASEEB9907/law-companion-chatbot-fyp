import 'package:flutter/foundation.dart';

typedef SpeechCallback = void Function(String text, bool isFinal);
typedef SpeechErrorCallback = void Function(String error);

class WebSpeechHelper {
  static bool get isSupported => false;
  static bool get isListening => false;

  static Future<bool> startListening({
    required String languageCode,
    required SpeechCallback onResult,
    required SpeechErrorCallback onError,
    VoidCallback? onEnd,
  }) async {
    return false;
  }

  static void stopListening() {}
}
