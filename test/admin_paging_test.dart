import 'package:auto_garage_201/models/booking_model.dart';
import 'package:auto_garage_201/screens/admin/admin_booking_screen.dart';
import 'package:auto_garage_201/screens/admin/admin_dashboard_screen.dart';
import 'package:auto_garage_201/screens/admin/admin_pelanggan_screen.dart';
import 'package:auto_garage_201/services/booking_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/local_test_fonts.dart';

BookingModel _booking(String id, String status, int daysAgo) =>
    BookingModel.fromFirestore({
      'userId': 'u',
      'userName': 'Pelanggan $id',
      'vehicleName': 'Avanza',
      'vehiclePlat': 'B $id',
      'vehicleYear': 2020,
      'vehicleKm': 1000,
      'serviceName': 'Servis Berkala',
      'bookingDate': DateTime(2026, 12, 1),
      'bookingTime': '09:00 WIB',
      'estimatedCost': 350000,
      'status': status,
      'currentStep': 1,
      'totalSteps': 5,
      'createdAt': DateTime(2026, 12, 4).subtract(Duration(days: daysAgo)),
    }, id);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    configureLocalTestFonts(binding);
    await initializeDateFormatting('id_ID');
  });

  test('gabungan booking aktif dan halaman terbaru tanpa duplikat', () {
    final active = [_booking('A', BookingStatus.inProgress, 1)];
    final recent = [
      _booking('A', BookingStatus.waiting, 1),
      _booking('B', BookingStatus.completed, 0),
      _booking('C', BookingStatus.completed, 3),
    ];
    final merged = mergeAdminBookings(active, recent);
    expect(merged.map((b) => b.id), ['B', 'A', 'C']);
    // Versi dari daftar aktif yang dipakai.
    expect(merged[1].status, BookingStatus.inProgress);
  });

  testWidgets(
      'booking aktif lama tetap tampil dan muat lebih banyak hanya membaca halaman baru',
      (tester) async {
    var firstPageListens = 0;
    final cursors = <String>[];
    // Server: S0..S119 riwayat. Halaman kedua juga memuat satu booking aktif
    // (sudah tampil lewat daftar aktif) yang tetap menggeser kursor.
    final server = [
      for (var i = 0; i < 120; i++)
        i == 70
            ? _booking('AKTIF70', BookingStatus.inProgress, i)
            : _booking('S$i', BookingStatus.completed, i),
    ];
    await tester.pumpWidget(MaterialApp(
      home: AdminBookingScreen(
        // Booking aktif ini 400 hari lalu: di luar halaman booking terbaru.
        activeBookings: () =>
            Stream.value([_booking('LAMA', BookingStatus.waiting, 400)]),
        recentBookings: () {
          firstPageListens++;
          return Stream.value(server.take(adminPageSize).toList());
        },
        olderBookings: (after) async {
          cursors.add(after.id);
          final start = server.indexWhere((b) => b.id == after.id) + 1;
          return server.skip(start).take(adminPageSize).toList();
        },
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Menunggu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('[B LAMA]'), findsOneWidget);

    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    for (var page = 0; page < 2; page++) {
      await tester.scrollUntilVisible(find.text('Muat lebih banyak'), 600,
          scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Muat lebih banyak'));
      await tester.pumpAndSettle();
    }
    // Tiap tekan melanjutkan dari booking terakhir yang dibaca, dan halaman
    // pertama tidak didengarkan ulang.
    expect(cursors, ['S49', 'S99']);
    expect(firstPageListens, 1);
    // Halaman terakhir tidak penuh: semua sudah dimuat.
    await tester.scrollUntilVisible(find.textContaining('[B S119]'), 600,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Muat lebih banyak'), findsNothing);
    expect(find.textContaining('[B AKTIF70]'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol muat lebih banyak hilang bila semua data sudah dimuat',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AdminBookingScreen(
        activeBookings: () => Stream.value(const []),
        recentBookings: () =>
            Stream.value([_booking('S1', BookingStatus.completed, 1)]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('[B S1]'), findsOneWidget);
    expect(find.text('Muat lebih banyak'), findsNothing);
  });

  testWidgets('dashboard menampilkan angka dari seluruh data', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AdminDashboardScreen(
        statsStream: Stream.value(const DashboardStats(
          total: 500000,
          pending: 7,
          processing: 12,
          completed: 480000,
          revenue: 168000000000,
        )),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('500000'), findsOneWidget);
    expect(find.text('480000'), findsOneWidget);
    expect(find.textContaining('168.000.000.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pelanggan dimuat per halaman tanpa membaca ulang',
      (tester) async {
    Map<String, dynamic> customer(int i) => {
          'id': 'c${i.toString().padLeft(3, '0')}',
          'name': 'Pelanggan $i',
          'email': 'c$i@contoh.id'
        };
    final cursors = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: AdminPelangganScreen(
        customersStream:
            Stream.value([for (var i = 0; i < adminPageSize; i++) customer(i)]),
        olderCustomers: (afterId) async {
          cursors.add(afterId);
          return [for (var i = 50; i < 53; i++) customer(i)];
        },
      ),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Muat lebih banyak'), 600,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Muat lebih banyak'));
    await tester.pumpAndSettle();
    expect(cursors, ['c049']);
    await tester.scrollUntilVisible(find.text('Pelanggan 52'), 600,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Muat lebih banyak'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('jam walk-in bawaan adalah jam layanan berikutnya', () {
    expect(walkInDefaultTime(DateTime(2026, 12, 8, 7, 30)), '08:00');
    expect(walkInDefaultTime(DateTime(2026, 12, 8, 9, 15)), '09:00');
    // Istirahat siang 12:00: lanjut ke 13:00.
    expect(walkInDefaultTime(DateTime(2026, 12, 8, 12, 5)), '13:00');
    expect(walkInDefaultTime(DateTime(2026, 12, 8, 19)), '16:00');
  });

  testWidgets('booking manual admin bisa memilih tanggal dan jam',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AdminBookingScreen(
        activeBookings: () => Stream.value(const []),
        recentBookings: () => Stream.value(const []),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final timeField =
        find.widgetWithText(DropdownButtonFormField<String>, 'Jam Servis');
    await tester.scrollUntilVisible(timeField, 200,
        scrollable: find
            .descendant(
                of: find.byType(AlertDialog), matching: find.byType(Scrollable))
            .first);
    expect(find.text('Tanggal Servis'), findsOneWidget);
    expect(
        find.text('${walkInDefaultTime(DateTime.now())} WIB'), findsOneWidget);

    await tester.tap(timeField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('15:00 WIB').last);
    await tester.pumpAndSettle();
    expect(find.text('15:00 WIB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
