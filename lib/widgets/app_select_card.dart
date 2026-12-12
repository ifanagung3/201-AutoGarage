import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_typography.dart';

/// Kartu pilihan berbingkai: ikon, judul, keterangan, lalu [trailing].
/// Bingkainya merah tebal saat [selected]. Dipakai langkah-langkah booking
/// untuk memilih satu item, misalnya kendaraan atau layanan.
class AppSelectCard extends StatelessWidget {
  const AppSelectCard({
    super.key,
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.subtitleMaxLines = 2,
    this.footer,
    this.trailing = const Icon(
      Icons.chevron_right_rounded,
      color: AppColors.textMuted,
      size: 20,
    ),
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final int subtitleMaxLines;

  /// Isi tambahan di bawah keterangan, misalnya harga.
  final Widget? footer;

  /// Ikon di ujung kanan; null berarti tidak ada.
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: AppColors.cardBg,
        borderRadius: AppRadius.lgAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: selected ? AppColors.accentRed : AppColors.outline,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Icon(icon, color: AppColors.accentRed, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.text.small.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: subtitleMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.small.copyWith(
                            height: 1.4,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                      if (footer != null) footer!,
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
