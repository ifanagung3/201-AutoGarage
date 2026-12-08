import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../models/booking_draft.dart';
import '../../models/garage_service.dart';
import '../../models/vehicle_model.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_select_card.dart';
import 'widgets/booking_progress.dart';

class BookingLayananScreen extends StatefulWidget {
  const BookingLayananScreen({super.key, this.initialDraft});

  final BookingDraft? initialDraft;

  @override
  State<BookingLayananScreen> createState() => _BookingLayananScreenState();
}

class _BookingLayananScreenState extends State<BookingLayananScreen> {
  VehicleModel? get _vehicle => widget.initialDraft?.vehicle;

  @override
  void initState() {
    super.initState();
    // Kendaraan dipilih di langkah 1; dibuka tanpa kendaraan, mulai dari sana.
    if (_vehicle == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.goNamed('bookingVehicle', extra: widget.initialDraft);
        }
      });
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('bookingVehicle', extra: widget.initialDraft);
    }
  }

  Future<void> _selectService(
      GarageService service, VehicleModel vehicle) async {
    String? option;
    if (service.options.isNotEmpty) {
      option = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih opsi ${service.name}',
                  style: context.text.title.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${service.priceLabel}. Harga final dikonfirmasi setelah pemeriksaan kendaraan.',
                  style: context.text.small.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                for (final item in service.options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.primarySoft,
                      child: Icon(
                        Icons.memory_rounded,
                        color: AppColors.accentRed,
                      ),
                    ),
                    title: Text(
                      item,
                      style: context.text.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).pop(item),
                  ),
              ],
            ),
          ),
        ),
      );
      if (option == null) return;
    }

    if (!mounted) return;
    // Draf baru, bukan copyWith: opsi ECU dari pilihan sebelumnya tidak boleh
    // ikut terbawa ke layanan lain (copyWith tidak bisa mengosongkannya).
    context.pushNamed(
      'bookingDate',
      extra: BookingDraft(
        serviceName: service.name,
        serviceOption: option,
        vehicle: vehicle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = _vehicle;
    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Booking Servis'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _handleBack,
          ),
        ),
        body: vehicle == null
            ? const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  const BookingProgress(current: 2),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pilih Layanan',
                          style: context.text.bodyLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const Text(
                        'Harga mulai',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final group in GarageServiceCatalog.services
                      .map((service) => service.group)
                      .toSet()) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        group,
                        style: context.text.body.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    for (final service in GarageServiceCatalog.services
                        .where((service) => service.group == group))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppSelectCard(
                          icon: service.icon,
                          title: service.name,
                          subtitle: service.description,
                          footer: _ServicePrice(service: service),
                          selected:
                              widget.initialDraft?.serviceName == service.name,
                          onTap: () => _selectService(service, vehicle),
                        ),
                      ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Harga dan catatan harga di bawah keterangan layanan.
class _ServicePrice extends StatelessWidget {
  const _ServicePrice({required this.service});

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
