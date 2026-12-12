import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../models/booking_draft.dart';
import '../../models/vehicle_model.dart';
import '../../services/vehicle_service.dart';
import '../../widgets/app_pressable.dart';
import '../../widgets/app_select_card.dart';
import '../../widgets/app_states.dart';
import 'widgets/booking_progress.dart';

/// Langkah 1 booking: memilih kendaraan yang akan diservis.
class BookingKendaraanScreen extends StatefulWidget {
  const BookingKendaraanScreen({super.key, this.initialDraft});

  /// Draf dari pintu masuk booking; layanan yang sudah dipilih ikut terbawa.
  final BookingDraft? initialDraft;

  @override
  State<BookingKendaraanScreen> createState() => _BookingKendaraanScreenState();
}

class _BookingKendaraanScreenState extends State<BookingKendaraanScreen> {
  String? _selectedVehicleId;

  @override
  void initState() {
    super.initState();
    _selectedVehicleId = widget.initialDraft?.vehicle?.id;
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('home');
    }
  }

  void _addVehicle() => context.pushNamed('accountVehicles');

  void _continue(VehicleModel vehicle) {
    context.pushNamed(
      'bookingService',
      extra: (widget.initialDraft ?? const BookingDraft())
          .copyWith(vehicle: vehicle),
    );
  }

  String _vehicleDetail(VehicleModel vehicle) => vehicle.year > 0
      ? 'Plat: ${vehicle.platNumber} • ${vehicle.year}'
      : 'Plat: ${vehicle.platNumber}';

  @override
  Widget build(BuildContext context) {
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
        body: StreamBuilder<List<VehicleModel>>(
          stream: VehicleService.instance.streamUserVehicles(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const AppErrorState(title: 'Kendaraan gagal dimuat');
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AppSkeletonList();
            }

            final vehicles = snapshot.data ?? [];
            if (vehicles.isEmpty) {
              return AppEmptyState(
                icon: Icons.directions_car_outlined,
                title: 'Belum Ada Kendaraan',
                message: 'Tambahkan kendaraan Anda untuk memudahkan booking.',
                actionLabel: 'Tambah Kendaraan',
                onAction: _addVehicle,
              );
            }

            final selected = vehicles.firstWhere(
              (vehicle) => vehicle.id == _selectedVehicleId,
              orElse: () => vehicles.first,
            );

            return SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      children: [
                        const BookingProgress(current: 1),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Pilih Kendaraan',
                                style: context.text.bodyLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _addVehicle,
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Tambah'),
                            ),
                          ],
                        ),
                        for (final vehicle in vehicles)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppSelectCard(
                              icon: Icons.directions_car_rounded,
                              title: '${vehicle.brand} ${vehicle.model}',
                              subtitle: _vehicleDetail(vehicle),
                              selected: vehicle.id == selected.id,
                              trailing: vehicle.id == selected.id
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.accentRed,
                                      size: 20,
                                    )
                                  : null,
                              onTap: () => setState(
                                () => _selectedVehicleId = vehicle.id,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: AppPressable(
                        child: ElevatedButton(
                          onPressed: () => _continue(selected),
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
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
