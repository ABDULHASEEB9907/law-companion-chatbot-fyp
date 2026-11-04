import 'package:cloud_firestore/cloud_firestore.dart';

import '../Models/feedback_model.dart';

class FeedbackService {
  FeedbackService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('feedback');

  Future<void> submitFeedback(FeedbackModel feedback) async {
    await _collection.add({
      ...feedback.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<FeedbackModel>> watchFeedback() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(FeedbackModel.fromDoc).toList());
  }
}
