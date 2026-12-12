import 'package:auto_garage_201/widgets/app_fade_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(find.descendant(
        of: find.byType(AppFadeIn), matching: find.byType(FadeTransition)))
    .opacity
    .value;

void main() {
  testWidgets('list item fades in after its stagger', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: AppFadeIn(index: 3, child: Text('item'))));
    expect(_opacity(tester), 0);
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
  });

  testWidgets('no animation when the phone turns animations off',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: AppFadeIn(index: 3, child: Text('item')),
      ),
    ));
    expect(_opacity(tester), 1);
  });

  testWidgets('items far down the list do not animate', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: AppFadeIn(index: 20, child: Text('item'))));
    expect(_opacity(tester), 1);
  });
}
