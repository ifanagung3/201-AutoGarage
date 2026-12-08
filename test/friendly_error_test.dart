import 'dart:async';

import 'package:auto_garage_201/core/utils/friendly_error.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kode login Firebase jadi kalimat ramah tanpa kode teknis', () {
    final message =
        friendlyError(FirebaseAuthException(code: 'invalid-credential'));
    expect(message, 'Email atau password belum cocok. Periksa lagi, ya.');
    expect(message, isNot(contains('firebase')));
  });

  test('masalah jaringan disebut sebagai koneksi terputus', () {
    final offline = contains('Koneksi internet terputus');
    expect(
      friendlyError(FirebaseAuthException(code: 'network-request-failed')),
      offline,
    );
    expect(
      friendlyError(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')),
      offline,
    );
    expect(friendlyError(TimeoutException('lambat')), offline);
    expect(friendlyError(Exception('SocketException: Failed host lookup')),
        offline);
  });

  test('error tak dikenal memakai fallback, bukan teks mentah', () {
    expect(
      friendlyError(StateError('internal xyz'),
          fallback: 'Booking belum tersimpan.'),
      'Booking belum tersimpan.',
    );
  });
}
