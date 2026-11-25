import 'package:auto_garage_201/screens/auth/verify_email_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/local_test_fonts.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => configureLocalTestFonts(binding));

  Future<GoRouter> pumpVerifyScreen(
    WidgetTester tester, {
    required Future<bool> Function() checkVerified,
    Future<void> Function()? resendVerification,
    Future<void> Function()? signOut,
  }) async {
    final router = GoRouter(
      initialLocation: '/verify-email',
      routes: [
        GoRoute(
          path: '/verify-email',
          name: 'verifyEmail',
          builder: (_, __) => VerifyEmailScreen(
            emailOverride: 'pelanggan@example.com',
            checkVerified: checkVerified,
            resendVerification: resendVerification,
            signOut: signOut,
            onVerified: (context) async => context.goNamed('home'),
          ),
        ),
        GoRoute(
          path: '/home',
          name: 'home',
          builder: (_, __) => const Scaffold(body: Text('Home Target')),
        ),
        GoRoute(
          path: '/sign-in',
          name: 'signIn',
          builder: (_, __) => const Scaffold(body: Text('SignIn Target')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('unverified user stays on screen and sees feedback',
      (tester) async {
    await pumpVerifyScreen(tester, checkVerified: () async => false);
    expect(find.textContaining('pelanggan@example.com'), findsOneWidget);

    await tester.tap(find.text('Saya Sudah Verifikasi'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Email belum terverifikasi'), findsOneWidget);
    expect(find.text('Home Target'), findsNothing);
  });

  testWidgets('verified user proceeds to home target', (tester) async {
    await pumpVerifyScreen(tester, checkVerified: () async => true);

    await tester.tap(find.text('Saya Sudah Verifikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Home Target'), findsOneWidget);
  });

  testWidgets('resend and sign out actions trigger callbacks cleanly',
      (tester) async {
    var resent = 0;
    var signedOut = 0;
    await pumpVerifyScreen(
      tester,
      checkVerified: () async => false,
      resendVerification: () async => resent++,
      signOut: () async => signedOut++,
    );

    await tester.tap(find.text('Kirim Ulang Email Verifikasi'));
    await tester.pumpAndSettle();
    expect(resent, 1);
    expect(find.text('Email verifikasi telah dikirim ulang.'), findsOneWidget);

    await tester.tap(find.text('Keluar / Ganti Akun'));
    await tester.pumpAndSettle();
    expect(signedOut, 1);
    expect(find.text('SignIn Target'), findsOneWidget);
  });
}
