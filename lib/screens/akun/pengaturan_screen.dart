import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/notification_preference_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../core/theme/app_haptics.dart';
import '../../core/utils/friendly_error.dart';
import '../../widgets/app_confirm_sheet.dart';

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key, this.deleteAccount});

  /// Untuk tes; bawaan memanggil [AuthService.deleteAccount].
  final Future<void> Function()? deleteAccount;

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  bool _notifikasi = true;
  bool _isLoading = true;
  bool _isDeleting = false;
  int _saveSeq = 0;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final value = await NotificationPreferenceService.isEnabled();
      if (mounted) {
        setState(() {
          _notifikasi = value;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = friendlyError(error,
              fallback: 'Pengaturan belum bisa dimuat. Coba lagi.');
        });
      }
    }
  }

  /// Optimis: toggle langsung berpindah, simpan berjalan di belakang. Bila
  /// gagal, toggle dikembalikan, tapi hanya untuk ketukan terakhir supaya
  /// ketukan cepat berturut-turut tidak saling menimpa.
  Future<void> _savePreference(bool value) async {
    final previousValue = _notifikasi;
    final seq = ++_saveSeq;
    setState(() => _notifikasi = value);
    try {
      await NotificationPreferenceService.setEnabled(value);
    } catch (error) {
      if (mounted && seq == _saveSeq) {
        setState(() => _notifikasi = previousValue);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(friendlyError(error,
                  fallback: 'Pengaturan belum tersimpan. Coba lagi.'))),
        );
      }
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showAppConfirmSheet(
      context,
      title: 'Hapus akun?',
      message: 'Akun, kendaraan, alamat, dan notifikasi dihapus permanen. '
          'Booking aktif dibatalkan. Tindakan ini tidak bisa dibatalkan.',
      confirmLabel: 'Hapus akun',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    AppHaptics.destructive();
    setState(() => _isDeleting = true);
    try {
      await (widget.deleteAccount ?? AuthService.instance.deleteAccount)();
      // Akun sudah tidak ada: tinggalkan layar ini agar tidak loading terus.
      if (mounted) context.goNamed('signIn');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      if (error.code == 'canceled') return;
      final message =
          friendlyError(error, fallback: 'Akun belum bisa dihapus. Coba lagi.');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(friendlyError(error,
                fallback: 'Akun belum bisa dihapus. Coba lagi.'))),
      );
    }
  }

  void _handleBack() {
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
          _handleBack();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengaturan'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _handleBack,
          ),
        ),
        body: SafeArea(
            top: false,
            child: _isLoading
                ? const AppLoadingView()
                : _loadError != null
                    ? AppErrorState(
                        title: 'Pengaturan gagal dimuat',
                        message: _loadError!,
                        onRetry: _loadPreference)
                    : ListView(
                        children: [
                          SwitchListTile(
                            title: Text('Notifikasi', style: context.text.body),
                            subtitle: Text(
                              'Aktifkan notifikasi untuk update servis',
                              style: context.text.small,
                            ),
                            value: _notifikasi,
                            onChanged: _isDeleting
                                ? null
                                : (value) {
                                    AppHaptics.selection();
                                    _savePreference(value);
                                  },
                          ),
                          ListTile(
                            leading: const Icon(Icons.delete_forever,
                                color: AppColors.danger),
                            title: Text('Hapus Akun',
                                style: context.text.body
                                    .copyWith(color: AppColors.danger)),
                            enabled: !_isDeleting,
                            onTap: _deleteAccount,
                          ),
                        ],
                      )),
      ),
    );
  }
}
