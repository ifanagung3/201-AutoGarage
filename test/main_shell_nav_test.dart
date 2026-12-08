import 'package:auto_garage_201/screens/main/main_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/local_test_fonts.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => configureLocalTestFonts(binding));

  Future<double> navHeight(WidgetTester tester, TargetPlatform platform) async {
    // iPhone 12: 390x844, notch atas 47 titik, home indicator 34 titik.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);

    final router = GoRouter(initialLocation: '/home', routes: [
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          for (final r in [
            'home',
            'serviceStatus',
            'serviceHistory',
            'account'
          ])
            GoRoute(
                path: r == 'home' ? '/home' : '/$r',
                name: r,
                builder: (_, __) => const SizedBox()),
        ],
      ),
    ]);
    await tester.pumpWidget(MaterialApp.router(
      theme: ThemeData(platform: platform),
      routerConfig: router,
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Akun'), findsOneWidget);
    return tester.getSize(find.byType(NavigationBar)).height;
  }

  testWidgets('menu bawah iOS tidak punya ruang kosong berlebih',
      (tester) async {
    // 56 untuk menu + 12 area home indicator (dipangkas dari 34).
    expect(await navHeight(tester, TargetPlatform.iOS), 56 + 12);
  });

  testWidgets('nama menu rapat di bawah ikon dan isi menu di tengah',
      (tester) async {
    await navHeight(tester, TargetPlatform.iOS);
    final nav = tester.getRect(find.byType(NavigationBar));
    final icon = tester.getRect(find.byIcon(Icons.home_rounded));
    final label = tester.getRect(find.text('Beranda'));
    // Sorotan ikon 32 titik (ikon 24 di tengahnya), nama langsung di bawahnya.
    expect(label.top - icon.bottom, 4);
    // Ruang di atas sorotan sama dengan di bawah nama (di luar area home).
    final topGap = (icon.top - 4) - nav.top;
    final bottomGap = (nav.bottom - 12) - label.bottom;
    expect(topGap, bottomGap);
  });

  testWidgets('menu iOS tidak overflow dengan huruf besar', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    expect(await navHeight(tester, TargetPlatform.iOS), 56 + 12);
  });

  testWidgets('Android tetap memakai tinggi standar Material', (tester) async {
    expect(await navHeight(tester, TargetPlatform.android), 80 + 34);
  });
}
