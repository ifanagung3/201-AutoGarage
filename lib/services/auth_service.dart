import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_backend.dart';
import '../core/models/user_model.dart' as auth_models;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'user_profile_service.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();
  static String? _storedOtp;

  AuthService._internal();

  final FirebaseAuth _auth = FirebaseBackend.auth;
  final FirebaseFirestore _db = FirebaseBackend.firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  String? get currentUid => _auth.currentUser?.uid;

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

  Future<UserCredential> signInWithEmailPassword(
    String email,
    String password,
  ) {
    return signInWithEmail(email, password);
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

  Future<UserCredential> signUpWithEmailPassword(
    String email,
    String password,
  ) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      await UserProfileService.ensure(user);
      await _sendVerificationBestEffort(user);
    }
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

  /// Reset Password
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> sendPasswordResetEmail(String email) => sendPasswordReset(email);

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

  String generateOtpCode() {
    final code = (Random.secure().nextInt(900000) + 100000).toString();
    _storedOtp = code;
    return code;
  }

  String get currentOtpCode => _storedOtp ?? '123456';

  bool verifyEnteredOtp(String code) =>
      _storedOtp != null && code.trim() == _storedOtp;

  Future<void> sendOtpEmail(String email, String otpCode) async {
    if (FirebaseBackend.useEmulators) {
      throw StateError('Pengiriman OTP email tidak tersedia pada emulator.');
    }

    final response = await http.post(
      Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'service_id': 'service_3dhl0v8',
        'template_id': 'template_5lr9zeg',
        'user_id': 'Rds4R-SZwfCIpevp-',
        'template_params': {
          'email': email.trim(),
          'passcode': otpCode,
          'time': '15',
        },
      }),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Gagal mengirim email OTP via EmailJS: ${response.statusCode}',
      );
    }
    debugPrint('Email OTP berhasil dikirim ke $email via EmailJS!');
  }

  /// Update Complete Profile
  Future<void> updateProfile(
      {required String phone, required String address}) async {
    final uid = currentUid;
    if (uid != null) {
      await UserProfileService.ensure(_auth.currentUser!);
      await _db.collection('users').doc(uid).update({
        'phone': phone.trim(),
        'address': address.trim(),
        'profileCompleted': true,
      });
    }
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
      final docs =
          await _db.collection(collection).where('userId', isEqualTo: uid).get();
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

  Future<void> createUserDocument(
    String uid,
    String email,
    String name,
  ) async {
    final ref = _db.collection('users').doc(uid);
    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      if (existing.exists) return;
      transaction.set(ref, {
        'uid': uid,
        'email': email,
        'name': name,
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> getUserRole(String uid) async {
    final ref = _db.collection('users').doc(uid);
    final doc = await ref.get();
    if (doc.exists) return doc.data()?['role'] as String? ?? 'user';

    final user = _auth.currentUser;
    if (user?.uid == uid) {
      await UserProfileService.ensure(user!);
    }
    return 'user';
  }

  Future<auth_models.UserModel?> getUserModel(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data();
    return data == null ? null : auth_models.UserModel.fromMap(uid, data);
  }
}
