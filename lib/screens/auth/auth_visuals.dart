import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';

const authInk = AppColors.authInk;
const authMuted = AppColors.authMuted;
const authInputBg = AppColors.authInputBg;
const authOutline = AppColors.authOutline;
const authGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.primary, AppColors.primaryDark],
);

/// The 201 Auto Garage brand logo used on the auth screens.
class ReferenceArtwork extends StatelessWidget {
  const ReferenceArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/201_auto_garage_brand_hd.png',
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true,
    );
  }
}

class GradientAction extends StatelessWidget {
  const GradientAction(
      {super.key, required this.child, required this.onPressed});
  final Widget child;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: authGradient,
          borderRadius: AppRadius.mdAll,
        ),
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontWeight: FontWeight.w400),
            minimumSize: const Size(0, 50),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
          child: child,
        ),
      );
}
