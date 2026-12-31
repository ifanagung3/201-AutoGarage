import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';
import '../../services/admin_access_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_pressable.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key, this.authenticate});

  final Future<bool> Function(String email, String password)? authenticate;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  Future<bool> _authenticate(String email, String password) async {
    final credential =
        await AuthService.instance.signInWithEmail(email, password);
    final user = credential.user;
    if (user == null || !user.emailVerified) {
      await AuthService.instance.signOut();
      return false;
    }
    final allowed = await AdminAccessService.instance.isCurrentUserAdmin();
    if (!allowed) await AuthService.instance.signOut();
    return allowed;
  }

  Future<void> _handleAdminLogin() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final allowed = await (widget.authenticate ?? _authenticate)(
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (!mounted) return;
      if (!allowed) {
        setState(() => _errorMessage =
            'Akun Anda tidak memiliki hak akses administrator. Silakan login sebagai pelanggan.');
        return;
      }
      context.goNamed('adminDashboard');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = switch (error.code) {
            'wrong-password' ||
            'invalid-credential' ||
            'user-not-found' =>
              'Email atau kata sandi admin salah.',
            'network-request-failed' =>
              'Koneksi gagal. Periksa internet lalu coba lagi.',
            'too-many-requests' =>
              'Terlalu banyak percobaan. Silakan coba lagi nanti.',
            _ => 'Login admin gagal. Periksa akun lalu coba lagi.',
          });
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage =
            'Login admin gagal. Periksa koneksi dan konfigurasi akun lalu coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminNavy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Admin Brand Logo Header
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          'assets/images/201_auto_garage_brand_hd.png',
                          width: 112,
                          height: 112,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          excludeFromSemantics: true,
                        ),
                        Positioned(
                          right: -4,
                          bottom: -2,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.adminNavy,
                                width: 2.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.admin_panel_settings_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    Text(
                      'Portal Administrator',
                      style: context.text.headline.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Login khusus untuk pengelola 201 Auto Garage',
                      style: context.text.body.copyWith(
                        color: AppColors.textSubtle,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Error Message Banner
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerDark.withValues(alpha: 0.3),
                          borderRadius: AppRadius.mdAll,
                          border: Border.all(color: AppColors.danger),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: context.text.small
                                    .copyWith(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Email Input
                    TextFormField(
                      controller: _emailController,
                      enabled: !_isLoading,
                      keyboardType: TextInputType.emailAddress,
                      style: context.text.body.copyWith(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Email Admin',
                        labelStyle: context.text.body
                            .copyWith(color: AppColors.textSubtle),
                        prefixIcon: const Icon(Icons.email_outlined,
                            color: AppColors.primary),
                        filled: true,
                        fillColor: AppColors.adminSlate,
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.mdAll,
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (v) => v == null || !v.contains('@')
                          ? 'Email tidak valid'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // Password Input
                    TextFormField(
                      controller: _passwordController,
                      enabled: !_isLoading,
                      obscureText: _obscurePassword,
                      onFieldSubmitted: (_) => _handleAdminLogin(),
                      style: context.text.body.copyWith(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Kata Sandi',
                        labelStyle: context.text.body
                            .copyWith(color: AppColors.textSubtle),
                        prefixIcon: const Icon(Icons.lock_outline,
                            color: AppColors.primary),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textSubtle,
                          ),
                          onPressed: _isLoading
                              ? null
                              : () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                        ),
                        filled: true,
                        fillColor: AppColors.adminSlate,
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.mdAll,
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (v) => v == null || v.length < 6
                          ? 'Kata sandi minimal 6 karakter'
                          : null,
                    ),
                    const SizedBox(height: 24),

                    // Login Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: AppPressable(
                          child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleAdminLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.mdAll,
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'Masuk Administrator',
                                style: context.text.bodyLarge.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      )),
                    ),
                    const SizedBox(height: 20),

                    // Switch to Customer Sign In
                    // Versi web hanya untuk admin.
                    if (!kIsWeb)
                      TextButton(
                        onPressed: () => context.goNamed('signIn'),
                        child: Text(
                          '← Login Sebagai Pelanggan',
                          style: context.text.body.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
