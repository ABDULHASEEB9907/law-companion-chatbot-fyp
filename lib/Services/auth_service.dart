import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../Models/user_model.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _authInstance = auth,
        _firestoreInstance = firestore;

  final FirebaseAuth? _authInstance;
  final FirebaseFirestore? _firestoreInstance;

  FirebaseAuth get _auth => _authInstance ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreInstance ?? FirebaseFirestore.instance;

  // Get current user stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // ============================================================
  // SIGN UP
  // ============================================================
  Future<UserCredential?> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required bool isAdmin,
  }) async {
    try {
      // Create user in Firebase Auth
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      User? user = userCredential.user;

      if (user != null) {
        try {
          await user.updateDisplayName(name.trim());
        } catch (_) {}

        // Create UserModel object
        UserModel userModel = UserModel(
          uid: user.uid,
          name: name.trim(),
          email: email.trim(),
          isAdmin: isAdmin,
          isBlocked: false,
        );

        // Store user in Firestore under 'users' collection
        await _firestore.collection('users').doc(user.uid).set(userModel.toMap());
      }

      return userCredential;
    } catch (e) {
      rethrow;
    }
  }

  // ============================================================
  // SIGN IN / LOGIN
  // ============================================================
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } catch (e) {
      rethrow;
    }
  }

  // ============================================================
  // SIGN IN WITH GOOGLE
  // ============================================================
  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // On Web, use Firebase Auth GoogleAuthProvider with Popup / Redirect
        GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        
        UserCredential userCredential = await _auth.signInWithPopup(googleProvider);
        User? user = userCredential.user;

        if (user != null) {
          // Check if user already exists in Firestore
          DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();

          if (!doc.exists) {
            UserModel userModel = UserModel(
              uid: user.uid,
              name: user.displayName ?? 'Google User',
              email: user.email ?? '',
              isAdmin: false,
              isBlocked: false,
            );
            
            await _firestore.collection('users').doc(user.uid).set(userModel.toMap());
          }
        }
        return userCredential;
      }

      // Trigger the authentication flow for Mobile/Native
      try {
        final serverClientId = dotenv.isInitialized
            ? dotenv.maybeGet('GOOGLE_SERVER_CLIENT_ID')?.trim()
            : null;
        if (serverClientId != null && serverClientId.isNotEmpty) {
          await GoogleSignIn.instance.initialize(
            serverClientId: serverClientId,
          );
        } else {
          await GoogleSignIn.instance.initialize();
        }
      } catch (_) {}

      final GoogleSignInAccount googleUser;
      try {
        googleUser = await GoogleSignIn.instance.authenticate();
      } catch (_) {
        return null; // The user canceled the sign-in or dismissed the dialog
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final authz = await googleUser.authorizationClient.authorizationForScopes(['email', 'profile']);

      // Create a new credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: authz?.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      UserCredential userCredential = await _auth.signInWithCredential(credential);
      User? user = userCredential.user;

      if (user != null) {
        // Check if user already exists in Firestore
        DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();

        if (!doc.exists) {
          // New user, create user model
          UserModel userModel = UserModel(
            uid: user.uid,
            name: user.displayName ?? 'Google User',
            email: user.email ?? '',
            isAdmin: false,
            isBlocked: false,
          );
          
          await _firestore.collection('users').doc(user.uid).set(userModel.toMap());
        }
      }

      return userCredential;
    } catch (e) {
      rethrow;
    }
  }

  // ============================================================
  // GET USER DATA FROM FIRESTORE
  // ============================================================
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // GET CURRENT LOGGED-IN USER PROFILE
  // ============================================================
  Future<UserModel?> getCurrentUserProfile() async {
    final uid = currentUserId;
    if (uid == null) {
      return null;
    }
    return getUserData(uid);
  }

  // ============================================================
  // CHANGE PASSWORD
  // ============================================================
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      final email = user?.email;

      if (user == null || email == null) {
        throw Exception('No user is currently signed in.');
      }

      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword.trim(),
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword.trim());
    } catch (e) {
      rethrow;
    }
  }

  // ============================================================
  // PASSWORD RESET
  // ============================================================
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ============================================================
  // LOG OUT / SIGN OUT
  // ============================================================
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ============================================================
  // USER-FRIENDLY ERROR PARSER
  // ============================================================
  static String getAuthErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'No account found with this email. Please check the address or sign up.';
        case 'wrong-password':
          return 'Incorrect password. Please try again.';
        case 'invalid-credential':
          return 'Invalid email or password. Please verify your credentials and try again.';
        case 'email-already-in-use':
          return 'An account already exists with this email address. Please log in.';
        case 'invalid-email':
          return 'The email address is invalid. Please enter a valid email.';
        case 'weak-password':
          return 'The password is too weak. Please choose a stronger password.';
        case 'user-disabled':
          return 'This user account has been disabled. Please contact support.';
        case 'operation-not-allowed':
          return 'This sign-in method is currently not enabled.';
        case 'too-many-requests':
          return 'Too many unsuccessful attempts. Please try again later.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection and try again.';
        case 'requires-recent-login':
          return 'This operation is sensitive and requires a recent login. Please log in again.';
        case 'channel-error':
          return 'Please fill in all required fields.';
        default:
          if (error.message != null && error.message!.isNotEmpty) {
            return error.message!;
          }
          return 'Authentication failed (${error.code}). Please try again.';
      }
    }

    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Access denied. You do not have permission for this action.';
      } else if (error.code == 'unavailable') {
        return 'The service is temporarily unavailable. Please check your internet connection.';
      }
      return error.message ?? 'A database error occurred. Please try again.';
    }

    final message = error.toString();
    final lower = message.toLowerCase();
    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('connection') ||
        lower.contains('offline') ||
        lower.contains('clientexception')) {
      return 'Network connection error. Please verify your internet and try again.';
    }

    // Clean any bracketed codes like [firebase_auth/...]
    final cleaned = message.replaceAll(RegExp(r'\[.*?\]'), '').trim();
    return cleaned.isNotEmpty ? cleaned : 'An unexpected error occurred. Please try again.';
  }
}
