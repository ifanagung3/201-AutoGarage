import 'package:auto_garage_201/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Di iOS, statusBarBrightness light = ikon gelap (jam/baterai hitam).
  test('halaman berlatar terang memakai ikon status bar gelap', () {
    for (final path in [
      '/home',
      '/status',
      '/riwayat',
      '/akun',
      '/booking',
      // Halaman Admin berlatar terang di bawah status bar.
      '/admin',
      '/admin/bookings',
      '/admin/pelanggan',
    ]) {
      final style = systemUiStyleFor(path);
      expect(style.statusBarBrightness, Brightness.light, reason: path);
      expect(style.statusBarIconBrightness, Brightness.dark, reason: path);
    }
  });

  test('layar gelap (splash, login, login admin) memakai ikon putih', () {
    for (final path in ['/splash', '/sign-in', '/admin-login']) {
      final style = systemUiStyleFor(path);
      expect(style.statusBarBrightness, Brightness.dark, reason: path);
      expect(style.statusBarIconBrightness, Brightness.light, reason: path);
    }
  });

  test('menu bawah sistem Admin tetap gelap di Android', () {
    final style = systemUiStyleFor('/admin');
    expect(style.systemNavigationBarIconBrightness, Brightness.light);
  });
}
