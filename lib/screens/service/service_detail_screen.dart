import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../models/booking_draft.dart';
import '../../models/garage_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_pressable.dart';
import '../../widgets/app_card_hero.dart';

class ServiceDetailScreen extends StatelessWidget {
  const ServiceDetailScreen({super.key, required this.service});

  final GarageService? service;

  @override
  Widget build(BuildContext context) {
    final item = service;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Layanan')),
        body: const Center(child: Text('Data layanan tidak ditemukan.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Layanan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            AppCardHero(
                tag: 'service-${item.name}',
                color: AppColors.darkNavy,
                borderRadius: AppRadius.xlAll,
                child: Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color: AppColors.darkNavy,
                    borderRadius: AppRadius.xlAll,
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: 20,
                        top: 15,
                        child: Icon(
                          item.icon,
                          size: 150,
                          color: Colors.white.withValues(alpha: 0.09),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentRed,
                                borderRadius: AppRadius.pillAll,
                              ),
                              child: Text(
                                item.group,
                                style: context.text.caption.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              item.name,
                              style: context.text.titleLarge.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 22),
            Text(
              'Tentang layanan',
              style: context.text.bodyLarge.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: context.text.body.copyWith(
                height: 1.65,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.outline),
                borderRadius: AppRadius.lgAll,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.payments_outlined,
                    color: AppColors.accentRed,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Harga mulai',
                          style: context.text.small.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          item.priceLabel,
                          style: context.text.bodyLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (item.priceNote != null) ...[
              const SizedBox(height: 10),
              Text(
                item.priceNote!,
                style: context.text.small.copyWith(
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
              ),
            ],
            if (item.options.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Pilihan layanan',
                style: context.text.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: item.options
                    .map((option) => Chip(label: Text(option)))
                    .toList(),
              ),
            ],
            const SizedBox(height: 26),
            AppPressable(
                child: FilledButton.icon(
              onPressed: () => context.pushNamed(
                'bookingVehicle',
                extra: BookingDraft(serviceName: item.name),
              ),
              icon: const Icon(Icons.calendar_month_rounded),
              label: const Text('Booking layanan ini'),
            )),
          ],
        ),
      ),
    );
  }
}
