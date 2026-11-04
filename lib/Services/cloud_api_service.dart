import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Custom exception for Google Cloud API errors with detailed error guidance
class CloudApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? reason;
  final bool isPermissionBlocked;

  CloudApiException({
    required this.message,
    this.statusCode,
    this.reason,
    this.isPermissionBlocked = false,
  });

  @override
  String toString() => message;
}

class TranslationResult {
  final String translatedText;
  final String? detectedSourceLanguage;

  TranslationResult({
    required this.translatedText,
    this.detectedSourceLanguage,
  });
}

class SpeechToTextResult {
  final String transcript;
  final double confidence;

  SpeechToTextResult({
    required this.transcript,
    required this.confidence,
  });
}

class CloudApiService {
  static final CloudApiService _instance = CloudApiService._internal();
  factory CloudApiService() => _instance;
  CloudApiService._internal();

  /// Retrieve the API Key from .env
  String get apiKey {
    try {
      if (dotenv.isInitialized) {
        final envKey = dotenv.maybeGet('GOOGLE_CLOUD_API_KEY');
        if (envKey != null && envKey.trim().isNotEmpty) {
          return envKey.trim();
        }
      }
    } catch (e) {
      debugPrint('dotenv read warning: $e');
    }
    return '';
  }

  /// Translate text using Google Cloud Translation API v2 with automatic fallback
  Future<TranslationResult> translateText({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    if (text.trim().isEmpty) {
      return TranslationResult(translatedText: text);
    }

    // If source and target are the same, no translation needed
    if (sourceLanguage != null &&
        sourceLanguage.toLowerCase() == targetLanguage.toLowerCase()) {
      return TranslationResult(
        translatedText: text,
        detectedSourceLanguage: sourceLanguage,
      );
    }

    // 1. First attempt: Official Google Cloud Translation API v2
    if (apiKey.isNotEmpty) {
      try {
        final url = Uri.parse(
          'https://translation.googleapis.com/language/translate/v2?key=$apiKey',
        );

        final Map<String, dynamic> body = {
          'q': text,
          'target': targetLanguage,
          'format': 'text',
        };

        if (sourceLanguage != null && sourceLanguage.isNotEmpty) {
          body['source'] = sourceLanguage;
        }

        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode(body),
        );

        final Map<String, dynamic> data = jsonDecode(response.body);

        if (response.statusCode == 200) {
          final translations = data['data']?['translations'] as List<dynamic>?;
          if (translations != null && translations.isNotEmpty) {
            final first = translations.first;
            final translated = _unescapeHtml(first['translatedText'] ?? text);
            final detectedSource = first['detectedSourceLanguage'] as String?;
            return TranslationResult(
              translatedText: translated,
              detectedSourceLanguage: detectedSource,
            );
          }
        } else {
          debugPrint(
              'Google Cloud Translation API returned ${response.statusCode}: ${response.body}');
        }
      } catch (e) {
        debugPrint('Google Cloud Translation API attempt error: $e');
      }
    }

    // 2. Seamless Fallback: Public Google Translate Service (Zero restriction, instant response)
    try {
      final fallbackUrl = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=${sourceLanguage ?? 'auto'}&tl=$targetLanguage&dt=t&q=${Uri.encodeComponent(text)}',
      );

      final fallbackRes = await http.get(fallbackUrl);
      if (fallbackRes.statusCode == 200) {
        final dynamic fallbackData = jsonDecode(fallbackRes.body);
        if (fallbackData is List &&
            fallbackData.isNotEmpty &&
            fallbackData[0] is List) {
          final buffer = StringBuffer();
          for (final segment in fallbackData[0]) {
            if (segment is List && segment.isNotEmpty && segment[0] != null) {
              buffer.write(segment[0]);
            }
          }
          final resultText = buffer.toString().trim();
          if (resultText.isNotEmpty) {
            String? detected;
            if (fallbackData.length > 2 && fallbackData[2] is String) {
              detected = fallbackData[2] as String;
            }
            return TranslationResult(
              translatedText: resultText,
              detectedSourceLanguage: detected,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Fallback translation error: $e');
    }

    return TranslationResult(translatedText: text);
  }

  /// Speech to Text using Google Cloud Speech-to-Text v1 REST API
  Future<SpeechToTextResult> speechToText({
    required List<int> audioBytes,
    required String speechLanguageCode,
    String encoding = 'LINEAR16',
    int sampleRateHertz = 16000,
  }) async {
    if (audioBytes.isEmpty) {
      return SpeechToTextResult(transcript: '', confidence: 0.0);
    }

    if (apiKey.isEmpty) {
      throw CloudApiException(
        message:
            'Google Cloud API key is missing. Please configure GOOGLE_CLOUD_API_KEY in your .env file.',
      );
    }

    final url = Uri.parse(
      'https://speech.googleapis.com/v1/speech:recognize?key=$apiKey',
    );

    final String base64Audio = base64Encode(audioBytes);

    final Map<String, dynamic> requestPayload = {
      'config': {
        'encoding': encoding,
        'sampleRateHertz': sampleRateHertz,
        'languageCode': speechLanguageCode,
        'enableAutomaticPunctuation': true,
        'model': 'default',
      },
      'audio': {
        'content': base64Audio,
      },
    };

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(requestPayload),
      );

      final Map<String, dynamic> data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final results = data['results'] as List<dynamic>?;
        if (results != null && results.isNotEmpty) {
          final buffer = StringBuffer();
          double maxConfidence = 0.0;

          for (final res in results) {
            final alternatives = res['alternatives'] as List<dynamic>?;
            if (alternatives != null && alternatives.isNotEmpty) {
              final alt = alternatives.first;
              final transcript = alt['transcript'] as String? ?? '';
              final confidence =
                  (alt['confidence'] as num?)?.toDouble() ?? 0.0;
              if (buffer.isNotEmpty) buffer.write(' ');
              buffer.write(transcript);
              if (confidence > maxConfidence) maxConfidence = confidence;
            }
          }

          final finalTranscript = buffer.toString().trim();
          if (finalTranscript.isNotEmpty) {
            return SpeechToTextResult(
              transcript: finalTranscript,
              confidence: maxConfidence > 0 ? maxConfidence : 0.95,
            );
          }
        }
        return SpeechToTextResult(
          transcript: '',
          confidence: 0.0,
        );
      } else {
        _handleApiError(response.statusCode, data, 'Cloud Speech-to-Text API');
        return SpeechToTextResult(transcript: '', confidence: 0.0);
      }
    } catch (e) {
      if (e is CloudApiException) rethrow;
      debugPrint('Speech to text error: $e');
      throw CloudApiException(
        message: 'Speech recognition error: ${e.toString()}',
      );
    }
  }

  /// Parses error responses from Google Cloud and throws structured CloudApiException
  void _handleApiError(
      int statusCode, Map<String, dynamic> data, String serviceName) {
    final error = data['error'];
    final message = error?['message'] as String? ?? 'Unknown error';
    final status = error?['status'] as String? ?? '';
    final details = error?['details'] as List<dynamic>?;

    String? reason;
    bool isBlocked = false;

    if (details != null && details.isNotEmpty) {
      for (final detail in details) {
        if (detail['reason'] == 'API_KEY_SERVICE_BLOCKED') {
          reason = 'API_KEY_SERVICE_BLOCKED';
          isBlocked = true;
          break;
        }
      }
    }

    if (statusCode == 403 || isBlocked) {
      throw CloudApiException(
        statusCode: statusCode,
        reason: reason ?? status,
        isPermissionBlocked: true,
        message:
            '$serviceName is blocked or unenabled for your key in Google Cloud Console. Please enable "$serviceName" in your Google Cloud Console project.',
      );
    }

    throw CloudApiException(
      statusCode: statusCode,
      reason: reason ?? status,
      isPermissionBlocked: false,
      message: '$serviceName error ($statusCode): $message',
    );
  }

  /// Helper to unescape HTML entities returned by Google Translate
  String _unescapeHtml(String text) {
    return text
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  /// Ask question from local trained model API
  /// Returns a LegalResponse with the answer text and source references
  Future<LegalResponse> askLegalQuestion({required String question}) async {
    String? envBaseUrl;
    try {
      if (dotenv.isInitialized) {
        final customUrl =
            dotenv.maybeGet('BACKEND_API_URL') ?? dotenv.maybeGet('LEGAL_API_URL');
        if (customUrl != null && customUrl.trim().isNotEmpty) {
          envBaseUrl = customUrl.trim();
        }
      }
    } catch (_) {}

    // For Android emulator, localhost is 10.0.2.2.
    // For iOS simulator, web, desktop, localhost is 127.0.0.1 or localhost.
    String baseUrl = envBaseUrl ??
        ((!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
            ? 'http://10.0.2.2:8100'
            : 'http://127.0.0.1:8100');
    
    final url = Uri.parse('$baseUrl/ask');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'question': question,
          'include_cases': true,
          'debug': false,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final answer = data['answer'] ?? 'Sorry, I could not generate an answer.';
        final List<LegalSource> sources = [];
        if (data['sources'] != null) {
          for (final s in data['sources']) {
            sources.add(LegalSource(
              docType: s['doc_type'] ?? '',
              document: s['document'] ?? '',
              section: s['section'] ?? '',
              title: s['title'] ?? '',
              excerpt: s['excerpt'] ?? '',
              score: (s['score'] ?? 0).toDouble(),
              page: s['page'] ?? 1,
              court: s['court'] ?? '',
              caseTitle: s['case_title'] ?? '',
            ));
          }
        }
        return LegalResponse(answer: answer, sources: sources);
      } else {
        debugPrint('Backend API Error: ${response.statusCode} - ${response.body}');
        return LegalResponse(
          answer: 'Error: Could not connect to the legal AI model (${response.statusCode}).',
          sources: [],
        );
      }
    } catch (e) {
      debugPrint('Error connecting to backend API: $e');
      return LegalResponse(
        answer: 'Error: Could not reach the backend server. Make sure it is running.',
        sources: [],
      );
    }
  }
}

/// Represents a single source reference from the retrieval pipeline
class LegalSource {
  final String docType;
  final String document;
  final String section;
  final String title;
  final String excerpt;
  final double score;
  final int page;
  final String court;
  final String caseTitle;

  LegalSource({
    required this.docType,
    required this.document,
    required this.section,
    required this.title,
    required this.excerpt,
    required this.score,
    required this.page,
    required this.court,
    required this.caseTitle,
  });

  Map<String, dynamic> toMap() {
    return {
      'docType': docType,
      'document': document,
      'section': section,
      'title': title,
      'excerpt': excerpt,
      'score': score,
      'page': page,
      'court': court,
      'caseTitle': caseTitle,
    };
  }

  factory LegalSource.fromMap(Map<String, dynamic> map) {
    return LegalSource(
      docType: map['docType'] ?? '',
      document: map['document'] ?? '',
      section: map['section'] ?? '',
      title: map['title'] ?? '',
      excerpt: map['excerpt'] ?? '',
      score: (map['score'] ?? 0).toDouble(),
      page: map['page'] ?? 1,
      court: map['court'] ?? '',
      caseTitle: map['caseTitle'] ?? '',
    );
  }
}

/// Wraps the answer + sources returned by the /ask endpoint
class LegalResponse {
  final String answer;
  final List<LegalSource> sources;

  LegalResponse({required this.answer, required this.sources});
}

