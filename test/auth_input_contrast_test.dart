import 'package:auto_garage_201/core/theme/app_colors.dart';
import 'package:auto_garage_201/screens/auth/complete_profile_screen.dart';
import 'package:auto_garage_201/screens/auth/forgot_password_screen.dart';
import 'package:auto_garage_201/screens/auth/sign_up_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Kontras WCAG antara dua warna.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  final screens = <String, Widget>{
    'Daftar': const SignUpScreen(),
    'Lupa sandi': const ForgotPasswordScreen(),
    'Lengkapi profil': const CompleteProfileScreen(),
  };
  for (final entry in screens.entries) {
    testWidgets('teks ketikan terbaca di layar ${entry.key}', (tester) async {
      await tester.pumpWidget(MaterialApp(home: entry.value));
      await tester.pump();
      final fields = tester.widgetList<TextField>(find.byType(TextField));
      expect(fields, isNotEmpty);
      for (final field in fields) {
        final ink = field.style!.color!;
        final fill = field.decoration!.fillColor!;
        expect(_contrast(ink, fill), greaterThanOrEqualTo(4.5),
            reason: 'teks $ink di atas $fill');
      }
    });
  }

  test('warna input gelap sesuai layar masuk', () {
    expect(_contrast(AppColors.authInk, AppColors.authInputBg),
        greaterThanOrEqualTo(4.5));
  });
}
