import 'dart:async';
import 'package:auto_garage_201/core/router/admin_route_policy.dart';
import 'package:auto_garage_201/core/router/app_router.dart';
import 'package:auto_garage_201/models/booking_model.dart';
import 'package:auto_garage_201/screens/auth/admin_login_screen.dart';
import 'package:auto_garage_201/screens/admin/admin_dashboard_screen.dart';
import 'package:auto_garage_201/screens/admin/admin_servis_screen.dart';
import 'package:auto_garage_201/screens/admin/admin_estimasi_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:auto_garage_201/services/booking_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'support/local_test_fonts.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => configureLocalTestFonts(binding));
  tearDownAll(appRouter.dispose);

  test('only admin pages are protected; admin login is public', () {
    expect(isProtectedAdminPath('/admin'), isTrue);
    expect(isProtectedAdminPath('/admin/booking'), isTrue);
    expect(isProtectedAdminPath('/admin/pelanggan'), isTrue);
    expect(isProtectedAdminPath('/admin-login'), isFalse);
    expect(isProtectedAdminPath('/sign-in'), isFalse);
  });

  testWidgets(
      'real router shows admin login and redirects unauthenticated admin access',
      (tester) async {
    appRouter.go('/admin-login');
    await tester.pumpWidget(MaterialApp.router(routerConfig: appRouter));
    await tester.pumpAndSettle();
    expect(find.text('Portal Administrator'), findsOneWidget);
    appRouter.go('/admin/booking');
    await tester.pumpAndSettle();
    expect(find.text('Portal Administrator'), findsOneWidget);
    expect(appRouter.routeInformationProvider.value.uri.path, '/admin-login');
    expect(tester.takeException(), isNull);
  });

  Future<GoRouter> showLogin(WidgetTester tester,
      Future<bool> Function(String, String) authenticate) async {
    final router = GoRouter(initialLocation: '/admin-login', routes: [
      GoRoute(
          path: '/admin-login',
          builder: (_, __) => AdminLoginScreen(authenticate: authenticate)),
      GoRoute(
          path: '/admin',
          name: 'adminDashboard',
          builder: (_, __) => const Scaffold(body: Text('Admin target'))),
      GoRoute(
          path: '/sign-in',
          name: 'signIn',
          builder: (_, __) => const Scaffold(body: Text('Customer target'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField).first, 'admin@example.com');
    await tester.enterText(find.byType(TextFormField).last, ' password123 ');
    await tester.ensureVisible(find.text('Masuk Administrator'));
    return router;
  }

  testWidgets('login preserves password and prevents duplicate submissions',
      (tester) async {
    final result = Completer<bool>();
    var calls = 0;
    await showLogin(tester, (email, password) {
      expect(email, 'admin@example.com');
      expect(password, ' password123 ');
      calls++;
      return result.future;
    });
    await tester.tap(find.text('Masuk Administrator'));
    await tester.pump();
    expect(calls, 1);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull);
    result.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Admin target'), findsOneWidget);
  });

  testWidgets('customer role is denied without opening admin dashboard',
      (tester) async {
    await showLogin(tester, (_, __) async => false);
    await tester.tap(find.text('Masuk Administrator'));
    await tester.pumpAndSettle();
    expect(find.textContaining('tidak memiliki hak akses'), findsOneWidget);
    expect(find.text('Admin target'), findsNothing);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNotNull);
  });

  testWidgets('leaving during failed login never updates disposed state',
      (tester) async {
    final result = Completer<bool>();
    final router = await showLogin(tester, (_, __) => result.future);
    await tester.tap(find.text('Masuk Administrator'));
    await tester.pump();
    router.go('/sign-in');
    await tester.pumpAndSettle();
    result.completeError(FirebaseAuthException(code: 'invalid-credential'));
    await tester.pumpAndSettle();
    expect(find.text('Customer target'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wrong credentials show a useful error and allow retry',
      (tester) async {
    await showLogin(
        tester,
        (_, __) async =>
            throw FirebaseAuthException(code: 'invalid-credential'));
    await tester.tap(find.text('Masuk Administrator'));
    await tester.pumpAndSettle();
    expect(find.text('Email atau kata sandi admin salah.'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNotNull);
  });

  for (final page in ['dashboard', 'servis', 'estimasi']) {
    testWidgets('$page shows backend failure instead of empty data',
        (tester) async {
      final stream = Stream<List<BookingModel>>.error(StateError('offline'));
      final Widget screen = switch (page) {
        'dashboard' => AdminDashboardScreen(
            statsStream: Stream<DashboardStats>.error(StateError('offline'))),
        'servis' => AdminServisScreen(bookingsStream: stream),
        _ => AdminEstimasiScreen(bookingsStream: stream),
      };
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(find.text('Data admin gagal dimuat.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
