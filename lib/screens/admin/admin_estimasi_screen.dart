import 'widgets/admin_card_grid.dart';
import 'widgets/admin_data_error.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';
import '../../core/utils/input_rules.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_controller_scope.dart';

class AdminEstimasiScreen extends StatelessWidget {
  const AdminEstimasiScreen({super.key, this.bookingsStream});

  final Stream<List<BookingModel>>? bookingsStream;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softBg,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        title: Text('Input Estimasi Biaya',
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

                      final bookings = snapshot.data ?? [];
                      final activeBookings = bookings
                          .where(
                              (b) => !BookingStatus.history.contains(b.status))
                          .toList();

                      if (activeBookings.isEmpty) {
                        return const AppEmptyState(
                            icon: Icons.calculate_outlined,
                            title: 'Tidak ada booking aktif untuk estimasi');
                      }

                      return AdminCardGrid(
                        itemCount: activeBookings.length,
                        itemBuilder: (context, index) => AppFadeIn(
                          index: index,
                          child: (() {
                            final booking = activeBookings[index];
                            return _EstimasiCard(booking: booking);
                          })(),
                        ),
                      );
                    },
                  ))),
    );
  }
}

class _EstimasiCard extends StatelessWidget {
  final BookingModel booking;
  const _EstimasiCard({required this.booking});

  void _showEstimasiSheet(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final controller =
        TextEditingController(text: booking.estimatedCost.round().toString());
    final currencyFormat =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBg,
      // Tanpa ini tinggi sheet dibatasi dan tombol Simpan tertutup keyboard.
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (ctx) => AppControllerScope(
          controllers: [controller],
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Update Estimasi Biaya (${booking.vehiclePlat})',
                      style: context.text.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text(
                      'Layanan: ${booking.serviceName}${booking.serviceOption == null ? '' : ' • ${booking.serviceOption}'} • Kendaraan: ${booking.vehicleName}',
                      style: context.text.small
                          .copyWith(color: AppColors.textMuted)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: validateRupiah,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Estimasi Biaya Baru (Rp)',
                      hintText: 'contoh 350.000',
                      labelStyle: const TextStyle(color: AppColors.textMuted),
                      filled: true,
                      fillColor: AppColors.softBg,
                      border: OutlineInputBorder(
                          borderRadius: AppRadius.mdAll,
                          borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: AppPressable(
                        child: ElevatedButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final newCost = parseRupiah(controller.text);
                        if (newCost != null) {
                          try {
                            await BookingService.instance
                                .updateEstimatedCost(booking, newCost);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Estimasi biaya ${booking.vehiclePlat} diupdate ke ${currencyFormat.format(newCost)}'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                              Navigator.pop(ctx);
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(friendlyError(e,
                                        fallback:
                                            'Estimasi belum tersimpan. Coba lagi.')),
                                    backgroundColor: AppColors.danger),
                              );
                            }
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary),
                      child: Text('Simpan Estimasi',
                          style: context.text.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    )),
                  ),
                ],
              ),
            ),
          )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final displayId = booking.id.length > 10
        ? '#${booking.id.substring(0, 8)}...'
        : booking.id;

    return Container(
      padding: const EdgeInsets.all(16),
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
                child: Text(displayId,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyLarge.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    )),
              ),
              const SizedBox(width: 8),
              Text(currencyFormat.format(booking.estimatedCost),
                  style: context.text.body.copyWith(
                      fontWeight: FontWeight.bold, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
              '${booking.serviceName}${booking.serviceOption == null ? '' : ' • ${booking.serviceOption}'} - ${booking.vehicleName} (${booking.vehiclePlat})',
              style: context.text.body.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: AppPressable(
                child: ElevatedButton.icon(
              onPressed: () => _showEstimasiSheet(context),
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Edit Estimasi Biaya'),
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            )),
          ),
        ],
      ),
    );
  }
}
