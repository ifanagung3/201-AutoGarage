import 'package:auto_garage_201/screens/akun/pengaturan_screen.dart';
import 'package:auto_garage_201/screens/notifikasi/notifikasi_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('notification switch persists and hides notification content',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MaterialApp(home: PengaturanScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('notifications_enabled'), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MaterialApp(home: NotifikasiScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi dinonaktifkan'), findsOneWidget);
    expect(find.text('Semua'), findsNothing);
  });
}
