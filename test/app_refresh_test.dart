import 'package:auto_garage_201/widgets/app_refresh.dart';
import 'package:auto_garage_201/widgets/app_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pull(WidgetTester tester, Finder from) async {
  await tester.fling(from, const Offset(0, 400), 1000);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pesan gagal tetap bisa ditarik untuk memuat ulang',
      (tester) async {
    var refreshed = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppRefresh(
          onRefresh: () async => refreshed++,
          builder: (_) => const AppErrorState(),
        ),
      ),
    ));

    await _pull(tester, find.text('Data gagal dimuat'));
    expect(refreshed, 1);
  });

  testWidgets('daftar pendek berlangganan ulang ke stream saat ditarik',
      (tester) async {
    var subscriptions = 0;
    Stream<List<String>> source() async* {
      subscriptions++;
      yield ['Ganti oli'];
    }

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppRefresh(
          builder: (_) => StreamBuilder<List<String>>(
            stream: source(),
            builder: (context, snapshot) => ListView(
              children: [
                for (final item in snapshot.data ?? const <String>[])
                  ListTile(title: Text(item)),
              ],
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(subscriptions, 1);

    await _pull(tester, find.text('Ganti oli'));
    expect(subscriptions, 2);
  });
}
