import 'core/config/firebase_backend.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Poppins ships in assets/google_fonts; never swap fonts in after a download.
  GoogleFonts.config.allowRuntimeFetching = false;

  await initializeDateFormatting('id_ID');

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFFF6F7F9),
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  try {
    await FirebaseBackend.initialize();
  } catch (error, stackTrace) {
    debugPrint('Firebase initialization failed: $error\n$stackTrace');
    runApp(FirebaseInitializationErrorApp(error: error));
    return;
  }

  runApp(const AutoGarageApp());
}

class FirebaseInitializationErrorApp extends StatelessWidget {
  const FirebaseInitializationErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final details = error is FirebaseException
        ? (error as FirebaseException).code
        : 'Kesalahan konfigurasi';
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Aplikasi tidak dapat terhubung ke Firebase.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text('Detail: $details', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: main,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AutoGarageApp extends StatelessWidget {
  const AutoGarageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // Di web menjadi judul tab browser.
      title: kIsWeb ? '201 Auto Garage Admin' : '201 Auto Garage',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Warna ikon status bar (jam, baterai) mengikuti halaman yang tampil.
      // Didengarkan dari router supaya ikut berubah setiap pindah halaman,
      // bukan hanya saat aplikasi pertama dibuka.
      builder: (context, child) => ListenableBuilder(
        listenable: appRouter.routerDelegate,
        builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemUiStyleFor(
              appRouter.routerDelegate.currentConfiguration.uri.path),
          // Honour the phone's font size, but cap it so fixed-size cards and
          // buttons keep their text inside them.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      routerConfig: appRouter,
    );
  }
}

const _darkScreens = {
  '/splash',
  '/onboarding',
  '/sign-in',
  '/sign-up',
  '/verify-email',
  '/forgot-password',
  '/complete-profile',
  '/admin-login',
};

/// Ikon status bar putih untuk layar gelap, hitam untuk layar terang.
///
/// Halaman Admin berlatar terang di bawah status bar (tajuk gelap Dasbor
/// dimulai di bawahnya), jadi ikonnya hitam; menu bawah Admin tetap gelap.
SystemUiOverlayStyle systemUiStyleFor(String path) {
  if (_darkScreens.contains(path)) {
    return SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: const Color(0xFF0B0E13),
      systemNavigationBarIconBrightness: Brightness.light,
    );
  }
  final isAdmin = path.startsWith('/admin');
  return SystemUiOverlayStyle.dark.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor:
        isAdmin ? const Color(0xFF0F172A) : const Color(0xFFF6F7F9),
    systemNavigationBarIconBrightness:
        isAdmin ? Brightness.light : Brightness.dark,
  );
}
