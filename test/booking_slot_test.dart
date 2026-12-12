import 'package:auto_garage_201/models/booking_draft.dart';
import 'package:auto_garage_201/screens/booking/booking_waktu_screen.dart';
import 'package:auto_garage_201/services/booking_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/local_test_fonts.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => configureLocalTestFonts(binding));

  final day = DateTime(2026, 12, 8);

  test('ID slot sama untuk jam dan tanggal yang sama', () {
    expect(slotIdFor(day, '09:00'), '2026-12-08_09:00');
    // Akhiran WIB dan jam di tanggal yang sama tidak mengubah ID.
    expect(slotIdFor(DateTime(2026, 12, 8, 15, 30), '09:00 WIB'),
        '2026-12-08_09:00');
    expect(slotIdFor(day, '10:00'), isNot(slotIdFor(day, '09:00')));
  });

  test('tanggal tersimpan tetap sama di semua zona dan cocok dengan ID slot',
      () {
    for (final day in [
      DateTime(2026, 12, 8),
      DateTime(2027, 1, 1),
      DateTime(2028, 2, 29),
      DateTime(2026, 12, 31, 23, 59),
    ]) {
      final stored = storedBookingDate(day);
      // Hitungan firestore.rules: tanggal WIB (UTC+7) dari nilai tersimpan.
      final wib = stored.add(const Duration(hours: 7));
      final ruleSlot = '${wib.year.toString().padLeft(4, '0')}-'
          '${wib.month.toString().padLeft(2, '0')}-'
          '${wib.day.toString().padLeft(2, '0')}_09:00';
      expect(slotIdFor(day, '09:00'), ruleSlot, reason: '$day');
      // HP di zona mana pun (UTC-5 s/d UTC+14) melihat tanggal yang sama.
      for (var offset = -5; offset <= 14; offset++) {
        final local = stored.add(Duration(hours: offset));
        expect([
          local.year,
          local.month,
          local.day
        ], [
          day.year,
          day.month,
          day.day
        ], reason: '$day di UTC${offset >= 0 ? '+' : ''}$offset');
      }
    }
  });

  test('isi slot yang rusak dianggap kosong', () {
    expect(slotBookingIds(null), isEmpty);
    expect(slotBookingIds({'bookingIds': 'b1'}), isEmpty);
    expect(
        slotBookingIds({
          'bookingIds': ['b1', 7, null, 'b2']
        }),
        ['b1', 'b2']);
  });

  test('pesan jam penuh menyebut jamnya', () {
    expect(SlotFullException('09:00 WIB').message,
        'Jam 09:00 sudah penuh. Silakan pilih jam lain.');
  });

  Future<void> pump(WidgetTester tester,
      Future<Map<String, int>> Function(DateTime) usage) async {
    await tester.pumpWidget(MaterialApp(
      home: BookingWaktuScreen(
        draft: BookingDraft(bookingDate: day),
        slotUsage: usage,
      ),
    ));
    await tester.pumpAndSettle();
  }

  ElevatedButton nextButton(WidgetTester tester) =>
      tester.widget(find.widgetWithText(ElevatedButton, 'Lanjut'));

  testWidgets('jam yang sudah 2 mobil ditandai penuh dan tidak bisa dipilih',
      (tester) async {
    DateTime? asked;
    await pump(tester, (date) async {
      asked = date;
      return {'09:00': 2, '10:00': 1};
    });
    expect(asked, day);
    expect(find.text('Penuh'), findsOneWidget);

    await tester.tap(find.text('09:00'));
    await tester.pump();
    expect(nextButton(tester).onPressed, isNull);

    // Masih ada 1 kursi di jam 10:00.
    await tester.tap(find.text('10:00'));
    await tester.pump();
    expect(nextButton(tester).onPressed, isNotNull);
  });

  testWidgets('gagal memuat kuota: jam tetap bisa dipilih dengan keterangan',
      (tester) async {
    await pump(tester, (_) async => throw Exception('offline'));
    expect(find.textContaining('belum bisa dimuat'), findsOneWidget);
    await tester.tap(find.text('09:00'));
    await tester.pump();
    expect(nextButton(tester).onPressed, isNotNull);
  });

  testWidgets('semua jam penuh tidak overflow di HP kecil', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, (_) async => {for (final t in bookingTimeSlots) t: 2});
    expect(find.text('Penuh'), findsNWidgets(bookingTimeSlots.length));
    expect(tester.takeException(), isNull);
  });
}
