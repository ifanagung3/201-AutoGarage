import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_backend.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'user_profile_service.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();

  AuthService._internal();

  final FirebaseAuth _auth = FirebaseBackend.auth;
  final FirebaseFirestore _db = FirebaseBackend.firestore;

  User? get currentUser => _auth.currentUser;

  /// Sign In with Email & Password
  Future<UserCredential> signInWithEmail(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();

    final credential = await _auth.signInWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    if (credential.user != null) {
      await UserProfileService.ensure(credential.user!);
    }

    return credential;
  }

  /// Sign Up with Email & Password
  Future<UserCredential> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await credential.user?.updateDisplayName(name.trim());
    await UserProfileService.ensure(credential.user!, name: name.trim());
    await _sendVerificationBestEffort(credential.user);

    return credential;
  }

  Future<void> _sendVerificationBestEffort(User? user) async {
    if (user == null || user.emailVerified) return;
    try {
      await user.sendEmailVerification();
    } catch (error) {
      debugPrint('Initial email verification send failed: $error');
    }
  }

  static Future<void>? _googleInit;

  /// google_sign_in 7 must be initialized exactly once before use. On Android
  /// the server client ID is read from google-services.json.
  Future<void> _ensureGoogleSignIn() {
    return _googleInit ??=
        GoogleSignIn.instance.initialize().catchError((Object error) {
      _googleInit = null;
      throw error;
    });
  }

  /// Clears the Google session so the account picker shows on next login.
  Future<void> signOutGoogle() async {
    if (FirebaseBackend.useEmulators) return;
    await _ensureGoogleSignIn();
    await GoogleSignIn.instance.signOut();
  }

  /// Sign In with Google
  Future<UserCredential?> signInWithGoogle() async {
    if (FirebaseBackend.useEmulators) {
      throw StateError('Untuk pengujian lokal, gunakan email dan password.');
    }
    await _ensureGoogleSignIn();
    final GoogleSignInAccount googleUser;
    try {
      googleUser = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }

    // Firebase only needs the ID token; v7 no longer returns an access token
    // from authentication.
    final credential = GoogleAuthProvider.credential(
      idToken: googleUser.authentication.idToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);

    if (userCredential.user != null) {
      await UserProfileService.ensure(userCredential.user!);
    }

    return userCredential;
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final refreshed = _auth.currentUser;
    if (refreshed == null || !refreshed.emailVerified) return false;
    // Force-refresh ID token so Firestore Security Rules immediately receive
    // email_verified == true on subsequent queries and listeners.
    await refreshed.getIdToken(true);
    return true;
  }

  /// Sign Out
  Future<void> signOut() async {
    await signOutGoogle();
    await _auth.signOut();
  }

  /// Deletes user data first (rules need auth), then the Auth account.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Belum masuk.');
    final token = await user.getIdTokenResult();
    final authTime = token.authTime;
    if (authTime == null ||
        DateTime.now().difference(authTime) > const Duration(minutes: 4)) {
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
    final uid = user.uid;
    final batch = _db.batch();
    final bookings =
        await _db.collection('bookings').where('userId', isEqualTo: uid).get();
    for (final doc in bookings.docs) {
      final status = doc.data()['status'];
      if (status != 'Selesai' && status != 'Dibatalkan') {
        batch.update(doc.reference, {'status': 'Dibatalkan', 'currentStep': 0});
      }
    }
    for (final collection in ['vehicles', 'notifications']) {
      final docs = await _db
          .collection(collection)
          .where('userId', isEqualTo: uid)
          .get();
      for (final doc in docs.docs) {
        batch.delete(doc.reference);
      }
    }
    final userRef = _db.collection('users').doc(uid);
    for (final doc in (await userRef.collection('addresses').get()).docs) {
      batch.delete(doc.reference);
    }
    batch.delete(userRef);
    await batch.commit();
    await user.delete();
    await signOutGoogle();
  }
}
