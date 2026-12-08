import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class TentangScreen extends StatelessWidget {
  const TentangScreen({super.key});

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('account');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _handleBack(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tentang Aplikasi'),
          leading: IconButton(
            icon: const BackButtonIcon(),
            onPressed: () => _handleBack(context),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/201_auto_garage_brand_hd.png',
                    width: 140,
                    height: 140,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                  const SizedBox(height: 24),
                  Text('201 Auto Garage',
                      style: context.text.display
                          .copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Versi 1.0.0',
                      style: context.text.bodyLarge
                          .copyWith(color: AppColors.textMuted)),
                  const SizedBox(height: 24),
                  Text(
                      'Aplikasi booking servis kendaraan terpercaya dan mudah digunakan.',
                      textAlign: TextAlign.center,
                      style: context.text.body),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
