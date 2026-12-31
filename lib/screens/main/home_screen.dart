import 'dart:math' as math;
import '../../core/config/firebase_backend.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../models/garage_service.dart';
import '../../services/booking_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_card_hero.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.bookingsStream, this.displayName});

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<BookingModel>>? bookingsStream;
  final String? displayName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  late Stream<List<BookingModel>> _activeBookingsStream;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _activeBookingsStream = _bookings();
  }

  Stream<List<BookingModel>> _bookings() =>
      widget.bookingsStream ?? BookingService.instance.streamActiveBookings();

  void _refreshBookings() =>
      setState(() => _activeBookingsStream = _bookings());

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayName = (widget.displayName ??
            FirebaseBackend.auth.currentUser?.displayName ??
            '')
        .trim();
    final firstName =
        displayName.isEmpty ? 'Pelanggan' : displayName.split(' ').first;
    final featuredServices = [
      'Servis Berkala',
      'Tuning ECU & Remap Stage 1 / 2',
      'Overhaul Mesin (Turun Mesin)',
      'Ganti Oli Mesin & Transmisi',
    ].map(GarageServiceCatalog.findByName).whereType<GarageService>().toList();
    final services = (_query.isEmpty
            ? featuredServices
            : GarageServiceCatalog.services.where(
                (service) =>
                    service.name.toLowerCase().contains(_query.toLowerCase()),
              ))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.softBg,
      body: SafeArea(
        child: AppRefresh(
            onResubscribe: _refreshBookings,
            builder: (_) => CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          children: [
                            Image.asset(
                              'assets/images/201_auto_garage_brand_hd.png',
                              width: 54,
                              height: 54,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '201 AUTO GARAGE',
                                    style: context.text.body.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.25,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Booking mudah, layanan terpercaya',
                                    style: context.text.small.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Notifikasi',
                              onPressed: () => context.goNamed('notifications'),
                              icon:
                                  const Icon(Icons.notifications_none_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, $firstName',
                              style: context.text.titleLarge.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Mobil sehat, perjalanan lebih tenang.',
                              style: context.text.body.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  setState(() => _query = value.trim()),
                              style: context.text.body.copyWith(
                                color: AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Cari servis, remap, oli...',
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.accentRed,
                                ),
                                suffixIcon: _query.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Hapus pencarian',
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _query = '');
                                        },
                                        icon: const Icon(Icons.close_rounded),
                                      ),
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: StreamBuilder<List<BookingModel>>(
                          stream: _activeBookingsStream,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return InkWell(
                                onTap: () => context.goNamed('serviceStatus'),
                                borderRadius: AppRadius.lgAll,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: AppRadius.lgAll,
                                    border:
                                        Border.all(color: AppColors.outline),
                                  ),
                                  child: Text(
                                    'Status booking gagal dimuat. Buka Status Servis untuk mencoba lagi.',
                                    style: context.text.small.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              );
                            }
                            final booking = snapshot.data?.firstOrNull;
                            final isLoading = snapshot.connectionState ==
                                ConnectionState.waiting;
                            return InkWell(
                              onTap: () => context.goNamed(
                                booking == null
                                    ? 'bookingVehicle'
                                    : 'serviceStatus',
                              ),
                              borderRadius: AppRadius.lgAll,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: AppRadius.lgAll,
                                  border: Border.all(color: AppColors.outline),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: AppColors.accentRed
                                            .withValues(alpha: 0.1),
                                        borderRadius: AppRadius.mdAll,
                                      ),
                                      child: const Icon(
                                        Icons.event_note_rounded,
                                        color: AppColors.accentRed,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isLoading
                                                ? 'Memuat booking...'
                                                : booking == null
                                                    ? 'Belum ada booking aktif'
                                                    : 'Booking terdekat',
                                            style: context.text.body.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            isLoading
                                                ? 'Memeriksa jadwal servis Anda'
                                                : booking == null
                                                    ? 'Pilih layanan untuk mulai booking'
                                                    : '${booking.serviceName} • ${booking.status}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.text.small.copyWith(
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: InkWell(
                          onTap: () => context.goNamed('costEstimate'),
                          borderRadius: AppRadius.lgAll,
                          child: Ink(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.darkNavy,
                              borderRadius: AppRadius.lgAll,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentRed
                                        .withValues(alpha: 0.18),
                                    borderRadius: AppRadius.mdAll,
                                  ),
                                  child: const Icon(
                                    Icons.calculate_outlined,
                                    color: AppColors.accentRed,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Kalkulator Estimasi Biaya',
                                        style: context.text.body.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        'Perkiraan biaya sebelum ke bengkel',
                                        style: context.text.small.copyWith(
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _query.isEmpty
                                    ? 'Layanan Kami'
                                    : 'Hasil Pencarian',
                                style: context.text.title.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Flexible(
                              child: TextButton(
                                onPressed: () =>
                                    context.pushNamed('serviceCatalog'),
                                child: const Text(
                                  'Lihat semua',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (services.isEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: Text(
                            'Layanan tidak ditemukan.',
                            style: context.text.body
                                .copyWith(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        sliver: SliverGrid(
                          // Tinggi kartu ikut ukuran teks pengguna, bukan
                          // rasio lebar, supaya nama layanan tidak terpotong.
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            mainAxisExtent: _ServiceCard.heightFor(
                                MediaQuery.textScalerOf(context)),
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final service = services[index];
                              return _ServiceCard(
                                service: service,
                                onTap: () => context.pushNamed(
                                  'serviceDetail',
                                  extra: service,
                                ),
                              );
                            },
                            childCount: services.length,
                          ),
                        ),
                      ),
                  ],
                )),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onTap});

  final GarageService service;
  final VoidCallback onTap;

  /// Padding 28 + ikon 25 + jarak 10 + nama 2 baris + harga 1 baris.
  static double heightFor(TextScaler scaler) => math.max(
      136, 63 + scaler.scale(12) * 1.5 * 2 + scaler.scale(11) * 1.5 + 6);

  @override
  Widget build(BuildContext context) {
    return AppCardHero(
        tag: 'service-${service.name}',
        color: Colors.white,
        borderRadius: AppRadius.lgAll,
        child: Material(
          color: Colors.white,
          borderRadius: AppRadius.lgAll,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.lgAll,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.outline),
                borderRadius: AppRadius.lgAll,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(service.icon, size: 25, color: AppColors.accentRed),
                  const SizedBox(height: 8),
                  Text(
                    service.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.small.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    service.priceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentRed,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ));
  }
}
