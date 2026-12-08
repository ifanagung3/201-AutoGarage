import '../../core/config/firebase_backend.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../services/user_profile_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';
import 'package:flutter/services.dart';
import '../../core/utils/input_rules.dart';

class DataDiriScreen extends StatefulWidget {
  const DataDiriScreen({super.key});

  @override
  State<DataDiriScreen> createState() => _DataDiriScreenState();
}

class _DataDiriScreenState extends State<DataDiriScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseBackend.auth.currentUser;
    if (user != null) {
      _emailController.text = user.email ?? '';
      _nameController.text = user.displayName ?? '';

      try {
        final doc = await FirebaseBackend.firestore
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          final data = doc.data()!;
          if ((data['name'] ?? '').isNotEmpty) {
            _nameController.text = data['name'];
          }
          _phoneController.text = data['phone'] ?? '';
          _addressController.text = data['address'] ?? '';
        }
      } catch (error) {
        debugPrint('Failed to load user details: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Data diri belum bisa dimuat. Periksa koneksi lalu coba lagi.'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveUserData() async {
    final user = FirebaseBackend.auth.currentUser;
    if (user == null) return;

    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama tidak boleh kosong')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await user.updateDisplayName(_nameController.text.trim());
      await UserProfileService.ensure(user, name: _nameController.text.trim());

      await FirebaseBackend.firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': _nameController.text.trim(),
        'email': user.email ?? _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Data diri berhasil diperbarui!'),
              backgroundColor: AppColors.success),
        );
        _handleBack(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(friendlyError(e,
                  fallback: 'Data diri belum tersimpan. Coba lagi.')),
              backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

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
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          backgroundColor: AppColors.cardBg,
          elevation: 0,
          title: Text('Data Diri',
              style: context.text.title.copyWith(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => _handleBack(context),
          ),
        ),
        body: SafeArea(
            top: false,
            child: _isLoading
                ? const AppLoadingView()
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: _nameController,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(InputLimits.name)
                          ],
                          style: context.text.body,
                          decoration: InputDecoration(
                            labelText: 'Nama Lengkap',
                            prefixIcon: const Icon(Icons.person_outline),
                            filled: true,
                            fillColor: AppColors.inputBg,
                            border: OutlineInputBorder(
                                borderRadius: AppRadius.mdAll,
                                borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _emailController,
                          enabled: false,
                          style: context.text.body
                              .copyWith(color: AppColors.textMuted),
                          decoration: InputDecoration(
                            labelText: 'Email',
                            prefixIcon: const Icon(Icons.email_outlined),
                            filled: true,
                            fillColor: AppColors.inputBg,
                            border: OutlineInputBorder(
                                borderRadius: AppRadius.mdAll,
                                borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _phoneController,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(InputLimits.phone)
                          ],
                          keyboardType: TextInputType.phone,
                          style: context.text.body,
                          decoration: InputDecoration(
                            labelText: 'Nomor Telepon / WhatsApp',
                            prefixIcon: const Icon(Icons.phone_outlined),
                            filled: true,
                            fillColor: AppColors.inputBg,
                            border: OutlineInputBorder(
                                borderRadius: AppRadius.mdAll,
                                borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _addressController,
                          maxLines: 3,
                          style: context.text.body,
                          decoration: InputDecoration(
                            labelText: 'Alamat Domisili',
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            filled: true,
                            fillColor: AppColors.inputBg,
                            border: OutlineInputBorder(
                                borderRadius: AppRadius.mdAll,
                                borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: AppPressable(
                              child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveUserData,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.mdAll),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white))
                                : Text('Simpan Perubahan',
                                    style: context.text.bodyLarge.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white)),
                          )),
                        ),
                      ],
                    ),
                  )),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }
}
