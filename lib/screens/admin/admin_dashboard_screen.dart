import 'dart:math' as math;
import 'admin_dashboard_wide.dart';
import 'widgets/admin_data_error.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_refresh.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen(
      {super.key, this.statsStream, this.activeBookings});

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<DashboardStats>? statsStream;

  /// Untuk tes; hanya dipakai tampilan lebar.
  final Stream<List<BookingModel>>? activeBookings;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // Disimpan di State supaya mengubah ukuran jendela tidak menghitung ulang
  // ringkasan di server.
  late Stream<DashboardStats> _stats = _statsStream();

  Stream<DashboardStats> _statsStream() =>
      widget.statsStream ?? BookingService.instance.streamDashboardStats();

  @override
  Widget build(BuildContext context) {
    final currencyFormat =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    final isWide = AppBreakpoints.isAdminWide(context);

    return Scaffold(
      backgroundColor: AppColors.softBg,
      appBar: isWide
          ? AppBar(
              backgroundColor: AppColors.cardBg,
              elevation: 0,
              title: Text('Dashboard',
                  style: context.text.title.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            )
          : null,
      body: SafeArea(
        child: AppRefresh(
            onResubscribe: () => setState(() => _stats = _statsStream()),
            builder: (_) => StreamBuilder<DashboardStats>(
                  stream: _stats,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return const AdminDataError();

                    final stats = snapshot.data;
                    if (stats == null) return const AppLoadingView();

                    if (isWide) {
                      return AdminDashboardWide(
                          stats: stats, activeBookings: widget.activeBookings);
                    }

                    final totalCount = stats.total;
                    final pendingCount = stats.pending;
                    final activeCount = stats.processing;
                    final completedCount = stats.completed;
                    final totalRevenue = stats.revenue;

                    return CustomScrollView(
                      slivers: [
                        // Header Bar
                        SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.darkNavy,
                              borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(AppRadius.xl)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                    child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.2),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                          Icons.admin_panel_settings_rounded,
                                          color: AppColors.primary,
                                          size: 28),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                        child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '201 Auto Garage',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.text.title.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          'Dashboard Control Center',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.text.small.copyWith(
                                            color: AppColors.textSubtle,
                                          ),
                                        ),
                                      ],
                                    )),
                                  ],
                                )),
                                IconButton(
                                  icon: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.15),
                                      borderRadius: AppRadius.mdAll,
                                    ),
                                    child: const Icon(Icons.logout_rounded,
                                        color: AppColors.primary, size: 20),
                                  ),
                                  tooltip: 'Keluar Admin',
                                  onPressed: () async {
                                    await AuthService.instance.signOut();
                                    if (context.mounted) {
                                      context.goNamed('signIn');
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Main Content Body
                        SliverPadding(
                          padding: const EdgeInsets.all(20),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              // Revenue Header Banner
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColors.danger,
                                      AppColors.primaryDark,
                                      AppColors.dangerDark
                                    ],
                                  ),
                                  borderRadius: AppRadius.xlAll,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.danger
                                          .withValues(alpha: 0.3),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Wrap: badge turun ke baris baru bila
                                    // teks besar, bukan meluap ke kanan.
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        Text(
                                          'Pendapatan Servis Selesai',
                                          style: context.text.body.copyWith(
                                              color: Colors.white70,
                                              fontWeight: FontWeight.w500),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.2),
                                            borderRadius: AppRadius.mdAll,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.trending_up,
                                                  color: Colors.white,
                                                  size: 14),
                                              const SizedBox(width: 4),
                                              Text('Terverifikasi',
                                                  style: context.text.small
                                                      .copyWith(
                                                          color: Colors.white,
                                                          fontWeight:
                                                              FontWeight.bold)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    // Nominal besar mengecil, bukan terpotong.
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        currencyFormat.format(totalRevenue),
                                        style: context.text.display.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Akumulasi dari $completedCount transaksi servis yang berstatus Selesai',
                                      style: context.text.small.copyWith(
                                          color: Colors.white
                                              .withValues(alpha: 0.85)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Section Title — use textPrimary, background is softBg (light)
                              Text(
                                'Ringkasan Booking Real-Time',
                                style: context.text.bodyLarge.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 14),

                              // 2x2 Grid of Stat Cards
                              // Tinggi kartu ikut ukuran teks pengguna, supaya
                              // teks besar tidak terpotong.
                              GridView(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: _StatCard.heightFor(
                                      MediaQuery.textScalerOf(context)),
                                ),
                                children: [
                                  _StatCard(
                                      title: 'Total Booking',
                                      value: totalCount.toString(),
                                      icon: Icons.book_online_rounded,
                                      color: AppColors.primary),
                                  _StatCard(
                                      title: 'Menunggu',
                                      value: pendingCount.toString(),
                                      icon: Icons.pending_actions_rounded,
                                      color: AppColors.warning),
                                  _StatCard(
                                      title: 'Sedang Proses',
                                      value: activeCount.toString(),
                                      icon: Icons.build_circle_rounded,
                                      color: AppColors.categoryCyan),
                                  _StatCard(
                                      title: 'Selesai',
                                      value: completedCount.toString(),
                                      icon: Icons.check_circle_rounded,
                                      color: AppColors.success),
                                ],
                              ),
                              const SizedBox(height: 24),

                              // Menu Pintas Grid — use textPrimary
                              Text(
                                'Akses Pintas Pengelolaan',
                                style: context.text.bodyLarge.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 14),

                              Row(
                                children: [
                                  Expanded(
                                    child: _ShortcutTile(
                                      title: 'Input Estimasi',
                                      subtitle: 'Hitung Biaya',
                                      icon: Icons.calculate_rounded,
                                      color: AppColors.primary,
                                      onTap: () =>
                                          context.goNamed('adminEstimates'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _ShortcutTile(
                                      title: 'Data Pelanggan',
                                      subtitle: 'Sync Profile',
                                      icon: Icons.people_alt_rounded,
                                      color: AppColors.primary,
                                      onTap: () =>
                                          context.goNamed('adminCustomers'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _ShortcutTile(
                                      title: 'Kelola Promo',
                                      subtitle: 'Diskon Bengkel',
                                      icon: Icons.local_offer_rounded,
                                      color: AppColors.categoryPink,
                                      onTap: () =>
                                          context.goNamed('adminPromos'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _ShortcutTile(
                                      title: 'Tahap Servis',
                                      subtitle: 'Update Progress',
                                      icon: Icons.speed_rounded,
                                      color: AppColors.success,
                                      onTap: () =>
                                          context.goNamed('adminServices'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 30),
                            ]),
                          ),
                        ),
                      ],
                    );
                  },
                )),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.title,
      required this.value,
      required this.icon,
      required this.color});

  /// Padding 32 + baris ikon/angka + jarak 8 + judul 2 baris.
  static double heightFor(TextScaler scaler) =>
      32 + math.max(38, scaler.scale(24) * 1.5) + 8 + scaler.scale(12) * 3;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    value,
                    style: context.text.headline.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.small.copyWith(
                color: AppColors.textMuted, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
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
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: context.text.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary)),
                  Text(subtitle,
                      style: context.text.small
                          .copyWith(color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
