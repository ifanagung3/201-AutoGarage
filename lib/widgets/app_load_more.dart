import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';

/// Tombol di ujung daftar untuk memuat halaman berikutnya.
class AppLoadMoreButton extends StatelessWidget {
  const AppLoadMoreButton(
      {super.key, required this.onPressed, this.loading = false});

  final VoidCallback onPressed;

  /// Selagi halaman berikutnya dimuat, tombol tidak bisa ditekan lagi.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(minWidth: double.infinity, minHeight: 48),
        child: OutlinedButton.icon(
          onPressed: loading ? null : onPressed,
          icon: loading
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.expand_more),
          label: Text(loading ? 'Memuat...' : 'Muat lebih banyak'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.outline),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          ),
        ),
      ),
    );
  }
}
