import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_haptics.dart';

const double _iosBottomInset = 12;

class MainShell extends StatelessWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/status')) return 1;
    if (location.startsWith('/riwayat')) return 2;
    if (location.startsWith('/akun')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _calculateSelectedIndex(context);
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    final media = MediaQuery.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          if (selectedIndex != 0) {
            context.goNamed('home');
          } else {
            SystemNavigator.pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.softBg,
        body: child,
        // iOS: tinggi bawaan 80 ditambah area home indicator (34) membuat
        // ruang kosong lebar di bawah label. Menu dibuat 56 dan area bawah
        // dipangkas ke 12, label tetap di atas garis home indicator.
        // Jarak atas (notch/status bar) wajib nol: kalau terbawa, menu ikut
        // memberi ruang kosong setinggi notch di atas tombol.
        bottomNavigationBar: MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(
              top: 0,
              bottom: isIOS
                  ? media.padding.bottom.clamp(0, _iosBottomInset).toDouble()
                  : null,
            ),
            viewPadding: media.viewPadding.copyWith(
              top: 0,
              bottom: isIOS
                  ? media.viewPadding.bottom
                      .clamp(0, _iosBottomInset)
                      .toDouble()
                  : null,
            ),
          ),
          // Garis tipis supaya batas menu putih terlihat jelas dari latar
          // halaman yang abu-abu sangat muda.
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.outline)),
            ),
            child: NavigationBar(
              height: isIOS ? 56 : null,
              // Nama menu langsung di bawah sorotan ikon, tanpa celah ekstra.
              labelPadding: EdgeInsets.zero,
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) {
                if (index != selectedIndex) AppHaptics.selection();
                switch (index) {
                  case 0:
                    context.goNamed('home');
                    break;
                  case 1:
                    context.goNamed('serviceStatus');
                    break;
                  case 2:
                    context.goNamed('serviceHistory');
                    break;
                  case 3:
                    context.goNamed('account');
                    break;
                }
              },
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Beranda'),
                NavigationDestination(
                    icon: Icon(Icons.build_circle_outlined),
                    selectedIcon: Icon(Icons.build_circle_rounded),
                    label: 'Status'),
                NavigationDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history_rounded),
                    label: 'Riwayat'),
                NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Akun'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
