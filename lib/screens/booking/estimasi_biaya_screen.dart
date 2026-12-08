import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_draft.dart';
import '../../models/garage_service.dart';
import '../../models/service_estimation_model.dart';
import '../../services/random_forest_service.dart';
import '../../services/garage_diagnostics.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_haptics.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';

class EstimasiBiayaScreen extends StatefulWidget {
  const EstimasiBiayaScreen({super.key});

  @override
  State<EstimasiBiayaScreen> createState() => _EstimasiBiayaScreenState();
}

class _EstimasiBiayaScreenState extends State<EstimasiBiayaScreen> {
  final _currencyFormat =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  String _selectedCategory = 'Servis Rutin';
  String _selectedVehicleType = 'MPV';
  int _selectedYear = 2020;
  int _kilometer = 35000;

  bool _replaceEngineOil = true;
  bool _replaceFilter = false;
  bool _replaceBrakePad = false;
  bool _replaceSparkPlugs = false;

  ServiceEstimationResult? _result;
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _debounceTimer;

  final List<String> _categories = [
    'Servis Rutin',
    'Tune Up',
    'AC Service',
    'Ganti Ban',
    'Kaki-kaki',
    'Overhaul Mesin',
  ];

  final List<String> _vehicleTypes = [
    'MPV',
    'SUV',
    'Sedan',
    'Hatchback',
    'City Car',
  ];

  @override
  void initState() {
    super.initState();
    final opened = Stopwatch()..start();
    GarageDiagnostics.log('calculator.open', {'build': 'customer-diag-1'});
    _calculateEstimation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      GarageDiagnostics.log('calculator.firstFrame', {
        'elapsedMs': opened.elapsedMilliseconds,
        'hasResult': _result != null,
        'loading': _isLoading,
        'hasError': _errorMessage != null,
      });
    });
  }

  @override
  void dispose() {
    GarageDiagnostics.log('calculator.close');
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _calculateEstimation() {
    try {
      final input = ServiceEstimationInput(
        category: _selectedCategory,
        vehicleType: _selectedVehicleType,
        year: _selectedYear,
        kilometer: _kilometer,
        replaceEngineOil: _replaceEngineOil,
        replaceFilter: _replaceFilter,
        replaceBrakePad: _replaceBrakePad,
        replaceSparkPlugs: _replaceSparkPlugs,
      );

      final result = GarageDiagnostics.measure(
        'calculator.compute',
        () => RandomForestService.instance.predictCost(input),
      );

      setState(() {
        _result = result;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = friendlyError(e,
            fallback:
                'Estimasi belum bisa dihitung. Periksa koneksi lalu coba lagi.');
      });
    }
  }

  void _calculateEstimationDebounced() {
    _debounceTimer?.cancel();
    _calculateEstimation();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = RandomForestService.instance.getModelMetrics();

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
            'Kalkulator Estimasi Biaya (Random Forest)',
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Info Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                      ),
                      borderRadius: AppRadius.lgAll,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Prediksi Biaya Berbasis Machine Learning',
                                style: context.text.body.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                metrics.rSquared == null
                                    ? 'Random Forest Regression • belum dievaluasi'
                                    : 'Random Forest Regression • R² ${metrics.rSquared!.toStringAsFixed(3)}',
                                style: context.text.small.copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Form Section
                  Material(
                    color: AppColors.cardBg,
                    borderRadius: AppRadius.lgAll,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Detail Kendaraan & Layanan',
                            style: context.text.bodyLarge.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Category Dropdown
                          Text(
                            'Jenis Layanan',
                            style: context.text.body
                                .copyWith(color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.softBg,
                              border: OutlineInputBorder(
                                borderRadius: AppRadius.mdAll,
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                            ),
                            items: _categories
                                .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c, style: context.text.body)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                _selectedCategory = val;
                                _calculateEstimation();
                              }
                            },
                          ),
                          const SizedBox(height: 16),

                          // Vehicle Type & Year Row
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Tipe Bodi',
                                        style: context.text.body.copyWith(
                                            color: AppColors.textMuted)),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<String>(
                                      initialValue: _selectedVehicleType,
                                      decoration: InputDecoration(
                                        filled: true,
                                        fillColor: AppColors.softBg,
                                        border: OutlineInputBorder(
                                          borderRadius: AppRadius.mdAll,
                                          borderSide: BorderSide.none,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 12),
                                      ),
                                      items: _vehicleTypes
                                          .map((v) => DropdownMenuItem(
                                              value: v,
                                              child: Text(v,
                                                  style: context.text.body)))
                                          .toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          _selectedVehicleType = val;
                                          _calculateEstimation();
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Tahun Pembuatan',
                                        style: context.text.body.copyWith(
                                            color: AppColors.textMuted)),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<int>(
                                      initialValue: _selectedYear,
                                      decoration: InputDecoration(
                                        filled: true,
                                        fillColor: AppColors.softBg,
                                        border: OutlineInputBorder(
                                          borderRadius: AppRadius.mdAll,
                                          borderSide: BorderSide.none,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 12),
                                      ),
                                      items: estimationYears(DateTime.now())
                                          .map((y) => DropdownMenuItem(
                                              value: y,
                                              child: Text(y.toString(),
                                                  style: context.text.body)))
                                          .toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          _selectedYear = val;
                                          _calculateEstimation();
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tipe kendaraan memengaruhi bobot estimasi; biaya akhir dikonfirmasi bengkel.',
                            style: context.text.small.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Kilometer Slider
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Jarak Tempuh (Kilometer)',
                                  style: context.text.body
                                      .copyWith(color: AppColors.textMuted)),
                              Text('${_kilometer.toString()} KM',
                                  style: context.text.body.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary)),
                            ],
                          ),
                          Slider(
                            value: _kilometer.toDouble(),
                            min: 5000,
                            max: 200000,
                            divisions: 39,
                            activeColor: AppColors.primary,
                            onChanged: (val) {
                              setState(() {
                                _kilometer = val.round();
                              });
                              _calculateEstimationDebounced();
                            },
                          ),
                          const SizedBox(height: 12),

                          // Spareparts Options
                          Text('Pilihan Komponen / Replacement',
                              style: context.text.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Oli Mesin Synth (4 Liter)',
                              style: context.text.body,
                              softWrap: true,
                            ),
                            value: _replaceEngineOil,
                            activeColor: AppColors.primary,
                            onChanged: (val) {
                              AppHaptics.selection();
                              setState(() {
                                _replaceEngineOil = val ?? false;
                              });
                              _calculateEstimation();
                            },
                          ),
                          CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Filter Oli & Filter Udara',
                              style: context.text.body,
                              softWrap: true,
                            ),
                            value: _replaceFilter,
                            activeColor: AppColors.primary,
                            onChanged: (val) {
                              AppHaptics.selection();
                              setState(() {
                                _replaceFilter = val ?? false;
                              });
                              _calculateEstimation();
                            },
                          ),
                          CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Kampas Rem (Brake Pad Set)',
                              style: context.text.body,
                              softWrap: true,
                            ),
                            value: _replaceBrakePad,
                            activeColor: AppColors.primary,
                            onChanged: (val) {
                              AppHaptics.selection();
                              setState(() {
                                _replaceBrakePad = val ?? false;
                              });
                              _calculateEstimation();
                            },
                          ),
                          CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Busi Iridium Set',
                              style: context.text.body,
                              softWrap: true,
                            ),
                            value: _replaceSparkPlugs,
                            activeColor: AppColors.primary,
                            onChanged: (val) {
                              AppHaptics.selection();
                              setState(() {
                                _replaceSparkPlugs = val ?? false;
                              });
                              _calculateEstimation();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Error Message Section
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(color: AppColors.dangerSoft),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.error_outline,
                                  color: AppColors.danger, size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: context.text.body.copyWith(
                                    color: AppColors.dangerDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: AppPressable(
                                child: ElevatedButton.icon(
                              onPressed: _calculateEstimation,
                              icon: const Icon(Icons.refresh, size: 18),
                              label:
                                  Text('Coba Lagi', style: context.text.body),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.smAll,
                                ),
                              ),
                            )),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Loading State
                  if (_isLoading && _result == null) ...[
                    Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        border: Border.all(color: AppColors.outline),
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: Column(
                        children: [
                          const CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.primary),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Menghitung estimasi biaya...',
                            style: context.text.body.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Results Section
                  if (_result != null) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Hasil Prediksi Estimasi',
                                  style: context.text.bodyLarge.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary)),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.softBg,
                                  borderRadius: AppRadius.smAll,
                                ),
                                child: Text(
                                  metrics.sampleCount == 0
                                      ? 'Belum dievaluasi'
                                      : '${metrics.sampleCount} data evaluasi',
                                  style: context.text.small.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),

                          // Estimated Price Display
                          Center(
                            child: Column(
                              children: [
                                Text('Estimasi Biaya Total',
                                    style: context.text.body
                                        .copyWith(color: AppColors.textMuted)),
                                const SizedBox(height: 4),
                                Text(
                                  _currencyFormat
                                      .format(_result!.estimatedCost),
                                  style: context.text.display.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rentang Estimasi: ${_currencyFormat.format(_result!.minCost)} - ${_currencyFormat.format(_result!.maxCost)}',
                                  style: context.text.small
                                      .copyWith(color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Cost Breakdown
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _CostDetailTile(
                                title: 'Biaya Jasa',
                                value:
                                    _currencyFormat.format(_result!.laborCost),
                                icon: Icons.engineering,
                              ),
                              _CostDetailTile(
                                title: 'Sparepart',
                                value: _currencyFormat
                                    .format(_result!.sparepartCost),
                                icon: Icons.extension,
                              ),
                              _CostDetailTile(
                                title: 'Durasi',
                                value:
                                    '${_result!.estimatedDurationMinutes} Mnt',
                                icon: Icons.timer,
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Model Evaluation Metrics Card
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.softBg,
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _MetricItem(
                                      label: 'MAPE',
                                      value: metrics.mape == null
                                          ? '—'
                                          : '${metrics.mape!.toStringAsFixed(2)}%',
                                    ),
                                    _MetricItem(
                                      label: 'R-Squared',
                                      value: metrics.rSquared
                                              ?.toStringAsFixed(3) ??
                                          '—',
                                    ),
                                    _MetricItem(
                                      label: 'RMSE',
                                      value: metrics.rmse == null
                                          ? '—'
                                          : _currencyFormat
                                              .format(metrics.rmse),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  metrics.sampleCount == 0
                                      ? 'Metrik belum tersedia; evaluasi memerlukan data biaya aktual.'
                                      : 'Dihitung dari ${metrics.sampleCount} sampel evaluasi.',
                                  textAlign: TextAlign.center,
                                  style: context.text.small.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Booking Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: AppPressable(
                          child: ElevatedButton(
                        onPressed: () {
                          // Bawa kategori yang dihitung ke pilihan layanan.
                          context.goNamed('bookingVehicle',
                              extra: BookingDraft(
                                  serviceName:
                                      serviceForEstimation(_selectedCategory)
                                          ?.name));
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.xlAll,
                          ),
                          elevation: 2,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Lanjut Booking Servis Ini',
                              style: context.text.bodyLarge.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward,
                                color: Colors.white, size: 20),
                          ],
                        ),
                      )),
                    ),
                    const SizedBox(height: 30),
                  ],
                ],
              ),
            )),
      ),
    );
  }
}

class _CostDetailTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _CostDetailTile({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(height: 4),
        Text(title,
            style: context.text.small.copyWith(color: AppColors.textMuted)),
        Text(value,
            style: context.text.body.copyWith(
                fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;

  const _MetricItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: context.text.small.copyWith(color: AppColors.textMuted)),
        Text(value,
            style: context.text.small.copyWith(
                fontWeight: FontWeight.bold, color: AppColors.primary)),
      ],
    );
  }
}

/// Tahun kendaraan di kalkulator: 20 tahun terakhir, mengikuti tahun berjalan.
List<int> estimationYears(DateTime now) =>
    List.generate(20, (index) => now.year - index);

/// Layanan katalog pertama untuk kategori kalkulator, untuk dipilihkan
/// otomatis saat lanjut booking.
GarageService? serviceForEstimation(String category) {
  for (final service in GarageServiceCatalog.services) {
    if (service.estimationCategory == category) return service;
  }
  return null;
}
