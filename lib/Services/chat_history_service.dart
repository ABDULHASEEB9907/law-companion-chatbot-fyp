import 'package:cloud_firestore/cloud_firestore.dart';
import '../Models/chat_history_model.dart';

class ChatHistoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection Reference
  CollectionReference get _chatHistoryCollection =>
      _firestore.collection('chathistory');

  // Create a new chat session
  Future<String> createChatSession({
    required String userId,
    required String title,
    required String preview,
  }) async {
    try {
      final docRef = await _chatHistoryCollection.add({
        'userId': userId,
        'title': title,
        'preview': preview,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  // Add a message to an existing chat session
  Future<void> addMessageToSession({
    required String sessionId,
    required ChatMessageModel message,
  }) async {
    try {
      // Add message to subcollection
      await _chatHistoryCollection
          .doc(sessionId)
          .collection('messages')
          .add(message.toMap());

      // Update the parent session's updatedAt and preview
      await _chatHistoryCollection.doc(sessionId).update({
        'updatedAt': FieldValue.serverTimestamp(),
        'preview': message.text.length > 50 
            ? '${message.text.substring(0, 47)}...' 
            : message.text,
      });
    } catch (e) {
      rethrow;
    }
  }

  // Get user's chat sessions (for the drawer) ordered by most recent
  // NOTE: Sorting client-side to avoid needing a composite Firestore index
  Stream<List<ChatSession>> getUserChatSessions(String userId) {
    return _chatHistoryCollection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final sessions = snapshot.docs
          .map((doc) => ChatSession.fromDocument(doc))
          .toList();
      // Sort client-side by updatedAt descending
      sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return sessions;
    });
  }

  // Get messages for a specific chat session
  Stream<List<ChatMessageModel>> getChatMessages(String sessionId) {
    return _chatHistoryCollection
        .doc(sessionId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ChatMessageModel.fromDocument(doc))
          .toList();
    });
  }

  // Delete a chat session
  Future<void> deleteChatSession(String sessionId) async {
    try {
      // Note: In a production app, you should also delete subcollection documents 
      // but Firebase Client SDK doesn't support recursive delete.
      // For simplicity, we just delete the parent document here.
      await _chatHistoryCollection.doc(sessionId).delete();
    } catch (e) {
      rethrow;
    }
  }
}
