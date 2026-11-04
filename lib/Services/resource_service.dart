import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../Models/resource_model.dart';

class ResourceService {
  ResourceService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('resources');

  Stream<List<ResourceModel>> watchResources() {
    return _collection
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(ResourceModel.fromDoc).toList());
  }

  Future<void> uploadResource({
    required String name,
    required String fileName,
    required Uint8List fileBytes,
    String contentType = 'application/octet-stream',
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw Exception('You must be signed in to upload resources.');
    }

    final docRef = _collection.doc();
    final storagePath = 'resources/${docRef.id}/$fileName';
    final ref = _storage.ref(storagePath);

    await ref.putData(
      fileBytes,
      SettableMetadata(contentType: contentType, customMetadata: {
        'name': name,
        'uploadedBy': uid,
      }),
    );

    final fileUrl = await ref.getDownloadURL();

    await docRef.set({
      'name': name.trim(),
      'fileName': fileName,
      'fileUrl': fileUrl,
      'storagePath': storagePath,
      'contentType': contentType,
      'uploadedBy': uid,
      'uploadedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteResource(ResourceModel resource) async {
    if (resource.storagePath.isNotEmpty) {
      try {
        await _storage.ref(resource.storagePath).delete();
      } catch (_) {
        // Continue so the Firestore record is still removed.
      }
    }
    await _collection.doc(resource.id).delete();
  }
}
