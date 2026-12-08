import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_draft.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_pressable.dart';

DateTime firstAvailableBookingDate(DateTime now) {
  var date =
      DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
  while (date.weekday == DateTime.sunday) {
    date = date.add(const Duration(days: 1));
  }
  return date;
}

class BookingTanggalScreen extends StatefulWidget {
  const BookingTanggalScreen({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingTanggalScreen> createState() => _BookingTanggalScreenState();
}

class _BookingTanggalScreenState extends State<BookingTanggalScreen> {
  DateTime? selectedDate;

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('bookingService', extra: widget.draft);
    }
  }

  /// Returns true if the date should be blocked (Sunday or > 30 days from now).
  bool _isBlocked(DateTime day) {
    return day.weekday == DateTime.sunday;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final firstDate = firstAvailableBookingDate(now);
    final lastDate = now.add(const Duration(days: 30));

    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          backgroundColor: AppColors.cardBg,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: Text(
            'Pilih Tanggal',
            style: context.text.title.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: _handleBack,
          ),
        ),
        body: SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  child: Text(
                    'Bengkel buka Senin – Sabtu. Hari Minggu tidak tersedia.',
                    style: context.text.small.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: CalendarDatePicker(
                    initialDate: firstDate,
                    firstDate: firstDate,
                    lastDate: lastDate,
                    selectableDayPredicate: (day) => !_isBlocked(day),
                    onDateChanged: (date) =>
                        setState(() => selectedDate = date),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: AppPressable(
                        child: ElevatedButton(
                      onPressed: selectedDate == null
                          ? null
                          : () => context.pushNamed(
                                'bookingTime',
                                extra: widget.draft.copyWith(
                                  bookingDate: selectedDate,
                                ),
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentRed,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.xlAll,
                        ),
                      ),
                      child: Text(
                        'Lanjut',
                        style: context.text.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    )),
                  ),
                ),
              ],
            )),
      ),
    );
  }
}
