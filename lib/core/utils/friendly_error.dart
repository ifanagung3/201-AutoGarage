import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

const _offline =
    'Koneksi internet terputus. Periksa jaringan Anda lalu coba lagi.';
const _busy = 'Server sedang sibuk. Tunggu sebentar lalu coba lagi.';
const _defaultFallback = 'Ada yang tidak beres. Coba lagi sebentar lagi.';

/// Mengubah error teknis (Firebase, jaringan, plugin login) menjadi kalimat
/// yang bisa dipahami pengguna. Detail aslinya tetap dicetak ke log debug.
///
/// [fallback] dipakai bila errornya tidak dikenali, jadi isi dengan kalimat
/// yang menyebut aksinya, misalnya "Booking belum tersimpan. Coba lagi."
String friendlyError(Object error, {String fallback = _defaultFallback}) {
  debugPrint('friendlyError: $error');
  if (error is FirebaseAuthException) return _auth(error.code) ?? fallback;
  if (error is FirebaseException) return _firestore(error.code) ?? fallback;
  if (error is GoogleSignInException) {
    return error.code == GoogleSignInExceptionCode.uiUnavailable
        ? 'Login Google tidak tersedia di perangkat ini. Coba metode lain.'
        : fallback;
  }
  if (error is TimeoutException) return _offline;
  if (error is PlatformException && error.code.contains('network')) {
    return _offline;
  }
  final text = error.toString();
  if (text.contains('SocketException') ||
      text.contains('Failed host lookup') ||
      text.contains('ClientException')) {
    return _offline;
  }
  return fallback;
}

String? _auth(String code) => switch (code) {
      'network-request-failed' => _offline,
      'too-many-requests' =>
        'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.',
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'wrong-password' ||
      'user-not-found' =>
        'Email atau password belum cocok. Periksa lagi, ya.',
      'invalid-email' => 'Format email belum benar. Contoh: nama@email.com',
      'email-already-in-use' =>
        'Email ini sudah terdaftar. Silakan masuk atau pakai email lain.',
      'weak-password' =>
        'Password terlalu mudah ditebak. Pakai minimal 6 karakter campuran huruf dan angka.',
      'user-disabled' =>
        'Akun ini sedang dinonaktifkan. Hubungi bengkel untuk bantuan.',
      'requires-recent-login' =>
        'Demi keamanan, silakan masuk ulang dulu lalu ulangi langkah ini.',
      'account-exists-with-different-credential' ||
      'credential-already-in-use' =>
        'Email ini sudah terdaftar dengan metode login lain. Masuk dengan Google atau email.',
      'operation-not-allowed' =>
        'Metode login ini belum diaktifkan. Coba metode lain.',
      'expired-action-code' ||
      'invalid-action-code' =>
        'Tautan sudah kedaluwarsa. Minta tautan baru lalu coba lagi.',
      _ => null,
    };

String? _firestore(String code) => switch (code) {
      'unavailable' || 'deadline-exceeded' => _offline,
      'resource-exhausted' => _busy,
      'permission-denied' =>
        'Anda tidak punya akses untuk aksi ini. Coba masuk ulang.',
      'unauthenticated' => 'Sesi Anda sudah berakhir. Silakan masuk lagi.',
      'not-found' => 'Data ini sudah tidak ada. Muat ulang halaman, ya.',
      'already-exists' => 'Data ini sudah tersimpan sebelumnya.',
      _ => null,
    };
