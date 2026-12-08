import '../../core/config/firebase_backend.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/user_profile_service.dart';
import 'auth_visuals.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/friendly_error.dart';
import 'package:flutter/services.dart';
import '../../core/utils/input_rules.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isLoading = false;

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('registerVehicle');
    }
  }

  Future<void> _completeProfile() async {
    if (_phoneController.text.trim().isEmpty ||
        _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua field harus diisi')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseBackend.auth.currentUser;
      if (user != null) {
        await UserProfileService.ensure(user);
        await FirebaseBackend.firestore
            .collection('users')
            .doc(user.uid)
            .update({
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'profileCompleted': true,
        });
        if (mounted) context.goNamed('registerVehicle');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(friendlyError(e,
                  fallback: 'Profil belum tersimpan. Coba lagi.')),
              backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.authBg,
        appBar: AppBar(
          backgroundColor: AppColors.authBg,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: authInk),
            onPressed: _handleBack,
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 29),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    Text(
                      'Your Profile',
                      textAlign: TextAlign.center,
                      style: context.text.headline.copyWith(
                        fontWeight: FontWeight.w700,
                        color: authInk,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Lengkapi profil Anda untuk melanjutkan',
                      textAlign: TextAlign.center,
                      style: context.text.body.copyWith(color: authMuted),
                    ),
                    const SizedBox(height: 36),

                    // Phone Number Input
                    TextField(
                      controller: _phoneController,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(InputLimits.phone)
                      ],
                      keyboardType: TextInputType.phone,
                      enabled: !_isLoading,
                      style: context.text.body.copyWith(color: authInk),
                      decoration: InputDecoration(
                        hintText: 'Nomor Telepon',
                        hintStyle: context.text.body.copyWith(color: authMuted),
                        filled: true,
                        fillColor: authInputBg,
                        prefixIcon: const Icon(Icons.phone_outlined,
                            size: 23, color: authMuted),
                        prefixIconConstraints:
                            const BoxConstraints(minWidth: 54),
                        border: OutlineInputBorder(
                            borderRadius: AppRadius.mdAll,
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: AppRadius.mdAll,
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.mdAll,
                          borderSide:
                              const BorderSide(color: AppColors.primary),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 18),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Address Input
                    TextField(
                      controller: _addressController,
                      maxLines: 3,
                      enabled: !_isLoading,
                      style: context.text.body.copyWith(color: authInk),
                      decoration: InputDecoration(
                        hintText: 'Alamat Lengkap',
                        hintStyle: context.text.body.copyWith(color: authMuted),
                        filled: true,
                        fillColor: authInputBg,
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 40),
                          child: Icon(Icons.location_on_outlined,
                              size: 23, color: authMuted),
                        ),
                        prefixIconConstraints:
                            const BoxConstraints(minWidth: 54),
                        border: OutlineInputBorder(
                            borderRadius: AppRadius.mdAll,
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: AppRadius.mdAll,
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.mdAll,
                          borderSide:
                              const BorderSide(color: AppColors.primary),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 18),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Complete Button
                    GradientAction(
                      onPressed: _isLoading ? null : _completeProfile,
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text('Complete Profile',
                              style: context.text.bodyLarge),
                    ),
                    const SizedBox(height: 16),

                    // Skip Button
                    Center(
                      child: TextButton(
                        onPressed: () => context.goNamed('registerVehicle'),
                        child: Text(
                          'Lewati',
                          style: context.text.body.copyWith(
                            fontWeight: FontWeight.w500,
                            color: authMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }
}
