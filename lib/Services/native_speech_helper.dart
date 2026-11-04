import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

typedef SpeechCallback = void Function(String text, bool isFinal);
typedef SpeechErrorCallback = void Function(String error);

/// On-device speech recognition for Android / iOS (same live-into-field UX as web).
class NativeSpeechHelper {
  NativeSpeechHelper._();

  static final SpeechToText _speech = SpeechToText();
  static bool _initialized = false;
  static bool _isListening = false;
  static SpeechErrorCallback? _onError;
  static VoidCallback? _onEnd;

  static bool get isListening => _isListening || _speech.isListening;

  static Future<bool> startListening({
    required String languageCode,
    required SpeechCallback onResult,
    required SpeechErrorCallback onError,
    VoidCallback? onEnd,
  }) async {
    _onError = onError;
    _onEnd = onEnd;

    try {
      if (!_initialized) {
        _initialized = await _speech.initialize(
          onError: (error) {
            _isListening = false;
            debugPrint('Native speech error: ${error.errorMsg}');
            _onError?.call(error.errorMsg);
          },
          onStatus: (status) {
            debugPrint('Native speech status: $status');
            if (status == 'done' || status == 'notListening') {
              final wasListening = _isListening;
              _isListening = false;
              if (wasListening) {
                _onEnd?.call();
              }
            }
          },
        );
      }

      if (!_initialized || !await _speech.hasPermission) {
        debugPrint('Native speech permission not granted');
        _isListening = false;
        return false;
      }

      if (!_speech.isAvailable) {
        debugPrint('Native speech is not available on this device');
        _isListening = false;
        return false;
      }

      if (_speech.isListening) {
        await _speech.stop();
      }

      _isListening = true;
      await _speech.listen(
        onResult: (result) {
          final text = result.recognizedWords.trim();
          if (text.isNotEmpty) {
            onResult(text, result.finalResult);
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: _toLocaleId(languageCode),
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );
      return true;
    } catch (e) {
      _isListening = false;
      debugPrint('Failed to start native speech: $e');
      onError(e.toString());
      return false;
    }
  }

  static Future<void> stopListening() async {
    _isListening = false;
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (e) {
      debugPrint('Failed to stop native speech: $e');
    }
  }

  static String _toLocaleId(String languageCode) {
    return languageCode.replaceAll('-', '_');
  }
}
