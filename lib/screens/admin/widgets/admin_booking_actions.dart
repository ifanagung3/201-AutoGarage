import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_haptics.dart';
import '../../../core/utils/friendly_error.dart';
import '../../../models/booking_model.dart';
import '../../../services/booking_service.dart';
import '../../../widgets/app_confirm_sheet.dart';

// Aksi admin untuk satu booking. Dipakai tampilan HP dan web, supaya
// konfirmasi, perubahan status, dan notifikasi pelanggannya selalu sama.

String _vehicle(BookingModel booking) =>
    '${booking.vehiclePlat} (${booking.vehicleName})';

Future<void> acceptBooking(BuildContext context, BookingModel booking) =>
    _confirmAction(
      context,
      title: 'Terima Booking?',
      message:
          'Booking ${_vehicle(booking)} akan diproses ke tahap Pengecekan.',
      onConfirm: () => BookingService.instance.updateBookingStatus(
          booking.id, BookingStatus.inspection, 2,
          from: booking.status),
    );

Future<void> rejectBooking(BuildContext context, BookingModel booking) =>
    _confirmAction(
      context,
      title: 'Tolak Booking?',
      message: 'Booking ${_vehicle(booking)} akan dibatalkan.',
      // FIX: step must be 0 for Dibatalkan (Firestore rules enforce this)
      onConfirm: () => BookingService.instance.updateBookingStatus(
          booking.id, BookingStatus.cancelled, 0,
          from: booking.status),
    );

Future<void> cancelActiveBooking(BuildContext context, BookingModel booking) =>
    _confirmAction(
      context,
      title: 'Batalkan Booking?',
      message:
          'Apakah Anda yakin ingin membatalkan booking ${_vehicle(booking)}?',
      onConfirm: () => BookingService.instance.cancelBooking(booking.id),
    );

/// Tahap servis setelah tahap [booking] sekarang.
({String status, int step}) nextServiceStage(BookingModel booking) =>
    switch (booking.currentStep + 1) {
      2 => (status: BookingStatus.inspection, step: 2),
      3 => (status: BookingStatus.inProgress, step: 3),
      4 => (status: BookingStatus.qualityCheck, step: 4),
      >= 5 => (status: BookingStatus.completed, step: 5),
      final step => (status: booking.status, step: step),
    };

Future<void> advanceServiceStage(
    BuildContext context, BookingModel booking) async {
  final next = nextServiceStage(booking);
  try {
    await BookingService.instance.updateBookingStatus(
        booking.id, next.status, next.step,
        from: booking.status);
    AppHaptics.success();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Tahap servis ${booking.vehiclePlat} berhasil diupdate '
          'ke ${next.status}!'),
      backgroundColor: AppColors.success,
    ));
  } catch (error) {
    AppHaptics.failure();
    if (!context.mounted) return;
    _showError(context, error, 'Tahap servis belum tersimpan. Coba lagi.');
  }
}

Future<void> _confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required Future<void> Function() onConfirm,
}) async {
  final confirmed = await showAppConfirmSheet(
    context,
    title: title,
    message: message,
    confirmLabel: 'Ya, lanjutkan',
  );
  if (!confirmed) return;
  // Status diperiksa dan disimpan di server; kartu pindah setelah berhasil.
  try {
    await onConfirm();
    AppHaptics.success();
  } catch (error) {
    AppHaptics.failure();
    if (!context.mounted) return;
    _showError(context, error, 'Perubahan belum tersimpan. Coba lagi.');
  }
}

void _showError(BuildContext context, Object error, String fallback) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error is BookingRejectedException
          ? error.message
          : friendlyError(error, fallback: fallback)),
      backgroundColor: AppColors.danger,
    ));
