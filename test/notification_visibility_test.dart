import 'dart:async';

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

  NotificationItem item(String id, String title) => NotificationItem(
        id: id,
        title: title,
        message: 'Pesan $title',
        createdAt: DateTime(2026, 12, 5),
        category: 'Info',
        isRead: false,
      );

  // Firestore belum mengirim data terbaru: daftar masih memuat kartu yang
  // digeser. Dulu ini memicu layar merah dari Dismissible.
  testWidgets('geser-hapus tidak crash walau data belum diperbarui',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final deleted = <String>[];
    final controller = StreamController<List<NotificationItem>>();
    addTearDown(controller.close);
    await tester.pumpWidget(MaterialApp(
      home: NotifikasiScreen(
        notificationsStream: controller.stream,
        deleteNotification: (id) async => deleted.add(id),
      ),
    ));
    final both = [item('n1', 'Servis selesai'), item('n2', 'Promo baru')];
    controller.add(both);
    await tester.pumpAndSettle();

    await tester.drag(find.text('Servis selesai'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    // Firestore mengirim ulang daftar yang masih memuat n1 (mis. perubahan
    // metadata) sebelum penghapusan dikonfirmasi server.
    controller.add(both);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(deleted, ['n1']);
    expect(find.text('Servis selesai'), findsNothing);
    expect(find.text('Promo baru'), findsOneWidget);
  });

  testWidgets('hapus ditolak server: kartu muncul lagi dengan pesan',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = StreamController<List<NotificationItem>>();
    addTearDown(controller.close);
    await tester.pumpWidget(MaterialApp(
      home: NotifikasiScreen(
        notificationsStream: controller.stream,
        deleteNotification: (_) async => throw Exception('ditolak'),
      ),
    ));
    controller.add([item('n1', 'Servis selesai')]);
    await tester.pumpAndSettle();

    await tester.drag(find.text('Servis selesai'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Servis selesai'), findsOneWidget);
    expect(find.text('Notifikasi belum terhapus. Coba lagi.'), findsOneWidget);
  });
}
