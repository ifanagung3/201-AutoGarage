import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_draft.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../services/booking_service.dart';
import '../../widgets/app_pressable.dart';

class BookingWaktuScreen extends StatefulWidget {
  const BookingWaktuScreen({super.key, required this.draft, this.slotUsage});

  final BookingDraft draft;

  /// Untuk tes; bawaan membaca `bookingSlots` di Firestore.
  final Future<Map<String, int>> Function(DateTime date)? slotUsage;

  @override
  State<BookingWaktuScreen> createState() => _BookingWaktuScreenState();
}

class _BookingWaktuScreenState extends State<BookingWaktuScreen> {
  String? selectedTime;
  final List<String> timeSlots = bookingTimeSlots;
  Map<String, int> _usage = const {};
  bool _loadingUsage = true;
  bool _usageFailed = false;

  @override
  void initState() {
    super.initState();
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    final date = widget.draft.bookingDate;
    if (date == null) {
      setState(() => _loadingUsage = false);
      return;
    }
    try {
      final usage = await (widget.slotUsage ??
          BookingService.instance.getSlotUsage)(date);
      if (!mounted) return;
      setState(() {
        _usage = usage;
        _loadingUsage = false;
        _usageFailed = false;
        if (selectedTime != null && _isFull(selectedTime!)) {
          selectedTime = null;
        }
      });
    } catch (_) {
      // Tetap bisa memilih; server menolak bila jamnya ternyata penuh.
      if (mounted) {
        setState(() {
          _loadingUsage = false;
          _usageFailed = true;
        });
      }
    }
  }

  bool _isFull(String time) => (_usage[time] ?? 0) >= slotCapacity;

  Future<void> _next() async {
    await context.pushNamed(
      'bookingConfirmation',
      extra: widget.draft.copyWith(bookingTime: selectedTime),
    );
    // Kembali dari konfirmasi (mis. jam keburu penuh): muat ulang kuota.
    if (mounted) _loadUsage();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('bookingDate', extra: widget.draft);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pilih Waktu'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _handleBack,
          ),
        ),
        body: SafeArea(
            top: false,
            child: Column(
              children: [
                if (_loadingUsage)
                  const LinearProgressIndicator(minHeight: 2)
                else if (_usageFailed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text(
                      'Ketersediaan jam belum bisa dimuat. Anda tetap bisa '
                      'memilih; jam yang penuh akan ditolak saat konfirmasi.',
                      style: context.text.small
                          .copyWith(color: AppColors.textMuted),
                    ),
                  ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: timeSlots.length,
                    itemBuilder: (context, index) {
                      final time = timeSlots[index];
                      final isSelected = selectedTime == time;
                      final isFull = _isFull(time);
                      return InkWell(
                        onTap: isFull || _loadingUsage
                            ? null
                            : () => setState(() => selectedTime = time),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : isFull
                                    ? AppColors.softBg
                                    : AppColors.cardBg,
                            border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.outline),
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  time,
                                  style: context.text.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : isFull
                                            ? AppColors.textSubtle
                                            : AppColors.textPrimary,
                                    decoration: isFull
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                if (isFull)
                                  Text('Penuh',
                                      style: context.text.small.copyWith(
                                          color: AppColors.textSubtle)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: AppPressable(
                        child: ElevatedButton(
                      onPressed: selectedTime == null ? null : _next,
                      child: const Text('Lanjut'),
                    )),
                  ),
                ),
              ],
            )),
      ),
    );
  }
}
