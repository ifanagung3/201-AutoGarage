import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/notification_preference_service.dart';

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  bool _notifikasi = true;
  bool _isLoading = true;
  bool _isSaving = false;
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
          _loadError = 'Gagal memuat pengaturan: $error';
        });
      }
    }
  }

  Future<void> _savePreference(bool value) async {
    final previousValue = _notifikasi;
    setState(() {
      _notifikasi = value;
      _isSaving = true;
    });
    try {
      await NotificationPreferenceService.setEnabled(value);
    } catch (error) {
      if (mounted) {
        setState(() => _notifikasi = previousValue);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan pengaturan: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Akun?'),
        content: const Text(
          'Akun, kendaraan, alamat, dan notifikasi dihapus permanen. '
          'Booking aktif dibatalkan. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isSaving = true);
    try {
      await AuthService.instance.deleteAccount();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final message = error.code == 'requires-recent-login'
          ? 'Masuk ulang terlebih dahulu, lalu coba hapus akun lagi.'
          : 'Gagal menghapus akun: ${error.message ?? error.code}';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus akun: $error')),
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
      canPop: false,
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
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_loadError!, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: _loadPreference,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    children: [
                      SwitchListTile(
                        title: Text('Notifikasi', style: GoogleFonts.poppins()),
                        subtitle: Text(
                          _isSaving
                              ? 'Menyimpan pengaturan...'
                              : 'Aktifkan notifikasi untuk update servis',
                          style: GoogleFonts.poppins(fontSize: 12),
                        ),
                        value: _notifikasi,
                        onChanged: _isSaving ? null : _savePreference,
                      ),
                      ListTile(
                        leading:
                            const Icon(Icons.delete_forever, color: Colors.red),
                        title: Text('Hapus Akun',
                            style: GoogleFonts.poppins(color: Colors.red)),
                        enabled: !_isSaving,
                        onTap: _deleteAccount,
                      ),
                    ],
                  ),
      ),
    );
  }
}
