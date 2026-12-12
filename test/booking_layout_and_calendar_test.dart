import 'package:auto_garage_201/screens/booking/booking_sukses_screen.dart';
import 'package:auto_garage_201/screens/booking/booking_tanggal_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  test('first booking date skips Sunday', () {
    final saturday = firstAvailableBookingDate(DateTime(2026, 1, 3));
    final sunday = firstAvailableBookingDate(DateTime(2026, 1, 4));

    expect(saturday, DateTime(2026, 1, 5));
    expect(sunday, DateTime(2026, 1, 5));
    expect(saturday.weekday, isNot(DateTime.sunday));
    expect(sunday.weekday, isNot(DateTime.sunday));
  });

  testWidgets('booking success screen scrolls on a compact display',
      (tester) async {
    await initializeDateFormatting('id_ID');
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: BookingSuksesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
