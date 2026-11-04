import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:js' as js;
import 'package:flutter/foundation.dart';

typedef SpeechCallback = void Function(String text, bool isFinal);
typedef SpeechErrorCallback = void Function(String error);

class WebSpeechHelper {
  static bool _isListening = false;

  static bool get isSupported => true;

  static bool get isListening => _isListening;

  static Future<bool> startListening({
    required String languageCode,
    required SpeechCallback onResult,
    required SpeechErrorCallback onError,
    VoidCallback? onEnd,
  }) async {
    // 1. Try dedicated appSpeech JavaScript bridge
    try {
      if (js.context.hasProperty('appSpeech')) {
        final appSpeech = js.context['appSpeech'];
        _isListening = true;

        final dynamic started = appSpeech.callMethod('start', [
          languageCode,
          (dynamic transcript) {
            final text = transcript?.toString() ?? '';
            if (text.isNotEmpty) {
              onResult(text, true);
            }
          },
          (dynamic error) {
            _isListening = false;
            debugPrint('Web Speech Bridge Error: $error');
            onError(error?.toString() ?? 'Speech error');
          },
          () {
            _isListening = false;
            onEnd?.call();
          }
        ]);

        if (started == true) return true;
      }
    } catch (e) {
      debugPrint('Error invoking appSpeech bridge: $e');
    }

    // 2. Direct dart:html SpeechRecognition fallback
    try {
      if (html.SpeechRecognition.supported) {
        final recognition = html.SpeechRecognition();
        recognition.continuous = true;
        recognition.interimResults = true;
        recognition.lang = languageCode;

        recognition.onResult.listen((event) {
          final results = event.results;
          if (results != null && results.isNotEmpty) {
            final buffer = StringBuffer();
            for (var i = 0; i < results.length; i++) {
              final res = results[i];
              if (res != null && (res.length ?? 0) > 0) {
                final trans = res.item(0)?.transcript;
                if (trans != null) buffer.write(trans);
              }
            }
            final transcript = buffer.toString();
            if (transcript.isNotEmpty) {
              onResult(transcript, true);
            }
          }
        });

        recognition.onError.listen((event) {
          _isListening = false;
          onError(event.error?.toString() ?? 'Speech error');
        });

        recognition.onEnd.listen((_) {
          _isListening = false;
          onEnd?.call();
        });

        recognition.start();
        _isListening = true;
        return true;
      }
    } catch (e) {
      debugPrint('Direct SpeechRecognition fallback error: $e');
    }

    onError('Speech recognition not supported in this browser.');
    return false;
  }

  static void stopListening() {
    _isListening = false;
    try {
      if (js.context.hasProperty('appSpeech')) {
        js.context['appSpeech'].callMethod('stop');
      }
    } catch (_) {}
  }
}
