import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import '../../services/user_profile_service.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/admin_access_service.dart';
import 'auth_visuals.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _signInWithEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan password harus diisi')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await AuthService.instance.signInWithEmail(email, password);
      await _routeAfterLogin();
    } on FirebaseAuthException catch (e) {
      final msg = friendlyError(e, fallback: 'Login gagal. Coba lagi.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(friendlyError(e, fallback: 'Login gagal. Coba lagi.')),
              backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final credential = await AuthService.instance.signInWithGoogle();
      if (credential != null) await _routeAfterLogin();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e,
                fallback:
                    'Login Google gagal. Coba lagi atau pakai metode lain.')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithFacebook() async {
    setState(() => _isLoading = true);
    try {
      final credential = await AuthService.instance.signInWithFacebook();
      if (credential != null) await _routeAfterLogin();
    } catch (e) {
      if (mounted) {
        final message = friendlyError(e,
            fallback:
                'Login Facebook gagal. Coba lagi atau pakai metode lain.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithApple() async {
    setState(() => _isLoading = true);
    try {
      final credential = await AuthService.instance.signInWithApple();
      if (credential != null) await _routeAfterLogin();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e,
                fallback:
                    'Login Apple gagal. Coba lagi atau pakai metode lain.')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _routeAfterLogin() async {
    final user = AuthService.instance.currentUser;
    if (user != null && !user.emailVerified) {
      if (mounted) context.goNamed('verifyEmail');
      return;
    }
    final isAdmin = await AdminAccessService.instance.isCurrentUserAdmin();
    // Akun Google/Apple baru belum punya nomor HP & alamat: lengkapi dulu.
    final route = isAdmin || user == null
        ? (isAdmin ? 'adminDashboard' : 'home')
        : await UserProfileService.customerHomeRoute(user.uid);
    if (mounted) context.goNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.authBg,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.darkSlate,
                AppColors.authBg,
                AppColors.authBg,
                AppColors.darkNavy
              ],
              stops: [0, 0.35, 0.65, 1],
            ),
          ),
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(29, 40, 29, 32),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                            child: SizedBox(
                          width: 132,
                          height: 132,
                          child: ReferenceArtwork(),
                        )),
                        const SizedBox(height: 18),
                        Text(
                          'Selamat Datang Kembali',
                          textAlign: TextAlign.center,
                          style: context.text.headline.copyWith(
                            fontWeight: FontWeight.w700,
                            color: authInk,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Masuk ke akun Anda menggunakan\nemail atau akun sosial anda',
                          textAlign: TextAlign.center,
                          style: context.text.body
                              .copyWith(height: 1.6, color: authMuted),
                        ),
                        const SizedBox(height: 34),
                        _input(password: false),
                        const SizedBox(height: 22),
                        _input(password: true),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => context.goNamed('forgotPassword'),
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              minimumSize: const Size(48, 48),
                            ),
                            child: Text('Lupa password?',
                                style: context.text.body.copyWith(
                                  color: AppColors.primary,
                                )),
                          ),
                        ),
                        const SizedBox(height: 20),
                        GradientAction(
                          onPressed: _isLoading ? null : _signInWithEmail,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : Text('Masuk', style: context.text.bodyLarge),
                        ),
                        const SizedBox(height: 16),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Belum punya akun?',
                                  style: context.text.body
                                      .copyWith(color: authInk)),
                              TextButton(
                                onPressed: () => context.goNamed('signUp'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.only(left: 4),
                                  minimumSize: const Size(0, 48),
                                ),
                                child: Text('Daftar',
                                    style: context.text.body.copyWith(
                                      color: AppColors.primary,
                                    )),
                              ),
                            ]),
                        const SizedBox(height: 20),
                        Row(children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text('Atau masuk dengan',
                                style:
                                    context.text.body.copyWith(color: authInk)),
                          ),
                          const Expanded(child: Divider()),
                        ]),
                        const SizedBox(height: 24),
                        _social(
                          label: 'Masuk dengan Google',
                          icon: const CustomPaint(
                              size: Size(20, 20),
                              painter: _GoogleMarkPainter()),
                          onPressed: _isLoading ? null : _signInWithGoogle,
                        ),
                        if (!kIsWeb) ...[
                          const SizedBox(height: 12),
                          _social(
                            label: 'Masuk dengan Facebook',
                            icon: const Icon(Icons.facebook,
                                color: AppColors.facebookBlue, size: 22),
                            onPressed: _isLoading ? null : _signInWithFacebook,
                          ),
                        ],
                        if (!kIsWeb &&
                            defaultTargetPlatform == TargetPlatform.iOS) ...[
                          const SizedBox(height: 12),
                          _social(
                            label: 'Masuk dengan Apple',
                            icon: const Icon(Icons.apple,
                                color: Colors.white, size: 22),
                            onPressed: _isLoading ? null : _signInWithApple,
                          ),
                        ],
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

  Widget _input({required bool password}) => TextField(
        controller: password ? _passwordController : _emailController,
        obscureText: password && _obscurePassword,
        enabled: !_isLoading,
        autocorrect: false,
        enableSuggestions: !password,
        keyboardType: password
            ? TextInputType.visiblePassword
            : TextInputType.emailAddress,
        textInputAction: password ? TextInputAction.done : TextInputAction.next,
        autofillHints: password
            ? const [AutofillHints.password]
            : const [AutofillHints.email],
        onSubmitted: password
            ? (_) {
                if (!_isLoading) _signInWithEmail();
              }
            : null,
        style: context.text.body.copyWith(color: authInk),
        decoration: InputDecoration(
          hintText: password ? 'Password' : 'Email',
          hintStyle: context.text.body.copyWith(color: authMuted),
          filled: true,
          fillColor: authInputBg,
          prefixIcon: Icon(
              password
                  ? Icons.lock_outline_rounded
                  : Icons.mail_outline_rounded,
              size: 23,
              color: authMuted),
          prefixIconConstraints: const BoxConstraints(minWidth: 54),
          suffixIcon: password
              ? IconButton(
                  tooltip: _obscurePassword
                      ? 'Tampilkan password'
                      : 'Sembunyikan password',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: authMuted,
                      size: 23),
                )
              : null,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          border: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: const BorderSide(color: authOutline)),
          enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: const BorderSide(color: authOutline)),
          focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5)),
        ),
      );

  Widget _social(
      {required String label,
      required Widget icon,
      required VoidCallback? onPressed}) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 24,
            offset: Offset(0, 8),
          )
        ],
      ),
      child: AppPressable(
          child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: authInputBg,
          foregroundColor: authInk,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: authOutline),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(width: 24, height: 24, child: Center(child: icon)),
          const SizedBox(width: 12),
          Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge
                      .copyWith(fontWeight: FontWeight.w500))),
        ]),
      )),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    const bounds = Rect.fromLTWH(3, 3, 18, 18);
    const pi = 3.141592653589793;
    paint.color = AppColors.googleBlue;
    canvas.drawArc(bounds, 0, pi / 3, false, paint);
    paint.color = AppColors.googleGreen;
    canvas.drawArc(bounds, pi / 3, pi / 2, false, paint);
    paint.color = AppColors.googleYellow;
    canvas.drawArc(bounds, 5 * pi / 6, pi / 3, false, paint);
    paint.color = AppColors.googleRed;
    canvas.drawArc(bounds, 7 * pi / 6, 7 * pi / 12, false, paint);
    paint.color = AppColors.googleBlue;
    canvas.drawLine(const Offset(12, 12), const Offset(21, 12), paint);
    canvas.drawLine(const Offset(21, 12), const Offset(21, 15), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
