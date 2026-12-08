import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/vehicle_model.dart';
import '../../services/vehicle_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../core/theme/app_haptics.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_confirm_sheet.dart';
import '../../widgets/app_controller_scope.dart';
import 'package:flutter/services.dart';
import '../../core/utils/input_rules.dart';

class KendaraanSayaScreen extends StatefulWidget {
  const KendaraanSayaScreen(
      {super.key, this.registration = false, this.vehiclesStream});

  final bool registration;

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<VehicleModel>>? vehiclesStream;

  @override
  State<KendaraanSayaScreen> createState() => _KendaraanSayaScreenState();
}

class _KendaraanSayaScreenState extends State<KendaraanSayaScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.registration) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showVehicleDialog();
      });
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(widget.registration ? 'completeProfile' : 'account');
    }
  }

  void _showVehicleDialog({VehicleModel? vehicle}) {
    final isEditing = vehicle != null;
    final brandController = TextEditingController(text: vehicle?.brand ?? '');
    final modelController = TextEditingController(text: vehicle?.model ?? '');
    final platController =
        TextEditingController(text: vehicle?.platNumber ?? '');
    // Kendaraan baru dimulai kosong; angka contoh yang lupa diganti akan
    // ikut tersimpan dan mengacaukan estimasi biaya.
    final yearController = TextEditingController(
        text: vehicle == null || vehicle.year <= 0 ? '' : '${vehicle.year}');
    final kmController =
        TextEditingController(text: vehicle?.kilometer.toString() ?? '');

    final formKey = GlobalKey<FormState>();
    bool isSaving = false;
    // Use current year + 1 so the limit never goes stale.
    final maxYear = DateTime.now().year + 1;

    showModalBottomSheet(
      isDismissible: false,
      enableDrag: false,
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => AppControllerScope(
          controllers: [
            brandController,
            modelController,
            platController,
            yearController,
            kmController,
          ],
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                  top: 24,
                  left: 24,
                  right: 24,
                ),
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isEditing
                                  ? 'Edit Kendaraan'
                                  : 'Tambah Kendaraan Baru',
                              style: context.text.title.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed:
                                  isSaving ? null : () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: brandController,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(InputLimits.brand)
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Merek Kendaraan (e.g. Toyota, Honda)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: modelController,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(InputLimits.model)
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Model (e.g. Avanza, Jazz, HRV)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: platController,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(InputLimits.plate)
                          ],
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Plat (e.g. B 1234 XYZ)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: yearController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Tahun',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Wajib diisi';
                                  }
                                  final y = int.tryParse(v);
                                  if (y == null || y < 1980 || y > maxYear) {
                                    return 'Tahun tidak valid';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: kmController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Kilometer',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Wajib diisi';
                                  }
                                  final km = int.tryParse(v);
                                  if (km == null ||
                                      km < 0 ||
                                      km > InputLimits.maxKm) {
                                    return 'KM tidak valid';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: AppPressable(
                              child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    setModalState(() => isSaving = true);

                                    try {
                                      if (isEditing) {
                                        await VehicleService.instance
                                            .updateVehicle(
                                          vehicleId: vehicle.id,
                                          brand: brandController.text.trim(),
                                          model: modelController.text.trim(),
                                          platNumber:
                                              platController.text.trim(),
                                          year: int.parse(
                                              yearController.text.trim()),
                                          kilometer: int.parse(
                                              kmController.text.trim()),
                                        );
                                      } else {
                                        await VehicleService.instance
                                            .addVehicle(
                                          brand: brandController.text.trim(),
                                          model: modelController.text.trim(),
                                          platNumber:
                                              platController.text.trim(),
                                          year: int.parse(
                                              yearController.text.trim()),
                                          kilometer: int.parse(
                                              kmController.text.trim()),
                                        );
                                      }

                                      if (ctx.mounted && mounted) {
                                        Navigator.pop(ctx);
                                        if (widget.registration) {
                                          context.goNamed('home');
                                          return;
                                        }
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(isEditing
                                                ? 'Kendaraan berhasil diperbarui!'
                                                : 'Kendaraan berhasil ditambahkan!'),
                                            backgroundColor: AppColors.success,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (ctx.mounted) {
                                        setModalState(() => isSaving = false);
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(
                                            content: Text(friendlyError(e,
                                                fallback:
                                                    'Kendaraan belum tersimpan. Coba lagi.')),
                                            backgroundColor: AppColors.danger,
                                          ),
                                        );
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.mdAll,
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isEditing
                                        ? 'Simpan Perubahan'
                                        : 'Tambah Kendaraan',
                                    style: context.text.bodyLarge.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          )),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          )),
    );
  }

  Future<void> _showDeleteDialog(VehicleModel vehicle) async {
    final confirmed = await showAppConfirmSheet(
      context,
      title: 'Hapus kendaraan?',
      message:
          '${vehicle.brand} ${vehicle.model} (${vehicle.platNumber}) akan dihapus dari garasi Anda.',
      confirmLabel: 'Hapus kendaraan',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    AppHaptics.destructive();
    try {
      await VehicleService.instance.deleteVehicle(vehicle.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kendaraan berhasil dihapus!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e,
                fallback: 'Kendaraan belum terhapus. Coba lagi.')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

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
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          backgroundColor: AppColors.cardBg,
          elevation: 0,
          title: Text(
            widget.registration ? 'Daftarkan Kendaraan Anda' : 'Kendaraan Saya',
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
            child: AppRefresh(
                builder: (_) => StreamBuilder<List<VehicleModel>>(
                      stream: widget.vehiclesStream ??
                          VehicleService.instance.streamUserVehicles(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const AppSkeletonList();
                        }

                        if (snapshot.hasError) {
                          return const AppErrorState(
                              title: 'Kendaraan gagal dimuat');
                        }

                        final vehicles = snapshot.data ?? [];

                        if (vehicles.isEmpty) {
                          return AppEmptyState(
                              icon: Icons.directions_car_outlined,
                              title: 'Belum Ada Kendaraan',
                              message:
                                  'Tambahkan kendaraan Anda untuk memudahkan booking.',
                              actionLabel: 'Tambah Kendaraan',
                              onAction: () => _showVehicleDialog());
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.all(20),
                          itemCount: vehicles.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) => AppFadeIn(
                            index: index,
                            child: (() {
                              final vehicle = vehicles[index];
                              return Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.lgAll,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.1),
                                          borderRadius: AppRadius.mdAll,
                                        ),
                                        child: const Icon(
                                          Icons.directions_car_rounded,
                                          color: AppColors.primary,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${vehicle.brand} ${vehicle.model}',
                                              style: context.text.bodyLarge
                                                  .copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              vehicle.year > 0
                                                  ? 'Plat: ${vehicle.platNumber} • ${vehicle.year}'
                                                  : 'Plat: ${vehicle.platNumber}',
                                              style: context.text.body.copyWith(
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            Text(
                                              '${vehicle.kilometer} km',
                                              style:
                                                  context.text.small.copyWith(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            color: AppColors.primary),
                                        onPressed: () => _showVehicleDialog(
                                            vehicle: vehicle),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: AppColors.primary),
                                        onPressed: () =>
                                            _showDeleteDialog(vehicle),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            })(),
                          ),
                        );
                      },
                    ))),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showVehicleDialog(),
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text('Tambah',
              style: context.text.body
                  .copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
