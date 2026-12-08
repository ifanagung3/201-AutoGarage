import 'package:auto_garage_201/widgets/app_card_hero.dart';
import 'package:auto_garage_201/widgets/app_confirm_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<bool>> _pumpOpener(WidgetTester tester) async {
  final calls = <bool>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async => calls.add(await showAppConfirmSheet(
            context,
            title: 'Hapus kendaraan?',
            message: 'Avanza akan dihapus.',
            confirmLabel: 'Hapus kendaraan',
            destructive: true,
          )),
          child: const Text('buka'),
        ),
      ),
    ),
  ));
  return calls;
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  expect(find.byType(BottomSheet), findsOneWidget);
}

void main() {
  testWidgets('konfirmasi dari bottom sheet mengembalikan true',
      (tester) async {
    final calls = await _pumpOpener(tester);
    await _open(tester);
    await tester.tap(find.text('Hapus kendaraan'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(calls, [true]);
  });

  testWidgets('Batal dan tap di luar sheet sama-sama berarti tidak jadi',
      (tester) async {
    final calls = await _pumpOpener(tester);
    await _open(tester);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await _open(tester);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(calls, [false, false]);
  });

  testWidgets('kartu terbang ke header detail dengan warna berpindah',
      (tester) async {
    const list = Color(0xFFFFFFFF);
    const detail = Color(0xFF11151C);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => Scaffold(
                  body: AppCardHero(
                    tag: 'service-oli',
                    color: detail,
                    borderRadius: BorderRadius.circular(24),
                    child: const SizedBox(height: 190, width: 400),
                  ),
                ),
              )),
              child: AppCardHero(
                tag: 'service-oli',
                color: list,
                borderRadius: BorderRadius.circular(16),
                child: const SizedBox(width: 80, height: 80),
              ),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.byType(GestureDetector));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final colors = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color)
        .toList();
    final color = colors.firstWhere(
        (c) => c != null && c != list && c != detail && c.a == 1,
        orElse: () => null);
    expect(color, isNotNull);
  });
}
