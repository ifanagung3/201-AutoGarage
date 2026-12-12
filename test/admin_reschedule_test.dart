import 'package:auto_garage_201/models/booking_model.dart';
import 'package:auto_garage_201/screens/admin/admin_booking_screen.dart';
import 'package:auto_garage_201/services/booking_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/local_test_fonts.dart';

BookingModel _booking(String id, String status, DateTime day) =>
    BookingModel.fromFirestore({
      'userId': 'u',
      'userName': 'Pelanggan $id',
      'vehicleName': 'Avanza',
      'vehiclePlat': 'B $id',
      'vehicleYear': 2020,
      'vehicleKm': 1000,
      'serviceName': 'Servis Berkala',
      'bookingDate': day,
      'bookingTime': '09:00 WIB',
      'estimatedCost': 350000,
      'status': status,
      'currentStep': 1,
      'totalSteps': 5,
      'createdAt': DateTime(2026, 12, 1),
    }, id);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    configureLocalTestFonts(binding);
    await initializeDateFormatting('id_ID');
  });

  // Hari kerja beberapa hari ke depan, supaya masih bisa dipilih.
  var day = bookingDay(DateTime.now()).add(const Duration(days: 3));
  if (day.weekday == DateTime.sunday) day = day.add(const Duration(days: 1));

  Future<List<({String id, DateTime date, String time})>> pump(
      WidgetTester tester, List<BookingModel> bookings,
      {Object? failWith}) async {
    final calls = <({String id, DateTime date, String time})>[];
    await tester.pumpWidget(MaterialApp(
      home: AdminBookingScreen(
        activeBookings: () => Stream.value(bookings),
        recentBookings: () => Stream.value(bookings),
        olderBookings: (_) async => const [],
        slotUsage: (_) async => {'10:00': slotCapacity, '09:00': 1},
        reschedule: (id, {required date, required time}) async {
          calls.add((id: id, date: date, time: time));
          if (failWith != null) throw failWith;
          return true;
        },
      ),
    ));
    await tester.pumpAndSettle();
    return calls;
  }

  testWidgets('hanya booking Menunggu yang bisa diubah jadwalnya',
      (tester) async {
    await pump(tester, [
      _booking('A', BookingStatus.waiting, day),
      _booking('B', BookingStatus.inProgress, day),
    ]);
    expect(find.byTooltip('Ubah Jadwal'), findsOneWidget);
    expect(find.textContaining('Jadwal: '), findsNWidgets(2));
  });

  testWidgets('jam penuh dimatikan dan jam pilihan dikirim ke server',
      (tester) async {
    final calls =
        await pump(tester, [_booking('A', BookingStatus.waiting, day)]);

    await tester.tap(find.byTooltip('Ubah Jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Jadwal'), findsOneWidget);

    await tester.tap(find.text('09:00 WIB').last);
    await tester.pumpAndSettle();
    expect(find.text('10:00 WIB (penuh)').last, findsOneWidget);
    // Jam penuh tidak bisa dipilih.
    await tester.tap(find.text('10:00 WIB (penuh)').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('11:00 WIB').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
    expect(calls.single.id, 'A');
    expect(calls.single.date, day);
    expect(calls.single.time, '11:00');
    expect(find.text('Simpan'), findsNothing);
  });

  testWidgets('penolakan server tampil dan dialog tetap terbuka',
      (tester) async {
    await pump(tester, [_booking('A', BookingStatus.waiting, day)],
        failWith: SlotFullException('11:00 WIB'));

    await tester.tap(find.byTooltip('Ubah Jadwal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('09:00 WIB').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('11:00 WIB').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Jam 11:00 sudah penuh. Silakan pilih jam lain.'),
        findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
  });
}
