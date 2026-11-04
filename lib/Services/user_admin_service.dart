import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../Models/user_model.dart';

class UserAdminService {
  UserAdminService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  String? get currentUserId => _auth.currentUser?.uid;

  Stream<List<UserModel>> watchUsers() {
    return _users.snapshots().map(
          (snapshot) => snapshot.docs.map(UserModel.fromDoc).toList(),
        );
  }

  Future<void> setBlocked({
    required String uid,
    required bool isBlocked,
  }) async {
    _guardSelf(uid, 'You cannot block your own account.');
    await _users.doc(uid).update({'isBlocked': isBlocked});
  }

  Future<void> setAdmin({
    required String uid,
    required bool isAdmin,
  }) async {
    _guardSelf(uid, 'You cannot change your own admin role here.');
    await _users.doc(uid).update({'isAdmin': isAdmin});
  }

  Future<void> deleteUser(String uid) async {
    _guardSelf(uid, 'You cannot delete your own account.');
    await _users.doc(uid).delete();
  }

  void _guardSelf(String uid, String message) {
    if (uid == currentUserId) {
      throw Exception(message);
    }
  }
}
