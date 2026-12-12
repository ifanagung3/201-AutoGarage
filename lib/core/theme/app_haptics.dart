import 'package:flutter/services.dart';

/// Getaran halus untuk aksi penting. Dipisah per makna supaya kekuatannya
/// konsisten di seluruh aplikasi.
class AppHaptics {
  AppHaptics._();

  /// Pindah tab, toggle, checkbox, chip filter.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// Aksi berhasil: booking tersimpan, booking diterima, tahap servis maju.
  static Future<void> success() => HapticFeedback.mediumImpact();

  /// Aksi merusak yang sudah dikonfirmasi: hapus akun, kendaraan, alamat.
  static Future<void> destructive() => HapticFeedback.heavyImpact();

  /// Aksi yang sudah tampil berhasil ternyata ditolak server.
  static Future<void> failure() => HapticFeedback.vibrate();
}
