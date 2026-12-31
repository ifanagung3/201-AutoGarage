import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../widgets/app_pressable.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_confirm_sheet.dart';
import '../../core/utils/friendly_error.dart';

class StatusServisScreen extends StatelessWidget {
  const StatusServisScreen(
      {super.key, this.bookingsStream, this.cancelBooking});

  /// Untuk tes; bawaan memanggil [BookingService.cancelBooking].
  final Future<void> Function(String bookingId)? cancelBooking;

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<BookingModel>>? bookingsStream;

  Color _getStatusColor(String status) {
    switch (status) {
      case BookingStatus.waiting:
        return AppColors.textMuted;
      case BookingStatus.inspection:
        return AppColors.primaryDark;
      case BookingStatus.inProgress:
        return AppColors.accentRed;
      case BookingStatus.qualityCheck:
        return AppColors.dangerDark;
      case BookingStatus.completed:
        return AppColors.success;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('d MMM y', 'id_ID');

    return Scaffold(
      backgroundColor: AppColors.softBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status Servis',
                    style: context.text.titleLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pantau progres pengerjaan kendaraan Anda',
                    style: context.text.small.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Status Stream Cards List
            Expanded(
              child: AppRefresh(
                  builder: (_) => StreamBuilder<List<BookingModel>>(
                        stream: bookingsStream ??
                            BookingService.instance.streamActiveBookings(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const AppSkeletonList(
                                itemHeight: 140,
                                padding: EdgeInsets.symmetric(horizontal: 20));
                          }

                          if (snapshot.hasError) {
                            return const AppErrorState(
                                title: 'Status servis gagal dimuat');
                          }

                          final bookings = snapshot.data ?? [];
                          if (bookings.isEmpty) {
                            return const AppEmptyState(
                                icon: Icons.assignment_outlined,
                                title: 'Belum Ada Servis Aktif',
                                message:
                                    'Servis yang sedang dikerjakan akan tampil di sini.');
                          }

                          return ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: bookings.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) => AppFadeIn(
                              index: index,
                              child: (() {
                                final booking = bookings[index];
                                final statusColor =
                                    _getStatusColor(booking.status);
                                final progress = booking.totalSteps == 0
                                    ? 0.0
                                    : (booking.currentStep / booking.totalSteps)
                                        .clamp(0.0, 1.0)
                                        .toDouble();

                                return Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: AppColors.cardBg,
                                    border:
                                        Border.all(color: AppColors.outline),
                                    borderRadius: AppRadius.lgAll,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.04),
                                        blurRadius: 10,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Header: vehicle name + status badge
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              booking.vehicleName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.text.bodyLarge
                                                  .copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                              child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                  alpha: 0.1),
                                              borderRadius: AppRadius.mdAll,
                                            ),
                                            child: Text(
                                              booking.status,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  context.text.small.copyWith(
                                                fontWeight: FontWeight.w600,
                                                color: statusColor,
                                              ),
                                            ),
                                          )),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      // Booking date + service name
                                      Text(
                                        '${booking.serviceName}${booking.serviceOption == null ? '' : ' • ${booking.serviceOption}'}',
                                        style: context.text.body.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      Text(
                                        'Plat ${booking.vehiclePlat} • ${dateFormat.format(booking.bookingDate)} ${booking.bookingTime}',
                                        style: context.text.small.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 16),

                                      // Progress Bar
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Progress Tahapan',
                                                style:
                                                    context.text.small.copyWith(
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                              Text(
                                                '${booking.currentStep}/${booking.totalSteps}',
                                                style:
                                                    context.text.small.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  color: statusColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          ClipRRect(
                                            borderRadius: AppRadius.smAll,
                                            child: LinearProgressIndicator(
                                              value: progress,
                                              backgroundColor:
                                                  AppColors.outline,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                      statusColor),
                                              minHeight: 8,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),

                                      // Detail Button
                                      SizedBox(
                                        width: double.infinity,
                                        child: AppPressable(
                                            child: OutlinedButton(
                                          onPressed: () => context.pushNamed(
                                            'historyDetail',
                                            extra: booking,
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            side:
                                                BorderSide(color: statusColor),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: AppRadius.mdAll,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 12),
                                          ),
                                          child: Text(
                                            'Lihat Detail Pengerjaan',
                                            style: context.text.body.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: statusColor,
                                            ),
                                          ),
                                        )),
                                      ),
                                      // Hanya sebelum mekanik mulai bekerja.
                                      if (booking.status ==
                                          BookingStatus.waiting)
                                        _CancelBookingButton(
                                          booking: booking,
                                          cancel: cancelBooking ??
                                              (id) => BookingService.instance
                                                  .cancelBooking(id,
                                                      from: BookingStatus
                                                          .waiting),
                                        ),
                                    ],
                                  ),
                                );
                              })(),
                            ),
                          );
                        },
                      )),
            ),
          ],
        ),
      ),
    );
  }
}

class _CancelBookingButton extends StatefulWidget {
  const _CancelBookingButton({required this.booking, required this.cancel});

  final BookingModel booking;
  final Future<void> Function(String bookingId) cancel;

  @override
  State<_CancelBookingButton> createState() => _CancelBookingButtonState();
}

class _CancelBookingButtonState extends State<_CancelBookingButton> {
  bool _busy = false;

  Future<void> _cancel() async {
    final confirmed = await showAppConfirmSheet(
      context,
      title: 'Batalkan booking?',
      message: 'Booking ${widget.booking.serviceName} untuk '
          '${widget.booking.vehiclePlat} akan dibatalkan dan jamnya '
          'dilepas untuk pelanggan lain.',
      confirmLabel: 'Batalkan booking',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.cancel(widget.booking.id);
      messenger
          .showSnackBar(const SnackBar(content: Text('Booking dibatalkan.')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(
          content: Text(error is BookingRejectedException
              ? error.message
              : friendlyError(error,
                  fallback: 'Booking belum bisa dibatalkan. Coba lagi.'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: _busy ? null : _cancel,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.danger,
            minimumSize: const Size.fromHeight(44),
          ),
          child: Text(_busy ? 'Membatalkan...' : 'Batalkan Booking'),
        ),
      ),
    );
  }
}
