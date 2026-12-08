import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_haptics.dart';

/// Tarik ke bawah untuk menyegarkan.
///
/// Sebagian besar daftar di aplikasi ini memakai stream Firestore yang sudah
/// realtime, jadi "menyegarkan" berarti berlangganan ulang: [builder] dipanggil
/// lagi di bawah key baru sehingga StreamBuilder di dalamnya membuka listener
/// baru. Ini yang memulihkan daftar setelah koneksi sempat putus.
///
/// Layar yang menyimpan stream di State (supaya tidak berlangganan ulang
/// tiap rebuild) mengisi [onResubscribe] untuk membuat stream baru. Layar
/// yang memuat data sekali (Future) mengisi [onRefresh] dengan fungsi muatnya.
///
/// Semua scrollable di dalamnya dibuat selalu bisa ditarik, termasuk saat
/// daftarnya pendek, kosong, atau sedang menampilkan pesan gagal.
class AppRefresh extends StatefulWidget {
  const AppRefresh({
    super.key,
    required this.builder,
    this.onRefresh,
    this.onResubscribe,
  });

  /// Dipanggil ulang setiap kali disegarkan, jadi stream yang dibuat di
  /// dalamnya selalu baru (stream sekali-pakai tidak didengar dua kali).
  final WidgetBuilder builder;

  /// Untuk data sekali-muat: ditunggu sampai selesai.
  final Future<void> Function()? onRefresh;

  /// Untuk stream yang disimpan di State: buat stream baru di sini lewat
  /// setState milik layar itu, supaya StreamBuilder menerima stream barunya.
  final VoidCallback? onResubscribe;

  @override
  State<AppRefresh> createState() => _AppRefreshState();
}

class _AppRefreshState extends State<AppRefresh> {
  int _generation = 0;

  Future<void> _refresh() async {
    AppHaptics.selection();
    final onRefresh = widget.onRefresh;
    if (onRefresh != null) {
      await onRefresh();
      return;
    }
    if (!mounted) return;
    widget.onResubscribe?.call();
    setState(() => _generation++);
    // Listener baru langsung menerima data dari cache lalu dari server.
    // Jeda singkat ini menjaga indikator tetap terlihat sampai data tiba,
    // bukan berkedip lalu hilang.
    await Future<void>.delayed(const Duration(milliseconds: 600));
  }

  @override
  Widget build(BuildContext context) {
    final scroll = ScrollConfiguration.of(context);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refresh,
      // Juga menangkap daftar di dalam TabBarView (kedalaman > 0).
      notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
      child: ScrollConfiguration(
        behavior: scroll.copyWith(
          physics: AlwaysScrollableScrollPhysics(
            parent: scroll.getScrollPhysics(context),
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(_generation),
          child: Builder(builder: widget.builder),
        ),
      ),
    );
  }
}
