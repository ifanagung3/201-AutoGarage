import 'dart:async';

import 'package:auto_garage_201/models/garage_service.dart';
import 'package:auto_garage_201/screens/service/katalog_layanan_screen.dart';
import 'package:auto_garage_201/screens/service/service_detail_screen.dart';
import 'package:auto_garage_201/widgets/app_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/local_test_fonts.dart';

/// Katalog dan detail di dalam router kecil, sama seperti rute aplikasi.
Widget _app(Future<List<GarageService>> Function() load) {
  final router = GoRouter(initialLocation: '/katalog', routes: [
    GoRoute(
      path: '/home',
      name: 'home',
      builder: (_, __) => const Scaffold(body: Text('Beranda')),
    ),
    GoRoute(
      path: '/katalog',
      name: 'serviceCatalog',
      builder: (_, __) => KatalogLayananScreen(loadServices: load),
    ),
    GoRoute(
      path: '/service/detail',
      name: 'serviceDetail',
      builder: (_, s) =>
          ServiceDetailScreen(service: s.extra as GarageService?),
    ),
  ]);
  return MaterialApp.router(routerConfig: router);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => configureLocalTestFonts(binding));

  testWidgets('menampilkan skeleton selama memuat lalu daftar layanan',
      (tester) async {
    final completer = Completer<List<GarageService>>();
    await tester.pumpWidget(_app(() => completer.future));
    await tester.pump();

    expect(find.byType(AppSkeletonList), findsOneWidget);
    expect(find.byKey(const ValueKey('katalog-list')), findsNothing);

    completer.complete(GarageServiceCatalog.services);
    await tester.pumpAndSettle();

    expect(find.byType(AppSkeletonList), findsNothing);
    expect(find.byKey(const ValueKey('katalog-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('katalog-item-servis-berkala')),
        findsOneWidget);
    expect(find.text('Rp 350.000'), findsOneWidget);
  });

  testWidgets('katalog kosong menampilkan pesan kosong, bukan layar putih',
      (tester) async {
    await tester.pumpWidget(_app(() async => const []));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('katalog-empty')), findsOneWidget);
    expect(find.text('Belum Ada Layanan'), findsOneWidget);
  });

  testWidgets('gagal memuat menampilkan pesan ramah dan bisa dicoba lagi',
      (tester) async {
    var calls = 0;
    Future<List<GarageService>> load() async {
      calls++;
      if (calls == 1) throw const FormatException('json rusak');
      return GarageServiceCatalog.services;
    }

    await tester.pumpWidget(_app(load));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('katalog-error')), findsOneWidget);
    expect(find.text('Katalog gagal dimuat'), findsOneWidget);
    expect(find.textContaining('json rusak'), findsNothing);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.byKey(const ValueKey('katalog-list')), findsOneWidget);
  });

  testWidgets('mengetuk layanan membuka halaman detail layanan itu',
      (tester) async {
    await tester.pumpWidget(_app(() async => GarageServiceCatalog.services));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('katalog-item-servis-berkala')));
    await tester.pumpAndSettle();

    expect(find.text('Detail Layanan'), findsOneWidget);
    expect(find.text('Servis Berkala'), findsWidgets);
  });
}
