import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../services/booking_service.dart';
import '../../services/random_forest_service.dart';
import '../../models/booking_draft.dart';
import '../../models/garage_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_haptics.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';
import '../../core/utils/input_rules.dart';

class BookingKonfirmasiScreen extends StatefulWidget {
  const BookingKonfirmasiScreen({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingKonfirmasiScreen> createState() =>
      _BookingKonfirmasiScreenState();
}

class _BookingKonfirmasiScreenState extends State<BookingKonfirmasiScreen> {
  final _notesController = TextEditingController();

  bool _isLoading = false;

  /// Prediksi Random Forest; null bila layanan atau kendaraan belum dipilih.
  Future<double?>? _prediction;

  /// Angka yang sudah tampil; ikut disimpan bersama booking.
  double? _predictedCost;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.draft.vehicle;
    if (_service == null || vehicle == null) return;
    _prediction = RandomForestService.instance.predictViaApi(
      carBrand: vehicle.brand,
      carModel: vehicle.model,
      carYear: vehicle.year,
      serviceName: _service!.name,
      mileage: vehicle.kilometer,
    )..then((cost) => _predictedCost = cost);
  }

  GarageService? get _service =>
      GarageServiceCatalog.findByName(widget.draft.serviceName);

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('bookingTime', extra: widget.draft);
    }
  }

  Future<void> _submitBooking() async {
    final service = _service;
    final vehicle = widget.draft.vehicle;
    if (service == null || vehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih layanan dan kendaraan terlebih dahulu.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await BookingService.instance.createBooking(
        vehicleName: '${vehicle.brand} ${vehicle.model}',
        vehiclePlat: vehicle.platNumber,
        vehicleYear: vehicle.year,
        vehicleKm: vehicle.kilometer,
        serviceName: widget.draft.serviceName!,
        serviceOption: widget.draft.serviceOption,
        bookingDate: widget.draft.bookingDate!,
        bookingTime: '${widget.draft.bookingTime} WIB',
        estimatedCost: service.basePrice.toDouble(),
        predictedCost: _predictedCost,
        notes: _notesController.text.trim(),
      );

      if (mounted) {
        AppHaptics.success();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Booking berhasil disimpan!',
              style: context.text.body,
            ),
            backgroundColor: AppColors.success,
          ),
        );
        context.goNamed('bookingSuccess', extra: widget.draft);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is BookingRejectedException
                ? e.message
                : friendlyError(e,
                    fallback:
                        'Booking belum tersimpan. Coba lagi sebentar lagi.')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = _service;
    final vehicle = widget.draft.vehicle;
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
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          backgroundColor: AppColors.cardBg,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: Text(
            'Konfirmasi Booking',
            style: context.text.title.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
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
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Catalog price.
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.receipt_long_outlined,
                                      color: AppColors.primary, size: 22),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Harga layanan',
                                    style: context.text.body.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            _DetailRow(
                              label: 'Harga katalog',
                              value: service?.priceLabel ??
                                  'Layanan belum dipilih',
                              isHighlight: true,
                            ),
                            if (service?.priceNote != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                service!.priceNote!,
                                style: context.text.small.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                            if (_prediction != null) ...[
                              const Divider(height: 20),
                              _PredictionRow(prediction: _prediction!),
                            ],
                            if (widget.draft.serviceOption != null) ...[
                              const Divider(height: 20),
                              Text(
                                'Harga final ${widget.draft.serviceOption} dikonfirmasi setelah pemeriksaan kendaraan.',
                                style: context.text.small.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Detail Booking Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: AppRadius.lgAll,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Detail Jadwal & Kendaraan',
                              style: context.text.bodyLarge.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const Divider(height: 20),
                            _DetailRow(
                                label: 'Layanan',
                                value: widget.draft.serviceName ?? '-'),
                            if (widget.draft.serviceOption != null) ...[
                              const SizedBox(height: 10),
                              _DetailRow(
                                label: 'Opsi',
                                value: widget.draft.serviceOption!,
                              ),
                            ],
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'Kendaraan',
                              value: vehicle == null
                                  ? 'Pilih kendaraan terlebih dahulu'
                                  : vehicle.fullName,
                            ),
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'Nomor Polisi',
                              value: vehicle?.platNumber ?? '-',
                            ),
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'Jarak Tempuh',
                              value: vehicle == null
                                  ? '-'
                                  : '${vehicle.kilometer} KM',
                            ),
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'Tanggal',
                              value: widget.draft.bookingDate == null
                                  ? '-'
                                  : DateFormat('d MMMM y', 'id_ID')
                                      .format(widget.draft.bookingDate!),
                            ),
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'Waktu',
                              value: widget.draft.bookingTime == null
                                  ? '-'
                                  : '${widget.draft.bookingTime} WIB',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Notes Input Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: AppRadius.lgAll,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Catatan Keluhan (Opsional)',
                              style: context.text.body.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _notesController,
                              maxLines: 3,
                              maxLength: InputLimits.notes,
                              style: context.text.body,
                              decoration: InputDecoration(
                                hintText:
                                    'Contoh: Suara mesin agak kasar saat RPM rendah',
                                hintStyle: context.text.body.copyWith(
                                  color: AppColors.textSubtle,
                                ),
                                filled: true,
                                fillColor: AppColors.softBg,
                                border: OutlineInputBorder(
                                  borderRadius: AppRadius.mdAll,
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom Submit Button
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: AppPressable(
                        child: ElevatedButton(
                      onPressed: _isLoading ||
                              !widget.draft.isComplete ||
                              widget.draft.vehicle == null
                          ? null
                          : _submitBooking,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.xlAll,
                        ),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              'Konfirmasi Booking',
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

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }
}

/// Prediksi biaya akhir dari model Random Forest, di samping harga katalog.
class _PredictionRow extends StatelessWidget {
  const _PredictionRow({required this.prediction});

  final Future<double?> prediction;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<double?>(
      future: prediction,
      builder: (context, snapshot) {
        final cost = snapshot.data;
        final isWaiting = snapshot.connectionState != ConnectionState.done;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(
              label: 'Estimasi total',
              value: isWaiting
                  ? 'Menghitung...'
                  : cost == null
                      ? 'Belum tersedia'
                      : NumberFormat.currency(
                              locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
                          .format(cost),
            ),
            const SizedBox(height: 6),
            Text(
              !isWaiting && cost == null
                  ? 'Booking tetap bisa dikonfirmasi dengan harga katalog.'
                  : 'Prediksi Random Forest untuk jasa dan suku cadang, '
                      'dilatih dari data bengkel lain. Biaya akhir ditentukan '
                      'setelah pemeriksaan.',
              style: context.text.small.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlight;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.text.body.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: context.text.body.copyWith(
              fontSize: isHighlight ? 15 : 13,
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.w600,
              color: isHighlight ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
