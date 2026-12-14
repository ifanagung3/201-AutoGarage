import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../models/garage_service.dart';

/// Harga layanan dan catatan harganya, dipasang sebagai `footer` di bawah
/// keterangan layanan pada [AppSelectCard].
class AppServicePrice extends StatelessWidget {
  const AppServicePrice({super.key, required this.service});

  final GarageService service;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          service.priceLabel,
          style: context.text.small.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.accentRed,
          ),
        ),
        if (service.priceNote != null)
          Text(
            service.priceNote!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.caption.copyWith(
              color: AppColors.textMuted,
            ),
          ),
      ],
    );
  }
}
