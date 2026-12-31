import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/booking_model.dart';

/// Label status booking Admin, sama di HP dan web. Warnanya mengikuti arti di
/// [AppColors]: kuning menunggu, biru dikerjakan, hijau selesai, merah batal.
/// Teksnya tetap gelap supaya terbaca di atas semua warna itu.
class AdminStatusChip extends StatelessWidget {
  const AdminStatusChip(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: switch (status) {
            BookingStatus.waiting => AppColors.warning,
            BookingStatus.completed => AppColors.success,
            BookingStatus.cancelled => AppColors.danger,
            _ => AppColors.info,
          }
              .withValues(alpha: 0.15),
          borderRadius: AppRadius.smAll,
        ),
        child: Text(
          status,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.small.copyWith(
              fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
      );
}
