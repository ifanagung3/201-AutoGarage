import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_typography.dart';
import '../../../services/auth_service.dart';

/// Urutannya sama dengan indeks halaman di AdminShell.
const _destinations = [
  (
    route: 'adminDashboard',
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
  ),
  (
    route: 'adminBookings',
    label: 'Booking',
    icon: Icons.calendar_today_outlined,
    selectedIcon: Icons.calendar_month_rounded,
  ),
  (
    route: 'adminServices',
    label: 'Servis',
    icon: Icons.build_outlined,
    selectedIcon: Icons.build_circle_rounded,
  ),
  (
    route: 'adminCustomers',
    label: 'Data Pelanggan',
    icon: Icons.people_outline,
    selectedIcon: Icons.people_alt_rounded,
  ),
  (
    route: 'adminEstimates',
    label: 'Input Estimasi Biaya',
    icon: Icons.calculate_outlined,
    selectedIcon: Icons.calculate_rounded,
  ),
  (
    route: 'adminPromos',
    label: 'Kelola Kode Promo',
    icon: Icons.local_offer_outlined,
    selectedIcon: Icons.local_offer_rounded,
  ),
];

/// Halaman mulai sini ada di menu "Lainnya" pada tampilan HP.
const _firstOtherIndex = 3;

/// Menu Admin di layar lebar, pengganti menu bawah di HP.
class AdminSidebar extends StatelessWidget {
  const AdminSidebar({super.key, required this.currentIndex});

  final int currentIndex;

  static const double _width = 272;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.darkNavy,
        child: SafeArea(
          right: false,
          child: SizedBox(
            width: _width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Brand(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final (index, item) in _destinations.indexed) ...[
                        if (index == _firstOtherIndex) const _GroupLabel(),
                        _SidebarTile(
                          label: item.label,
                          icon: index == currentIndex
                              ? item.selectedIcon
                              : item.icon,
                          selected: index == currentIndex,
                          onTap: () => context.goNamed(item.route),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: _SidebarTile(
                    label: 'Keluar Admin',
                    icon: Icons.logout_rounded,
                    onTap: () async {
                      await AuthService.instance.signOut();
                      if (context.mounted) context.goNamed('signIn');
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.admin_panel_settings_rounded,
                  color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '201 Auto Garage',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.body.copyWith(
                        fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    'Mode Admin',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.small
                        .copyWith(color: AppColors.textSubtle),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text('Lainnya',
            style: context.text.small.copyWith(color: AppColors.textSubtle)),
      );
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accentRed : AppColors.textSubtle;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        selected: selected,
        selectedTileColor: AppColors.accentRed.withValues(alpha: 0.18),
        focusColor: Colors.white.withValues(alpha: 0.16),
        hoverColor: Colors.white.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        leading: Icon(icon, color: color, size: 22),
        title: Text(
          label,
          style: context.text.body.copyWith(
            color: selected ? Colors.white : color,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
