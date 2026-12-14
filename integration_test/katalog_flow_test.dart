import 'package:auto_garage_201/models/garage_service.dart';
import 'package:auto_garage_201/screens/service/katalog_layanan_screen.dart';
import 'package:auto_garage_201/screens/service/service_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';

/// Alur pengguna dari katalog layanan menuju detail layanan, dijalankan di
/// perangkat atau emulator sungguhan. Katalog dibaca dari asset bawaan
/// aplikasi (rootBundle), bukan data tiruan.
///
/// Rute dibuat sama dengan app_router.dart tanpa gerbang login, supaya tes
/// tidak bergantung pada akun dan project Firebase produksi.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pengguna membuka katalog lalu melihat detail Tune Up',
      (tester) async {
    final router = GoRouter(initialLocation: '/katalog', routes: [
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (_, __) => const Scaffold(body: Text('Beranda')),
      ),
      GoRoute(
        path: '/katalog',
        name: 'serviceCatalog',
        builder: (_, __) => const KatalogLayananScreen(),
      ),
      GoRoute(
        path: '/service/detail',
        name: 'serviceDetail',
        builder: (_, s) =>
            ServiceDetailScreen(service: s.extra as GarageService?),
      ),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    // Katalog dimuat dari assets/data/services.json.
    expect(find.text('Katalog Layanan'), findsOneWidget);
    expect(find.byKey(const ValueKey('katalog-list')), findsOneWidget);

    // Gulir sampai Tune Up terlihat, lalu buka detailnya.
    final tuneUp = find.byKey(const ValueKey('katalog-item-tune-up'));
    await tester.scrollUntilVisible(tuneUp, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(tuneUp);
    await tester.pumpAndSettle();

    expect(find.text('Detail Layanan'), findsOneWidget);
    expect(find.text('Tune Up'), findsWidgets);
    expect(find.text('Rp 300.000'), findsWidgets);

    // Kembali ke katalog.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Katalog Layanan'), findsOneWidget);
  });
}
