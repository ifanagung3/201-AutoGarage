import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import '../core/config/firebase_backend.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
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
    await _ensureGoogleSignIn();
    await GoogleSignIn.instance.signOut();
  }

  /// Sign In with Google
  Future<UserCredential?> signInWithGoogle() async {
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

  /// Sign In with Apple (iOS/macOS only)
  Future<UserCredential?> signInWithApple() async {
    try {
      final provider = AppleAuthProvider()
        ..addScope('email')
        ..addScope('name');
      final userCredential = await _auth.signInWithProvider(provider);
      if (userCredential.user != null) {
        await UserProfileService.ensure(userCredential.user!);
      }
      return userCredential;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'canceled') return null;
      rethrow;
    }
  }

  /// Sign In with Facebook. Returns null when the user cancels.
  Future<UserCredential?> signInWithFacebook() async {
    // iOS falls back to Limited Login (an OIDC token) when tracking is denied;
    // Firebase verifies that token against the SHA-256 of this raw nonce.
    final rawNonce = _randomNonce();
    final result = await FacebookAuth.instance.login(
      permissions: const ['email', 'public_profile'],
      nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
    );
    switch (result.status) {
      case LoginStatus.cancelled:
        return null;
      case LoginStatus.success:
        break;
      default:
        throw FirebaseAuthException(
          code: 'facebook-login-failed',
          message: result.message ?? 'Login Facebook gagal.',
        );
    }

    final token = result.accessToken!;
    final AuthCredential credential = token.type == AccessTokenType.limited
        ? OAuthProvider('facebook.com').credential(
            idToken: token.tokenString,
            rawNonce: rawNonce,
          )
        : FacebookAuthProvider.credential(token.tokenString);

    final userCredential = await _auth.signInWithCredential(credential);
    if (userCredential.user != null) {
      await UserProfileService.ensure(userCredential.user!);
    }
    return userCredential;
  }

  static String _randomNonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => chars[random.nextInt(chars.length)])
        .join();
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
    // Web hanya login lewat email; plugin Google di sana butuh client ID dan
    // akan gagal sebelum sesi Firebase sempat dihapus.
    if (!kIsWeb) {
      await signOutGoogle();
      await FacebookAuth.instance.logOut();
    }
    await _auth.signOut();
  }

  /// Deletes user data first (rules need auth), then the Auth account.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Belum masuk.');
    String? appleAuthCode;
    if (user.providerData.any((p) => p.providerId == 'apple.com')) {
      // Apple re-auth refreshes authTime and yields the code needed to revoke.
      final reauth = await user.reauthenticateWithProvider(AppleAuthProvider());
      appleAuthCode = reauth.additionalUserInfo?.authorizationCode;
    } else {
      final token = await user.getIdTokenResult();
      final authTime = token.authTime;
      if (authTime == null ||
          DateTime.now().difference(authTime) > const Duration(minutes: 4)) {
        throw FirebaseAuthException(code: 'requires-recent-login');
      }
    }
    final uid = user.uid;
    final batch = _db.batch();
    final releases = <({String slotId, String bookingId})>[];
    final bookings =
        await _db.collection('bookings').where('userId', isEqualTo: uid).get();
    for (final doc in bookings.docs) {
      final status = doc.data()['status'];
      if (status != 'Selesai' && status != 'Dibatalkan') {
        batch.update(doc.reference, {'status': 'Dibatalkan', 'currentStep': 0});
        final slotId = doc.data()['slotId'];
        if (slotId is String && slotId.isNotEmpty) {
          releases.add((slotId: slotId, bookingId: doc.id));
        }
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
    // Kosongkan jam yang dipakai booking tadi. Tidak boleh menggagalkan
    // penghapusan akun, jadi kegagalan diabaikan.
    for (final r in releases) {
      try {
        await _db.collection('bookingSlots').doc(r.slotId).update({
          'bookingIds': FieldValue.arrayRemove([r.bookingId]),
        });
      } catch (_) {}
    }
    if (appleAuthCode != null) {
      // App Store 5.1.1(v): revoke Sign in with Apple token when deleting account.
      await _auth.revokeTokenWithAuthorizationCode(appleAuthCode);
    }
    await user.delete();
    await signOutGoogle();
    await FacebookAuth.instance.logOut();
  }
}
