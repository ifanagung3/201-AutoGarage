import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'auth_visuals.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_pressable.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.authBg,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 480,
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            children: [
                              Image.asset(
                                'assets/images/201_auto_garage_brand_hd.png',
                                width: 142,
                                height: 142,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                excludeFromSemantics: true,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Drive Better, We Care',
                                textAlign: TextAlign.center,
                                style: context.text.titleLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: authInk,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Mudah booking, harga transparan, layanan terpercaya.',
                                textAlign: TextAlign.center,
                                style: context.text.body.copyWith(
                                  height: 1.6,
                                  color: authMuted,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(
                            height: 210,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 180,
                                  height: 180,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        AppColors.primary
                                            .withValues(alpha: 0.18),
                                        AppColors.authBg.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.directions_car_filled_rounded,
                                  size: 118,
                                  color: AppColors.primary,
                                  shadows: [
                                    Shadow(
                                      color: AppColors.primaryGlow,
                                      blurRadius: 32,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: GradientAction(
                                  onPressed: () => context.goNamed('signIn'),
                                  child: Text(
                                    'Masuk',
                                    style: context.text.bodyLarge.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: AppPressable(
                                    child: OutlinedButton(
                                  onPressed: () => context.goNamed('signUp'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: authInk,
                                    side: const BorderSide(
                                      color: AppColors.textMuted,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: AppRadius.mdAll,
                                    ),
                                  ),
                                  child: Text(
                                    'Daftar Akun',
                                    style: context.text.body.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                )),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
