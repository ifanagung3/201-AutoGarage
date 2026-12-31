import 'widgets/admin_card_grid.dart';
import '../../core/config/firebase_backend.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../core/theme/app_haptics.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';
import '../../core/utils/input_rules.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_confirm_sheet.dart';
import '../../widgets/app_controller_scope.dart';

class AdminPromoScreen extends StatefulWidget {
  const AdminPromoScreen({super.key, this.promosStream});

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<Map<String, dynamic>>>? promosStream;

  @override
  State<AdminPromoScreen> createState() => _AdminPromoScreenState();
}

class _AdminPromoScreenState extends State<AdminPromoScreen> {
  FirebaseFirestore get _db => FirebaseBackend.firestore;

  Stream<List<Map<String, dynamic>>> _streamPromos() {
    return _db.collection('promos').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  void _showFirebaseError(String action, Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(friendlyError(error, fallback: 'Gagal $action. Coba lagi.')),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _showPromoDialog({Map<String, dynamic>? promo}) {
    final isEditing = promo != null;
    final titleController = TextEditingController(text: promo?['title'] ?? '');
    final codeController = TextEditingController(text: promo?['code'] ?? '');
    final discountController = TextEditingController(
      text: (promo?['discount'] ?? '').toString().replaceAll('%', ''),
    );

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AppControllerScope(
          controllers: [titleController, codeController, discountController],
          child: AlertDialog(
            backgroundColor: AppColors.cardBg,
            title: Text(
              isEditing ? 'Edit Promo' : 'Tambah Promo Baru',
              style: context.text.body.copyWith(
                  color: AppColors.textPrimary, fontWeight: FontWeight.bold),
            ),
            content: Form(
              key: formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    maxLength: InputLimits.promoTitle,
                    validator: (v) => validateRequired(v, label: 'Judul promo'),
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                        labelText: 'Judul Promo',
                        labelStyle: TextStyle(color: AppColors.textMuted)),
                  ),
                  TextFormField(
                    controller: codeController,
                    maxLength: InputLimits.promoCode,
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) => validateRequired(v, label: 'Kode promo'),
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                        labelText: 'Kode Promo',
                        labelStyle: TextStyle(color: AppColors.textMuted)),
                  ),
                  TextFormField(
                    controller: discountController,
                    validator: validateDiscount,
                    style: const TextStyle(color: AppColors.textPrimary),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Besar Diskon (%)',
                        labelStyle: TextStyle(color: AppColors.textMuted)),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
              AppPressable(
                  child: ElevatedButton(
                onPressed: () async {
                  final discount = parseDiscount(discountController.text);
                  if (formKey.currentState!.validate() && discount != null) {
                    try {
                      final data = {
                        'title': titleController.text.trim(),
                        'code': codeController.text.trim().toUpperCase(),
                        'discount': '$discount%',
                        'isActive': promo?['isActive'] ?? true,
                        'updatedAt': FieldValue.serverTimestamp(),
                      };

                      if (isEditing && promo['id'] != null) {
                        await _db
                            .collection('promos')
                            .doc(promo['id'])
                            .update(data);
                      } else {
                        data['createdAt'] = FieldValue.serverTimestamp();
                        await _db.collection('promos').add(data);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (error) {
                      _showFirebaseError('menyimpan promo', error);
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary),
                child: Text(isEditing ? 'Simpan' : 'Tambah'),
              )),
            ],
          )),
    );
  }

  Future<void> _confirmDeletePromo(String id, String title) async {
    final confirmed = await showAppConfirmSheet(
      context,
      title: 'Hapus promo?',
      message:
          'Promo "$title" akan dihapus dan tidak tampil lagi untuk pelanggan.',
      confirmLabel: 'Hapus promo',
      destructive: true,
    );
    if (!confirmed) return;
    AppHaptics.destructive();
    try {
      await _db.collection('promos').doc(id).delete();
    } catch (error) {
      _showFirebaseError('menghapus promo', error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softBg,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        title: Text('Kelola Promo',
            style: context.text.title.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ),
      body: SafeArea(
          top: false,
          child: AppRefresh(
              builder: (_) => StreamBuilder<List<Map<String, dynamic>>>(
                    stream: widget.promosStream ?? _streamPromos(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const AppSkeletonList(itemHeight: 110);
                      }
                      if (snapshot.hasError) {
                        return AppErrorState(
                            title: 'Promo gagal dimuat',
                            onRetry: () => setState(() {}));
                      }

                      final promos = snapshot.data ?? [];
                      if (promos.isEmpty) {
                        return const AppEmptyState(
                            icon: Icons.local_offer_outlined,
                            title: 'Belum ada promo',
                            message: 'Tambahkan promo baru dengan tombol +.');
                      }
                      return AdminCardGrid(
                        // Ruang di bawah supaya tombol + tidak menutupi aksi.
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                        itemCount: promos.length,
                        itemBuilder: (context, index) => AppFadeIn(
                          index: index,
                          child: (() {
                            final promo = promos[index];
                            final bool isActive = promo['isActive'] ?? true;
                            final String id = promo['id'] ?? '';

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.cardBg,
                                borderRadius: AppRadius.lgAll,
                                border: Border.all(color: AppColors.outline),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(promo['title'] ?? '',
                                            style:
                                                context.text.bodyLarge.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textPrimary,
                                            )),
                                        const SizedBox(height: 4),
                                        Text('Kode: ${promo['code'] ?? ''}',
                                            style: context.text.small.copyWith(
                                                color: AppColors.textMuted)),
                                        Text(
                                            'Diskon: ${promo['discount'] ?? ''}',
                                            style: context.text.small.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primary)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        color: AppColors.primary, size: 20),
                                    tooltip: 'Edit promo',
                                    onPressed: () =>
                                        _showPromoDialog(promo: promo),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppColors.primary, size: 20),
                                    tooltip: 'Hapus promo',
                                    onPressed: () => _confirmDeletePromo(
                                        id, promo['title'] ?? 'Promo'),
                                  ),
                                  Switch(
                                    value: isActive,
                                    activeThumbColor: AppColors.primary,
                                    onChanged: (val) async {
                                      AppHaptics.selection();
                                      if (id.isNotEmpty) {
                                        try {
                                          await _db
                                              .collection('promos')
                                              .doc(id)
                                              .update({'isActive': val});
                                        } catch (error) {
                                          _showFirebaseError(
                                              'mengubah status promo', error);
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                            );
                          })(),
                        ),
                      );
                    },
                  ))),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPromoDialog(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
