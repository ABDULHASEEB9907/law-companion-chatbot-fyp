import 'package:cloud_firestore/cloud_firestore.dart';

class ChatSession {
  final String id;
  final String userId;
  final String title;
  final String preview;
  final DateTime updatedAt;

  ChatSession({
    required this.id,
    required this.userId,
    required this.title,
    required this.preview,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'preview': preview,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory ChatSession.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      throw Exception("Document data is null");
    }

    return ChatSession(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? 'New Chat',
      preview: data['preview'] ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class ChatMessageModel {
  final String? id;
  String text;
  final bool isBot;
  final DateTime timestamp;
  final String? originalText;
  String languageCode;
  final List<Map<String, dynamic>> sources;

  ChatMessageModel({
    this.id,
    required this.text,
    required this.isBot,
    required this.timestamp,
    this.originalText,
    this.languageCode = 'en',
    this.sources = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'isBot': isBot,
      'timestamp': Timestamp.fromDate(timestamp),
      'originalText': originalText,
      'languageCode': languageCode,
      'sources': sources,
    };
  }

  factory ChatMessageModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      throw Exception("Document data is null");
    }

    List<Map<String, dynamic>> parsedSources = [];
    if (data['sources'] != null) {
      parsedSources = List<Map<String, dynamic>>.from(
        (data['sources'] as List).map((s) => Map<String, dynamic>.from(s)),
      );
    }

    return ChatMessageModel(
      id: doc.id,
      text: data['text'] ?? '',
      isBot: data['isBot'] ?? false,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      originalText: data['originalText'],
      languageCode: data['languageCode'] ?? 'en',
      sources: parsedSources,
    );
  }
}
