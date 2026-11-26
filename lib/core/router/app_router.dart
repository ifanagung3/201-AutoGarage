import 'admin_route_policy.dart';
import '../config/firebase_backend.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';

import '../../screens/auth/splash_screen.dart';
import '../../screens/auth/onboarding_screen.dart';
import '../../screens/auth/sign_in_screen.dart';
import '../../screens/auth/sign_up_screen.dart';
import '../../screens/auth/verify_email_screen.dart';
import '../../screens/auth/otp_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/complete_profile_screen.dart';
import '../../screens/auth/admin_login_screen.dart';
import '../../screens/onboarding/allow_location_screen.dart';
import '../../screens/onboarding/allow_notification_screen.dart';
import '../../screens/main/main_shell.dart';
import '../../screens/main/home_screen.dart';
import '../../screens/main/status_servis_screen.dart';
import '../../screens/main/riwayat_servis_screen.dart';
import '../../screens/riwayat/riwayat_detail_screen.dart';
import '../../screens/main/akun_screen.dart';
import '../../screens/service/service_detail_screen.dart';
import '../../screens/booking/booking_layanan_screen.dart';
import '../../screens/booking/booking_tanggal_screen.dart';
import '../../screens/booking/booking_waktu_screen.dart';
import '../../screens/booking/booking_konfirmasi_screen.dart';
import '../../screens/booking/booking_sukses_screen.dart';
import '../../screens/booking/estimasi_biaya_screen.dart';
import '../../screens/notifikasi/notifikasi_screen.dart';
import '../../screens/akun/edit_profil_screen.dart';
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

const _unverifiedAllowedPaths = {
  '/splash',
  '/onboarding',
  '/sign-in',
  '/sign-up',
  '/verify-email',
  '/otp',
  '/forgot-password',
  '/admin-login',
  '/privasi',
};

final appRouter = GoRouter(
  initialLocation: '/splash',
  redirect: (context, state) async {
    final path = state.matchedLocation;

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
    return allowed ? null : '/home';
  },
  routes: [
    GoRoute(
      path: '/register/vehicle',
      name: 'registerVehicle',
      redirect: (context, state) =>
          FirebaseBackend.auth.currentUser == null ? '/sign-in' : null,
      builder: (context, state) =>
          const KendaraanSayaScreen(registration: true),
    ),
    GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (c, s) => const SplashScreen()),
    GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (c, s) => const OnboardingScreen()),
    GoRoute(
      path: '/allow-location',
      name: 'allowLocation',
      builder: (c, s) => const AllowLocationScreen(),
    ),
    GoRoute(
      path: '/allow-notification',
      name: 'allowNotification',
      builder: (c, s) => const AllowNotificationScreen(),
    ),
    GoRoute(
        path: '/sign-in',
        name: 'signIn',
        builder: (c, s) => const SignInScreen()),
    GoRoute(
        path: '/admin-login',
        name: 'adminLogin',
        builder: (c, s) => const AdminLoginScreen()),
    GoRoute(
        path: '/sign-up',
        name: 'signUp',
        builder: (c, s) => const SignUpScreen()),
    GoRoute(
        path: '/verify-email',
        name: 'verifyEmail',
        builder: (c, s) => const VerifyEmailScreen()),
    GoRoute(path: '/otp', name: 'otp', builder: (c, s) => const OtpScreen()),
    GoRoute(
      path: '/forgot-password',
      name: 'forgotPassword',
      builder: (c, s) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/complete-profile',
      name: 'completeProfile',
      builder: (c, s) => const CompleteProfileScreen(),
    ),
    ShellRoute(
      builder: (c, s, child) => MainShell(child: child),
      routes: [
        GoRoute(
            path: '/home', name: 'home', builder: (c, s) => const HomeScreen()),
        GoRoute(
            path: '/status',
            name: 'serviceStatus',
            builder: (c, s) => const StatusServisScreen()),
        GoRoute(
          path: '/riwayat',
          name: 'serviceHistory',
          builder: (c, s) => const RiwayatServisScreen(),
        ),
        GoRoute(
            path: '/akun',
            name: 'account',
            builder: (c, s) => const AkunScreen()),
      ],
    ),
    GoRoute(
      path: '/service/detail',
      name: 'serviceDetail',
      builder: (c, s) => ServiceDetailScreen(
        service: s.extra is GarageService ? s.extra as GarageService : null,
      ),
    ),
    GoRoute(
        path: '/estimasi',
        name: 'costEstimate',
        builder: (c, s) => const EstimasiBiayaScreen()),
    GoRoute(
      path: '/booking/layanan',
      name: 'bookingService',
      builder: (c, s) =>
          BookingLayananScreen(initialDraft: s.extra as BookingDraft?),
    ),
    GoRoute(
      path: '/booking/tanggal',
      name: 'bookingDate',
      builder: (c, s) => BookingTanggalScreen(
        draft: s.extra as BookingDraft? ?? const BookingDraft(),
      ),
    ),
    GoRoute(
      path: '/booking/waktu',
      name: 'bookingTime',
      builder: (c, s) => BookingWaktuScreen(
        draft: s.extra as BookingDraft? ?? const BookingDraft(),
      ),
    ),
    GoRoute(
      path: '/booking/konfirmasi',
      name: 'bookingConfirmation',
      builder: (c, s) => BookingKonfirmasiScreen(
        draft: s.extra as BookingDraft? ?? const BookingDraft(),
      ),
    ),
    GoRoute(
      path: '/booking/sukses',
      name: 'bookingSuccess',
      builder: (c, s) => BookingSuksesScreen(
        draft: s.extra as BookingDraft?,
      ),
    ),
    GoRoute(
      path: '/riwayat/detail',
      name: 'historyDetail',
      builder: (c, s) => RiwayatDetailScreen(
        booking: s.extra as BookingModel?,
      ),
    ),
    GoRoute(
      path: '/notifikasi',
      name: 'notifications',
      builder: (c, s) => const NotifikasiScreen(),
    ),
    GoRoute(
      path: '/akun/edit',
      name: 'accountEdit',
      builder: (c, s) => const EditProfilScreen(),
    ),
    GoRoute(
        path: '/akun/data-diri',
        name: 'accountPersonalData',
        builder: (c, s) => const DataDiriScreen()),
    GoRoute(
      path: '/akun/kendaraan',
      name: 'accountVehicles',
      builder: (c, s) => const KendaraanSayaScreen(),
    ),
    GoRoute(
        path: '/akun/alamat',
        name: 'accountAddress',
        builder: (c, s) => const AlamatSayaScreen()),
    GoRoute(
        path: '/akun/promo',
        name: 'accountPromos',
        builder: (c, s) => const PromoScreen()),
    GoRoute(
        path: '/akun/bantuan',
        name: 'accountHelp',
        builder: (c, s) => const BantuanScreen()),
    GoRoute(
        path: '/akun/tentang',
        name: 'about',
        builder: (c, s) => const TentangScreen()),
    GoRoute(
        path: '/privasi',
        name: 'privacyPolicy',
        builder: (c, s) => const KebijakanPrivasiScreen()),
    GoRoute(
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
