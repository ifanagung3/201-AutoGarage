import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Public copy of this policy, served by Firebase Hosting (`hosting/`).
const privacyPolicyUrl = 'https://autogarage-201.web.app/privacy';

class KebijakanPrivasiScreen extends StatelessWidget {
  const KebijakanPrivasiScreen({super.key});

  static const _sections = <(String, List<String>)>[
    (
      'Data yang kami kumpulkan',
      [
        'Akun: nama, alamat email, dan foto profil (jika masuk dengan Google).',
        'Profil: nomor telepon dan alamat yang Anda isi sendiri.',
        'Kendaraan: nama, merek, model, tahun, dan catatan kendaraan.',
        'Booking servis: layanan, tanggal dan jam, harga, serta status servis.',
        'Notifikasi: pesan status servis dan pilihan notifikasi Anda.',
        'Aplikasi tidak mengumpulkan lokasi GPS, kontak, foto galeri, atau data pembayaran, dan tidak menampilkan iklan.',
      ],
    ),
    (
      'Untuk apa data dipakai',
      [
        'Membuat dan mengamankan akun, termasuk verifikasi email.',
        'Memproses booking servis dan menampilkan statusnya.',
        'Menghubungi Anda terkait servis kendaraan.',
        'Menghitung perkiraan biaya servis.',
        'Data tidak dijual dan tidak dipakai untuk iklan.',
      ],
    ),
    (
      'Siapa yang dapat melihat data',
      [
        'Admin bengkel 201 Auto Garage, untuk mengelola booking.',
        'Google Firebase (Authentication dan Cloud Firestore), tempat data disimpan.',
        'Google Sign-In, jika Anda masuk dengan akun Google.',
      ],
    ),
    (
      'Keamanan',
      [
        'Data dikirim melalui koneksi terenkripsi (HTTPS).',
        'Setiap pengguna hanya dapat membaca datanya sendiri; hanya admin terverifikasi yang dapat mengelola booking.',
      ],
    ),
    (
      'Penghapusan data',
      [
        'Hapus akun kapan saja lewat Akun → Pengaturan → Hapus Akun.',
        'Profil, kendaraan, alamat, dan notifikasi dihapus permanen; booking yang masih berjalan dibatalkan.',
      ],
    ),
  ];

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
        if (!didPop) _handleBack(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          title: const Text('Kebijakan Privasi'),
          leading: IconButton(
            icon: const BackButtonIcon(),
            onPressed: () => _handleBack(context),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                'Berlaku sejak 26 November 2026',
                style: context.text.small.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              for (final (title, items) in _sections) ...[
                const SizedBox(height: 20),
                Text(
                  title,
                  style: context.text.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('•  ',
                            style: context.text.body
                                .copyWith(color: AppColors.textPrimary)),
                        Expanded(
                          child: Text(
                            item,
                            style: context.text.body.copyWith(
                              height: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 24),
              Text(
                'Versi lengkap:',
                style: context.text.small.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              InkWell(
                onTap: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: privacyPolicyUrl),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link disalin')),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    privacyPolicyUrl,
                    style: context.text.body.copyWith(
                      color: AppColors.accentRed,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
