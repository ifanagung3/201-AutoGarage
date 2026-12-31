import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'admin_route_policy.dart';
import '../config/firebase_backend.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';

import '../../screens/auth/splash_screen.dart';
import '../../screens/auth/onboarding_screen.dart';
import '../../screens/auth/sign_in_screen.dart';
import '../../screens/auth/sign_up_screen.dart';
import '../../screens/auth/verify_email_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/complete_profile_screen.dart';
import '../../screens/auth/admin_login_screen.dart';
import '../../screens/main/main_shell.dart';
import '../../screens/main/home_screen.dart';
import '../../screens/main/status_servis_screen.dart';
import '../../screens/main/riwayat_servis_screen.dart';
import '../../screens/riwayat/riwayat_detail_screen.dart';
import '../../screens/main/akun_screen.dart';
import '../../screens/service/service_detail_screen.dart';
import '../../screens/service/katalog_layanan_screen.dart';
import '../../screens/booking/booking_kendaraan_screen.dart';
import '../../screens/booking/booking_layanan_screen.dart';
import '../../screens/booking/booking_tanggal_screen.dart';
import '../../screens/booking/booking_waktu_screen.dart';
import '../../screens/booking/booking_konfirmasi_screen.dart';
import '../../screens/booking/booking_sukses_screen.dart';
import '../../screens/booking/estimasi_biaya_screen.dart';
import '../../screens/notifikasi/notifikasi_screen.dart';
import '../../screens/akun/data_diri_screen.dart';
import '../../screens/akun/kendaraan_saya_screen.dart';
import '../../screens/akun/alamat_saya_screen.dart';
import '../../screens/akun/promo_screen.dart';
import '../../screens/akun/bantuan_screen.dart';
import '../../screens/akun/tentang_screen.dart';
import '../../screens/akun/kebijakan_privasi_screen.dart';
import '../../screens/akun/pengaturan_screen.dart';
import '../../screens/admin/admin_shell.dart';
import '../../screens/admin/admin_dashboard_screen.dart';
import '../../screens/admin/admin_booking_screen.dart';
import '../../screens/admin/admin_servis_screen.dart';
import '../../screens/admin/admin_estimasi_screen.dart';
import '../../screens/admin/admin_pelanggan_screen.dart';
import '../../screens/admin/admin_promo_screen.dart';
import '../../models/booking_draft.dart';
import '../../models/booking_model.dart';
import '../../models/garage_service.dart';
import '../../services/admin_access_service.dart';
import '../theme/app_motion.dart';

const _unverifiedAllowedPaths = {
  '/splash',
  '/onboarding',
  '/sign-in',
  '/sign-up',
  '/verify-email',
  '/forgot-password',
  '/admin-login',
  '/privasi',
};

final appRouter = GoRouter(
  initialLocation: kIsWeb ? '/admin' : '/splash',
  redirect: (context, state) async {
    final path = state.matchedLocation;

    if (kIsWeb) {
      final target = webAdminRedirect(path);
      if (target != null) return target;
    }

    if (Firebase.apps.isNotEmpty) {
      final user = FirebaseBackend.auth.currentUser;
      if (user != null &&
          !user.emailVerified &&
          !_unverifiedAllowedPaths.contains(path)) {
        return '/verify-email';
      }
    }

    if (!isProtectedAdminPath(path)) return null;
    if (Firebase.apps.isEmpty) return '/admin-login';

    final user = FirebaseBackend.auth.currentUser;
    if (user == null) {
      return '/admin-login';
    }
    if (!user.emailVerified) {
      return '/verify-email';
    }

    final allowed = await AdminAccessService.instance.isCurrentUserAdmin();
    if (allowed) return null;
    return kIsWeb ? '/admin-login' : '/home';
  },
  routes: [
    _page(
      path: '/register/vehicle',
      name: 'registerVehicle',
      redirect: (context, state) =>
          FirebaseBackend.auth.currentUser == null ? '/sign-in' : null,
      builder: (context, state) =>
          const KendaraanSayaScreen(registration: true),
    ),
    _page(
        path: '/splash',
        name: 'splash',
        builder: (c, s) => const SplashScreen()),
    _page(
        path: '/onboarding',
        name: 'onboarding',
        builder: (c, s) => const OnboardingScreen()),
    _page(
        path: '/sign-in',
        name: 'signIn',
        builder: (c, s) => const SignInScreen()),
    _page(
        path: '/admin-login',
        name: 'adminLogin',
        builder: (c, s) => const AdminLoginScreen()),
    _page(
        path: '/sign-up',
        name: 'signUp',
        builder: (c, s) => const SignUpScreen()),
    _page(
        path: '/verify-email',
        name: 'verifyEmail',
        builder: (c, s) => const VerifyEmailScreen()),
    _page(
      path: '/forgot-password',
      name: 'forgotPassword',
      builder: (c, s) => const ForgotPasswordScreen(),
    ),
    _page(
      path: '/complete-profile',
      name: 'completeProfile',
      builder: (c, s) => const CompleteProfileScreen(),
    ),
    ShellRoute(
      builder: (c, s, child) => MainShell(child: child),
      routes: [
        GoRoute(
            path: '/home',
            name: 'home',
            pageBuilder: (c, s) => AppMotion.tabPage(s, const HomeScreen())),
        GoRoute(
            path: '/status',
            name: 'serviceStatus',
            pageBuilder: (c, s) =>
                AppMotion.tabPage(s, const StatusServisScreen())),
        GoRoute(
          path: '/riwayat',
          name: 'serviceHistory',
          pageBuilder: (c, s) =>
              AppMotion.tabPage(s, const RiwayatServisScreen()),
        ),
        GoRoute(
            path: '/akun',
            name: 'account',
            pageBuilder: (c, s) => AppMotion.tabPage(s, const AkunScreen())),
      ],
    ),
    _page(
      path: '/katalog',
      name: 'serviceCatalog',
      builder: (c, s) => const KatalogLayananScreen(),
    ),
    _page(
      path: '/service/detail',
      name: 'serviceDetail',
      builder: (c, s) => ServiceDetailScreen(
        service: _extra<GarageService>(s),
      ),
    ),
    _page(
        path: '/estimasi',
        name: 'costEstimate',
        builder: (c, s) => const EstimasiBiayaScreen()),
    _page(
      path: '/booking/kendaraan',
      name: 'bookingVehicle',
      builder: (c, s) =>
          BookingKendaraanScreen(initialDraft: _extra<BookingDraft>(s)),
    ),
    _page(
      path: '/booking/layanan',
      name: 'bookingService',
      builder: (c, s) =>
          BookingLayananScreen(initialDraft: _extra<BookingDraft>(s)),
    ),
    _page(
      path: '/booking/tanggal',
      name: 'bookingDate',
      builder: (c, s) => BookingTanggalScreen(
        draft: _extra<BookingDraft>(s) ?? const BookingDraft(),
      ),
    ),
    _page(
      path: '/booking/waktu',
      name: 'bookingTime',
      builder: (c, s) => BookingWaktuScreen(
        draft: _extra<BookingDraft>(s) ?? const BookingDraft(),
      ),
    ),
    _page(
      path: '/booking/konfirmasi',
      name: 'bookingConfirmation',
      builder: (c, s) => BookingKonfirmasiScreen(
        draft: _extra<BookingDraft>(s) ?? const BookingDraft(),
      ),
    ),
    _page(
      path: '/booking/sukses',
      name: 'bookingSuccess',
      builder: (c, s) => BookingSuksesScreen(
        draft: _extra<BookingDraft>(s),
      ),
    ),
    _page(
      path: '/riwayat/detail',
      name: 'historyDetail',
      builder: (c, s) => RiwayatDetailScreen(
        booking: _extra<BookingModel>(s),
      ),
    ),
    _page(
      path: '/notifikasi',
      name: 'notifications',
      builder: (c, s) => const NotifikasiScreen(),
    ),
    _page(
        path: '/akun/data-diri',
        name: 'accountPersonalData',
        builder: (c, s) => const DataDiriScreen()),
    _page(
      path: '/akun/kendaraan',
      name: 'accountVehicles',
      builder: (c, s) => const KendaraanSayaScreen(),
    ),
    _page(
        path: '/akun/alamat',
        name: 'accountAddress',
        builder: (c, s) => const AlamatSayaScreen()),
    _page(
        path: '/akun/promo',
        name: 'accountPromos',
        builder: (c, s) => const PromoScreen()),
    _page(
        path: '/akun/bantuan',
        name: 'accountHelp',
        builder: (c, s) => const BantuanScreen()),
    _page(
        path: '/akun/tentang',
        name: 'about',
        builder: (c, s) => const TentangScreen()),
    _page(
        path: '/privasi',
        name: 'privacyPolicy',
        builder: (c, s) => const KebijakanPrivasiScreen()),
    _page(
      path: '/akun/pengaturan',
      name: 'settings',
      builder: (c, s) => const PengaturanScreen(),
    ),
    ShellRoute(
      builder: (c, s, child) => AdminShell(child: child),
      routes: [
        GoRoute(
          path: '/admin',
          name: 'adminDashboard',
          builder: (c, s) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/admin/booking',
          name: 'adminBookings',
          builder: (c, s) => const AdminBookingScreen(),
        ),
        GoRoute(
          path: '/admin/servis',
          name: 'adminServices',
          builder: (c, s) => const AdminServisScreen(),
        ),
        GoRoute(
          path: '/admin/estimasi',
          name: 'adminEstimates',
          builder: (c, s) => const AdminEstimasiScreen(),
        ),
        GoRoute(
          path: '/admin/pelanggan',
          name: 'adminCustomers',
          builder: (c, s) => const AdminPelangganScreen(),
        ),
        GoRoute(
          path: '/admin/promo',
          name: 'adminPromos',
          builder: (c, s) => const AdminPromoScreen(),
        ),
      ],
    ),
  ],
);

/// Rute dengan halaman Material yang eksplisit. Tanpa ini go_router di sini
/// jatuh ke NoTransitionPage: tanpa transisi dan tanpa swipe back iOS.
/// MaterialPage memakai pageTransitionsTheme: Cupertino (bisa di-swipe) di
/// iOS, AppPageTransitionsBuilder di Android.
GoRoute _page({
  required String path,
  required String name,
  required Widget Function(BuildContext, GoRouterState) builder,
  GoRouterRedirect? redirect,
}) =>
    GoRoute(
      path: path,
      name: name,
      redirect: redirect,
      pageBuilder: (context, state) => MaterialPage<void>(
        key: state.pageKey,
        name: state.name,
        child: builder(context, state),
      ),
    );

/// `extra` hanya dipakai bila tipenya cocok. Saat halaman dibuka ulang dari
/// tautan atau state yang dipulihkan, `extra` bisa kosong atau berbeda tipe;
/// `as` langsung akan membuat crash.
T? _extra<T>(GoRouterState state) {
  final extra = state.extra;
  return extra is T ? extra : null;
}
