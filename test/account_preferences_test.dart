import 'package:auto_garage_201/screens/akun/alamat_saya_screen.dart';
import 'package:auto_garage_201/screens/akun/pengaturan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/local_test_fonts.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => configureLocalTestFonts(binding));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    InMemoryAddressRepository.clear();
  });

  testWidgets('addresses can be added, edited, deleted, and isolated per user',
      (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: AlamatSayaScreen(userId: 'user-a')));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada alamat tersimpan'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Rumah');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Jl. Merdeka No. 10',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Rumah'), findsOneWidget);
    expect(find.text('Jl. Merdeka No. 10'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
        const MaterialApp(home: AlamatSayaScreen(userId: 'user-a')));
    await tester.pumpAndSettle();
    expect(find.text('Rumah'), findsOneWidget);
    expect(find.text('Jl. Merdeka No. 10'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit alamat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Kantor');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Jl. Sudirman No. 5',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Kantor'), findsOneWidget);
    expect(find.text('Jl. Sudirman No. 5'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      const MaterialApp(home: AlamatSayaScreen(userId: 'user-b')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kantor'), findsNothing);
    expect(find.text('Belum ada alamat tersimpan'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: AlamatSayaScreen(userId: 'user-a')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus alamat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus alamat'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada alamat tersimpan'), findsOneWidget);
  });

  testWidgets('notification preference persists across screen rebuilds',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PengaturanScreen()));
    await tester.pumpAndSettle();

    final notificationSwitch = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(notificationSwitch.value, isTrue);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('notifications_enabled'), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MaterialApp(home: PengaturanScreen()));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
  });

  testWidgets('toggle notifikasi langsung berpindah dan tetap bisa diketuk',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PengaturanScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    final toggle = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(toggle.value, isFalse, reason: 'berpindah sebelum simpan selesai');
    expect(toggle.onChanged, isNotNull, reason: 'tidak dikunci selama simpan');
    await tester.pumpAndSettle();
  });

  testWidgets('setelah hapus akun berhasil, pengguna dibawa ke halaman masuk',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var deleted = 0;
    final router = GoRouter(initialLocation: '/pengaturan', routes: [
      GoRoute(
          path: '/pengaturan',
          builder: (_, __) => PengaturanScreen(
                deleteAccount: () async {
                  // Hapus akun di server butuh waktu.
                  await Future<void>.delayed(const Duration(seconds: 1));
                  deleted++;
                },
              )),
      GoRoute(
          path: '/sign-in',
          name: 'signIn',
          builder: (_, __) => const Text('HALAMAN MASUK')),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hapus Akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus akun'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(deleted, 1);
    expect(find.text('HALAMAN MASUK'), findsOneWidget);
  });
}
