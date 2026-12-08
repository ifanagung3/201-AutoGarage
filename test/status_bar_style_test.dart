import 'package:auto_garage_201/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Di iOS, statusBarBrightness light = ikon gelap (jam/baterai hitam).
  test('halaman terang pelanggan memakai ikon status bar gelap', () {
    for (final path in ['/home', '/status', '/riwayat', '/akun', '/booking']) {
      final style = systemUiStyleFor(path);
      expect(style.statusBarBrightness, Brightness.light, reason: path);
      expect(style.statusBarIconBrightness, Brightness.dark, reason: path);
    }
  });

  test('layar gelap (splash, login, admin) memakai ikon putih', () {
    for (final path in ['/splash', '/sign-in', '/admin', '/admin/bookings']) {
      final style = systemUiStyleFor(path);
      expect(style.statusBarBrightness, Brightness.dark, reason: path);
      expect(style.statusBarIconBrightness, Brightness.light, reason: path);
    }
  });
}
