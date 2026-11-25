import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/config/firebase_backend.dart';
import '../../services/admin_access_service.dart';
import '../../services/auth_service.dart';
import 'auth_visuals.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    this.emailOverride,
    this.checkVerified,
    this.resendVerification,
    this.signOut,
    this.onVerified,
  });

  final String? emailOverride;
  final Future<bool> Function()? checkVerified;
  final Future<void> Function()? resendVerification;
  final Future<void> Function()? signOut;
  final Future<void> Function(BuildContext context)? onVerified;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _isChecking = false;
  bool _isResending = false;

  String get _email {
    if (widget.emailOverride != null) return widget.emailOverride!;
    if (Firebase.apps.isEmpty) return '';
    return FirebaseBackend.auth.currentUser?.email ?? '';
  }

  Future<void> _handleCheckVerified() async {
    if (_isChecking || _isResending) return;
    setState(() => _isChecking = true);
    try {
      final verified = await (widget.checkVerified ??
          AuthService.instance.checkEmailVerified)();
      if (!mounted) return;
      if (!verified) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Email belum terverifikasi. Buka tautan di kotak masuk atau folder spam, lalu coba lagi.',
            ),
          ),
        );
        return;
      }

      if (widget.onVerified != null) {
        await widget.onVerified!(context);
        return;
      }
      await _routeAfterVerification();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = error.code == 'network-request-failed'
          ? 'Koneksi internet bermasalah. Coba lagi.'
          : 'Gagal memeriksa status verifikasi email.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memeriksa status verifikasi. Coba lagi.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _routeAfterVerification() async {
    final isAdmin = await AdminAccessService.instance.isCurrentUserAdmin();
    if (!mounted) return;
    if (isAdmin) {
      context.goNamed('adminDashboard');
      return;
    }

    bool profileCompleted = true;
    try {
      final uid = FirebaseBackend.auth.currentUser?.uid;
      if (uid != null) {
        final doc =
            await FirebaseBackend.firestore.collection('users').doc(uid).get();
        profileCompleted = doc.data()?['profileCompleted'] as bool? ?? false;
      }
    } catch (_) {
      profileCompleted = true;
    }

    if (!mounted) return;
    context.goNamed(profileCompleted ? 'home' : 'completeProfile');
  }

  Future<void> _handleResend() async {
    if (_isChecking || _isResending) return;
    setState(() => _isResending = true);
    try {
      await (widget.resendVerification ??
          AuthService.instance.sendEmailVerification)();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email verifikasi telah dikirim ulang.'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = error.code == 'too-many-requests'
          ? 'Terlalu sering mengirim email. Tunggu sebentar lalu coba lagi.'
          : 'Gagal mengirim ulang email verifikasi.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim ulang email verifikasi.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _handleSignOut() async {
    try {
      await (widget.signOut ?? AuthService.instance.signOut)();
    } catch (_) {}
    if (mounted) context.goNamed('signIn');
  }

  @override
  Widget build(BuildContext context) {
    final emailText = _email;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0E13),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: SizedBox(
                        width: 112,
                        height: 112,
                        child: ReferenceArtwork(logo: true),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF3B45).withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_unread_rounded,
                          color: Color(0xFFFF3B45),
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Verifikasi Email Anda',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: authInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      emailText.isEmpty
                          ? 'Kami telah mengirim tautan verifikasi ke alamat email Anda. Buka tautan tersebut untuk mengaktifkan akses booking, kendaraan, dan promo.'
                          : 'Kami telah mengirim tautan verifikasi ke $emailText. Buka tautan tersebut untuk mengaktifkan akses booking, kendaraan, dan promo.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        height: 1.55,
                        color: authMuted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    GradientAction(
                      onPressed:
                          (_isChecking || _isResending) ? null : _handleCheckVerified,
                      child: _isChecking
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Saya Sudah Verifikasi',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed:
                          (_isChecking || _isResending) ? null : _handleResend,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: authInk,
                        side: const BorderSide(color: authOutline),
                        minimumSize: const Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isResending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: authInk,
                              ),
                            )
                          : Text(
                              'Kirim Ulang Email Verifikasi',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed:
                          (_isChecking || _isResending) ? null : _handleSignOut,
                      child: Text(
                        'Keluar / Ganti Akun',
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          color: authMuted,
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
