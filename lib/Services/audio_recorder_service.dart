import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'audio_storage.dart';

class AudioRecorderService {
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  String? _currentPath;
  AudioEncoder _activeEncoder = AudioEncoder.wav;

  bool get isRecording => _isRecording;
  AudioEncoder get activeEncoder => _activeEncoder;

  /// Check and request microphone permission
  Future<bool> hasPermission() async {
    try {
      final recorderPermission = await _audioRecorder.hasPermission();
      if (recorderPermission) return true;

      if (!kIsWeb) {
        final status = await Permission.microphone.status;
        if (status.isGranted) return true;
        if (status.isPermanentlyDenied) return false;

        final result = await Permission.microphone.request();
        if (result.isGranted) return true;
      }

      return await _audioRecorder.hasPermission();
    } catch (e) {
      debugPrint('Permission request error: $e');
      try {
        return await _audioRecorder.hasPermission();
      } catch (_) {
        return false;
      }
    }
  }

  /// Start recording voice input into WAV Linear16 format when supported
  Future<bool> startRecording() async {
    try {
      final permitted = await hasPermission();
      if (!permitted) {
        debugPrint('Microphone permission denied');
        return false;
      }

      final filePath = await AudioStorage.getAudioFilePath();
      _currentPath = filePath;

      final config = await _bestRecordConfig();
      _activeEncoder = config.encoder;

      await _audioRecorder.start(config, path: filePath);
      _isRecording = true;
      return true;
    } catch (e) {
      debugPrint('Failed to start recording: $e');
      _isRecording = false;
      return false;
    }
  }

  Future<RecordConfig> _bestRecordConfig() async {
    const candidates = <AudioEncoder>[
      AudioEncoder.wav,
      AudioEncoder.pcm16bits,
    ];

    for (final encoder in candidates) {
      try {
        if (await _audioRecorder.isEncoderSupported(encoder)) {
          return RecordConfig(
            encoder: encoder,
            sampleRate: 16000,
            numChannels: 1,
          );
        }
      } catch (e) {
        debugPrint('Encoder $encoder check failed: $e');
      }
    }

    return const RecordConfig(
      encoder: AudioEncoder.wav,
      sampleRate: 16000,
      numChannels: 1,
    );
  }

  /// Stop recording and return PCM bytes suitable for Cloud Speech-to-Text
  Future<List<int>?> stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      _isRecording = false;

      final targetPath =
          (path != null && path.isNotEmpty) ? path : _currentPath;
      if (targetPath != null && targetPath.isNotEmpty) {
        final bytes = await AudioStorage.readAndCleanBytes(targetPath);
        if (bytes == null || bytes.isEmpty) return null;
        return _pcmForSpeechApi(bytes);
      }
      return null;
    } catch (e) {
      debugPrint('Failed to stop recording: $e');
      _isRecording = false;
      return null;
    }
  }

  /// Google Cloud LINEAR16 expects raw PCM, not a WAV container header.
  List<int> _pcmForSpeechApi(List<int> bytes) {
    if (bytes.length < 12) return bytes;

    final isRiff = bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46;
    if (!isRiff) return bytes;

    for (int i = 12; i + 8 <= bytes.length; i++) {
      if (bytes[i] == 0x64 &&
          bytes[i + 1] == 0x61 &&
          bytes[i + 2] == 0x74 &&
          bytes[i + 3] == 0x61) {
        final size = bytes[i + 4] |
            (bytes[i + 5] << 8) |
            (bytes[i + 6] << 16) |
            (bytes[i + 7] << 24);
        final start = i + 8;
        final end = (start + size).clamp(start, bytes.length);
        return bytes.sublist(start, end);
      }
    }

    if (bytes.length > 44) {
      return bytes.sublist(44);
    }
    return bytes;
  }

  /// Cancel and clean up active recording
  Future<void> cancelRecording() async {
    try {
      if (await _audioRecorder.isRecording()) {
        await _audioRecorder.stop();
      }
      _isRecording = false;
      if (_currentPath != null && _currentPath!.isNotEmpty) {
        await AudioStorage.deleteFile(_currentPath!);
      }
    } catch (e) {
      debugPrint('Cancel recording error: $e');
    }
  }

  void dispose() {
    _audioRecorder.dispose();
  }
}
