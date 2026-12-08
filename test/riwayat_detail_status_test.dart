import 'package:auto_garage_201/models/booking_model.dart';
import 'package:auto_garage_201/screens/riwayat/riwayat_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/local_test_fonts.dart';

BookingModel _booking(String status,
        {int currentStep = 1, String serviceName = 'Servis Berkala'}) =>
    BookingModel(
      id: 'booking-1',
      userId: 'user-1',
      userName: 'Budi',
      userPhone: '08123456789',
      vehicleName: 'Toyota Innova',
      vehiclePlat: 'B 1234 ABC',
      vehicleYear: 2020,
      vehicleKm: 50000,
      serviceName: serviceName,
      bookingDate: DateTime(2026, 10, 24),
      bookingTime: '10:00 WIB',
      estimatedCost: 800000,
      status: status,
      currentStep: currentStep,
      totalSteps: 5,
      createdAt: DateTime(2026, 10, 20),
    );

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => configureLocalTestFonts(binding));
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  // Opening an active booking from the tracking screen used to show
  // "Pemesanan telah dibatalkan" because every non-completed status fell
  // into the cancelled branch.
  for (final status in BookingStatus.active) {
    testWidgets('active booking "$status" is not shown as cancelled',
        (tester) async {
      await tester.pumpWidget(
          MaterialApp(home: RiwayatDetailScreen(booking: _booking(status))));
      expect(find.text('Pemesanan sedang diproses'), findsOneWidget);
      expect(find.text('Pemesanan telah dibatalkan'), findsNothing);
    });
  }

  testWidgets('cancelled booking is shown as cancelled', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: RiwayatDetailScreen(booking: _booking(BookingStatus.cancelled))));
    expect(find.text('Pemesanan telah dibatalkan'), findsOneWidget);
  });

  testWidgets('completed booking is shown as done', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: RiwayatDetailScreen(booking: _booking(BookingStatus.completed))));
    expect(find.text('Pengerjaan telah selesai dilakukan'), findsOneWidget);
  });

  // Nomor tahap tampil bila tahap belum selesai; centang bila sudah.
  List<String> openSteps(WidgetTester tester) => [
        for (final step in ['1', '2', '3', '4', '5'])
          if (find.text(step).evaluate().isNotEmpty) step
      ];

  testWidgets('jam servis tidak menampilkan WIB ganda', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: RiwayatDetailScreen(booking: _booking(BookingStatus.completed))));
    expect(find.text('10:00 WIB'), findsOneWidget);
    expect(find.textContaining('WIB WIB'), findsNothing);
  });

  testWidgets('timeline mengikuti tahap booking', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: RiwayatDetailScreen(
            booking: _booking(BookingStatus.qualityCheck, currentStep: 4))));
    expect(openSteps(tester), ['5']);

    await tester.pumpWidget(MaterialApp(
        home: RiwayatDetailScreen(
            booking: _booking(BookingStatus.cancelled, currentStep: 0))));
    await tester.pump();
    expect(openSteps(tester), ['1', '2', '3', '4', '5']);

    await tester.pumpWidget(MaterialApp(
        home: RiwayatDetailScreen(booking: _booking(BookingStatus.completed))));
    await tester.pump();
    expect(openSteps(tester), isEmpty);
  });

  testWidgets('nama layanan panjang tidak overflow di HP kecil',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: RiwayatDetailScreen(
            booking: _booking(BookingStatus.completed,
                serviceName: 'Pemasangan Downpipe Stainless 304 '
                    'dan Kalibrasi Ulang ECU Lengkap'))));
    expect(tester.takeException(), isNull);
  });
}
