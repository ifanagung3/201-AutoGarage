import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_pressable.dart';
import '../../widgets/app_card_hero.dart';

class RiwayatDetailScreen extends StatelessWidget {
  const RiwayatDetailScreen({super.key, this.booking});

  final BookingModel? booking;

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('serviceHistory');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('EEEE, dd MMMM yyyy', 'id_ID');

    final serviceName = booking?.serviceName ?? 'Servis Berkala';
    final serviceOption = booking?.serviceOption;
    final vehicleName = booking?.vehicleName ?? 'Kendaraan';
    final vehiclePlat = booking?.vehiclePlat ?? '-';
    final bookingDate = booking != null
        ? dateFormat.format(booking!.bookingDate)
        : 'Tanggal Servis';
    final bookingTime = booking?.bookingTime ?? '09:00';
    final cost = booking?.estimatedCost ?? 0.0;
    final status = booking?.status ?? BookingStatus.completed;
    final isCompleted = status == BookingStatus.completed;
    final isCancelled = status == BookingStatus.cancelled;
    final currentStep = booking?.currentStep ?? 5;
    // Booking batal tidak punya tahap selesai; selain itu ikuti currentStep.
    bool stepDone(int step) =>
        !isCancelled && (isCompleted || currentStep >= step);
    final bannerColor = isCompleted
        ? AppColors.success
        : isCancelled
            ? AppColors.danger
            : AppColors.info;
    final bannerIcon = isCompleted
        ? Icons.check_circle_outline
        : isCancelled
            ? Icons.cancel_outlined
            : Icons.schedule;
    final bannerText = isCompleted
        ? 'Pengerjaan telah selesai dilakukan'
        : isCancelled
            ? 'Pemesanan telah dibatalkan'
            : 'Pemesanan sedang diproses';

    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _handleBack(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          backgroundColor: AppColors.cardBg,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: Text(
            'Detail Riwayat Servis',
            style: context.text.title.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => _handleBack(context),
          ),
        ),
        body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Badge Banner
                  AppCardHero(
                      tag: 'booking-${booking?.id}',
                      color: Color.alphaBlend(
                          bannerColor.withValues(alpha: 0.1), AppColors.softBg),
                      borderRadius: AppRadius.lgAll,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                            color: bannerColor.withValues(alpha: 0.1),
                            borderRadius: AppRadius.lgAll,
                            border: Border.all(color: bannerColor)),
                        child: Row(
                          children: [
                            Icon(bannerIcon, color: bannerColor, size: 28),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Status: $status',
                                  style: context.text.bodyLarge.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: bannerColor,
                                  ),
                                ),
                                Text(
                                  bannerText,
                                  style: context.text.small.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )),
                  const SizedBox(height: 20),

                  // Service & Vehicle Detail Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      border: Border.all(color: AppColors.outline),
                      borderRadius: AppRadius.lgAll,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Informasi Servis',
                          style: context.text.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ItemRow(label: 'Jenis Layanan', value: serviceName),
                        if (serviceOption != null) ...[
                          const Divider(height: 20),
                          _ItemRow(label: 'Opsi Layanan', value: serviceOption),
                        ],
                        const Divider(height: 20),
                        _ItemRow(label: 'Kendaraan', value: vehicleName),
                        const Divider(height: 20),
                        _ItemRow(label: 'Nomor Plat', value: vehiclePlat),
                        const Divider(height: 20),
                        _ItemRow(label: 'Tanggal Servis', value: bookingDate),
                        const Divider(height: 20),
                        _ItemRow(
                            label: 'Waktu Servis',
                            // Jam tersimpan sudah memuat "WIB".
                            value: bookingTime.endsWith('WIB')
                                ? bookingTime
                                : '$bookingTime WIB'),
                        const Divider(height: 20),
                        _ItemRow(
                          label: 'Total Biaya',
                          value: currencyFormat.format(cost),
                          isHighlight: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Timeline Progress
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      border: Border.all(color: AppColors.outline),
                      borderRadius: AppRadius.lgAll,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Progres Timeline',
                          style: context.text.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _TimelineStep(
                          step: '1',
                          title: 'Penerimaan & Check-in',
                          isDone: stepDone(1),
                        ),
                        _TimelineStep(
                          step: '2',
                          title: 'Pemeriksaan Awal',
                          isDone: stepDone(2),
                        ),
                        _TimelineStep(
                          step: '3',
                          title: 'Pengerjaan Servis',
                          isDone: stepDone(3),
                        ),
                        _TimelineStep(
                          step: '4',
                          title: 'Quality Control',
                          isDone: stepDone(4),
                        ),
                        _TimelineStep(
                          step: '5',
                          title: 'Penyerahan Kendaraan',
                          isDone: stepDone(5),
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Rebook Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: AppPressable(
                        child: ElevatedButton.icon(
                      onPressed: () => context.goNamed('costEstimate'),
                      icon: const Icon(Icons.refresh_rounded,
                          color: Colors.white),
                      label: Text(
                        'Booking Servis Lagi',
                        style: context.text.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.lgAll,
                        ),
                      ),
                    )),
                  ),
                ],
              ),
            )),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlight;

  const _ItemRow({
    required this.label,
    required this.value,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.body.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
            child: Text(
          value,
          textAlign: TextAlign.right,
          style: context.text.body.copyWith(
            fontSize: isHighlight ? 15 : 13,
            fontWeight: FontWeight.bold,
            color: isHighlight ? AppColors.primary : AppColors.textPrimary,
          ),
        )),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String step;
  final String title;
  final bool isDone;
  final bool isLast;

  const _TimelineStep({
    required this.step,
    required this.title,
    required this.isDone,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDone ? AppColors.success : AppColors.outline;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isDone ? AppColors.success : AppColors.outline,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                        step,
                        style: context.text.small.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMuted,
                        ),
                      ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 30,
                color: color,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            title,
            style: context.text.body.copyWith(
              fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
              color: isDone ? AppColors.textPrimary : AppColors.textSubtle,
            ),
          ),
        ),
      ],
    );
  }
}
