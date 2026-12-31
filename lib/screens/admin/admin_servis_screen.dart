import 'widgets/admin_booking_actions.dart';
import 'widgets/admin_card_grid.dart';
import 'widgets/admin_status_chip.dart';
import 'widgets/admin_data_error.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../widgets/app_pressable.dart';
import '../../widgets/app_refresh.dart';

class AdminServisScreen extends StatelessWidget {
  const AdminServisScreen({super.key, this.bookingsStream});

  final Stream<List<BookingModel>>? bookingsStream;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softBg,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        title: Text('Update Tahap Servis',
            style: context.text.title.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ),
      body: SafeArea(
          top: false,
          child: AppRefresh(
              builder: (_) => StreamBuilder<List<BookingModel>>(
                    stream: bookingsStream ??
                        BookingService.instance.streamActiveBookingsForAdmin(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return const AdminDataError();

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const AppSkeletonList(itemHeight: 120);
                      }

                      final allBookings = snapshot.data ?? [];
                      final activeServisList = allBookings
                          .where(
                              (b) => !BookingStatus.history.contains(b.status))
                          .toList();

                      if (activeServisList.isEmpty) {
                        return const AppEmptyState(
                            icon: Icons.build_circle_outlined,
                            title: 'Tidak ada servis aktif saat ini');
                      }

                      return AdminCardGrid(
                        itemCount: activeServisList.length,
                        spacing: 14,
                        itemBuilder: (context, index) => AppFadeIn(
                          index: index,
                          child: (() {
                            final booking = activeServisList[index];
                            return _ServisCard(booking: booking);
                          })(),
                        ),
                      );
                    },
                  ))),
    );
  }
}

class _ServisCard extends StatelessWidget {
  final BookingModel booking;
  const _ServisCard({required this.booking});

  static const List<String> steps = [
    'Penerimaan Kendaraan',
    'Proses Pengecekan',
    'Sedang Dikerjakan',
    'Quality Check',
    'Selesai'
  ];

  @override
  Widget build(BuildContext context) {
    int currentStepIndex = (booking.currentStep - 1).clamp(0, 4);
    final displayId = booking.id.length > 10
        ? '#${booking.id.substring(0, 8)}...'
        : booking.id;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  displayId,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AdminStatusChip(booking.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
              '${booking.serviceName}${booking.serviceOption == null ? '' : ' • ${booking.serviceOption}'} • ${booking.vehicleName} (${booking.vehiclePlat})',
              style: context.text.body.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: AppRadius.smAll,
            child: LinearProgressIndicator(
              value: booking.currentStep / 5.0,
              backgroundColor: AppColors.outline,
              color: AppColors.primary,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                  child: Text(
                'Tahap: ${steps[currentStepIndex]}',
                style: context.text.small.copyWith(
                    fontWeight: FontWeight.bold, color: AppColors.primary),
              )),
              const SizedBox(width: 8),
              Text(
                '(${booking.currentStep}/5)',
                style: context.text.small.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (booking.currentStep < 5)
            ConstrainedBox(
              constraints: const BoxConstraints(
                  minWidth: double.infinity, minHeight: 44),
              child: AppPressable(
                  child: ElevatedButton.icon(
                onPressed: () => advanceServiceStage(context, booking),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(
                  'Lanjut Ke Tahap Berikutnya',
                  style: context.text.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                ),
              )),
            ),
        ],
      ),
    );
  }
}
