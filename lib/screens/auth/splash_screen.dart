import '../../core/config/firebase_backend.dart';
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../services/user_profile_service.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../services/admin_access_service.dart';
import 'auth_visuals.dart';
import '../../core/theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 800), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted) return;

    if (Firebase.apps.isEmpty) {
      context.goNamed('onboarding');
      return;
    }

    try {
      final user = FirebaseBackend.auth.currentUser;
      if (user == null) {
        context.goNamed('onboarding');
        return;
      }

      if (!user.emailVerified) {
        context.goNamed('verifyEmail');
        return;
      }

      // User already signed in and verified — check role and redirect accordingly.
      final isAdmin = await AdminAccessService.instance.isCurrentUserAdmin();
      final route = isAdmin
          ? 'adminDashboard'
          : await UserProfileService.customerHomeRoute(user.uid);
      if (!mounted) return;
      context.goNamed(route);
    } catch (_) {
      if (!mounted) return;
      context.goNamed('onboarding');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.authBg,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 190,
                  height: 190,
                  child: ReferenceArtwork(),
                ),
              ],
            ),
          ),
        ),
      );
}
