import 'package:auto_garage_201/widgets/app_pressable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _scale(WidgetTester tester) =>
    tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

Widget _wrap(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: AppPressable(child: child))));

void main() {
  testWidgets('tombol aktif mengecil saat ditekan lalu kembali',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(
      ElevatedButton(onPressed: () => taps++, child: const Text('Booking')),
    ));
    expect(_scale(tester), 1);

    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Booking')));
    await tester.pump();
    expect(_scale(tester), lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(_scale(tester), 1);
    expect(taps, 1, reason: 'onPressed tombol tetap jalan');
  });

  testWidgets('tombol nonaktif tidak mengecil', (tester) async {
    await tester.pumpWidget(_wrap(
      const ElevatedButton(onPressed: null, child: Text('Booking')),
    ));
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Booking')));
    await tester.pump();
    expect(_scale(tester), 1);
    await gesture.up();
  });

  testWidgets('jari diangkat setelah kartu hilang dari layar tidak error',
      (tester) async {
    await tester.pumpWidget(_wrap(
      ElevatedButton(onPressed: () {}, child: const Text('Booking')),
    ));
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Booking')));
    await tester.pump();

    // Seperti kartu yang ter-scroll keluar layar lalu dibuang daftar.
    await tester.pumpWidget(const SizedBox());
    await gesture.up();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
