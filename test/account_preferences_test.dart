import 'package:auto_garage_201/screens/akun/alamat_saya_screen.dart';
import 'package:auto_garage_201/screens/akun/pengaturan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
    await tester.tap(find.text('Hapus'));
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
}
