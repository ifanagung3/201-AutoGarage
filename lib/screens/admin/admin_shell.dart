import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_haptics.dart';
import 'widgets/admin_sidebar.dart';

class AdminShell extends StatefulWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  DateTime? _lastPressedAt;

  int _currentIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/admin/booking')) return 1;
    if (location.startsWith('/admin/servis')) return 2;
    if (location.startsWith('/admin/pelanggan')) return 3;
    if (location.startsWith('/admin/estimasi')) return 4;
    if (location.startsWith('/admin/promo')) return 5;
    return 0;
  }

  void _showMoreMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        // Bisa di-scroll: di HP landscape tinggi sheet terbatas.
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Fitur Admin Lainnya',
                style: context.text.title.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.15),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child:
                      const Icon(Icons.people_outline, color: AppColors.info),
                ),
                title: Text('Data Pelanggan',
                    style: context.text.body.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: Text('Lihat daftar dan riwayat pelanggan',
                    style: context.text.small.copyWith(
                      color: AppColors.textSubtle,
                    )),
                onTap: () {
                  Navigator.pop(ctx);
                  context.goNamed('adminCustomers');
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child:
                      const Icon(Icons.attach_money, color: AppColors.primary),
                ),
                title: Text('Input Estimasi Biaya',
                    style: context.text.body.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: Text('Kelola dan sesuaikan estimasi biaya servis',
                    style: context.text.small.copyWith(
                      color: AppColors.textSubtle,
                    )),
                onTap: () {
                  Navigator.pop(ctx);
                  context.goNamed('adminEstimates');
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.categoryPink.withValues(alpha: 0.15),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: const Icon(Icons.local_offer,
                      color: AppColors.categoryPink),
                ),
                title: Text('Kelola Kode Promo',
                    style: context.text.body.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: Text('Tambah dan atur diskon promo pelanggan',
                    style: context.text.small.copyWith(
                      color: AppColors.textSubtle,
                    )),
                onTap: () {
                  Navigator.pop(ctx);
                  context.goNamed('adminPromos');
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentIndex(context);
    final isWide = AppBreakpoints.isAdminWide(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;

        if (currentIndex != 0) {
          context.goNamed('adminDashboard');
          return;
        }

        final now = DateTime.now();
        if (_lastPressedAt == null ||
            now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
          _lastPressedAt = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Tekan sekali lagi untuk keluar dari Mode Admin',
                style: context.text.body.copyWith(color: Colors.white),
              ),
              backgroundColor: AppColors.primary,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.softBg,
        // Row yang sama di kedua ukuran, supaya halaman yang terbuka (isian
        // cari, tab) tidak dibuat ulang saat jendela diubah ukurannya.
        body: Row(
          children: [
            if (isWide) AdminSidebar(currentIndex: currentIndex),
            Expanded(key: const ValueKey('adminBody'), child: widget.child),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            : Container(
                decoration: BoxDecoration(
                  color: AppColors.darkNavy,
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 1,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    indicatorColor: AppColors.accentRed.withValues(alpha: 0.18),
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return context.text.small.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.accentRed);
                      }
                      return context.text.small
                          .copyWith(color: AppColors.textSubtle);
                    }),
                    iconTheme: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return const IconThemeData(
                            color: AppColors.accentRed, size: 24);
                      }
                      return IconThemeData(
                          color: AppColors.textSubtle, size: 22);
                    }),
                  ),
                  child: NavigationBar(
                    height: 68,
                    backgroundColor: AppColors.darkNavy,
                    selectedIndex: currentIndex > 3 ? 3 : currentIndex,
                    onDestinationSelected: (index) {
                      if (index != currentIndex) AppHaptics.selection();
                      switch (index) {
                        case 0:
                          context.goNamed('adminDashboard');
                          break;
                        case 1:
                          context.goNamed('adminBookings');
                          break;
                        case 2:
                          context.goNamed('adminServices');
                          break;
                        case 3:
                          _showMoreMenu(context);
                          break;
                      }
                    },
                    destinations: [
                      const NavigationDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        selectedIcon: Icon(Icons.dashboard_rounded),
                        label: 'Dashboard',
                      ),
                      const NavigationDestination(
                        icon: Icon(Icons.calendar_today_outlined),
                        selectedIcon: Icon(Icons.calendar_month_rounded),
                        label: 'Booking',
                      ),
                      const NavigationDestination(
                        icon: Icon(Icons.build_outlined),
                        selectedIcon: Icon(Icons.build_circle_rounded),
                        label: 'Servis',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.grid_view_rounded,
                            color: currentIndex > 2
                                ? AppColors.accentRed
                                : AppColors.textSubtle),
                        selectedIcon: const Icon(Icons.grid_view_rounded,
                            color: AppColors.accentRed),
                        label: 'Lainnya',
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
