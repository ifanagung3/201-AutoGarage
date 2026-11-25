import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/firebase_backend.dart';

class SavedAddressItem {
  final String id;
  final String label;
  final String fullAddress;

  const SavedAddressItem({
    required this.id,
    required this.label,
    required this.fullAddress,
  });

  factory SavedAddressItem.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final label = (data['label'] as String?)?.trim() ?? '';
    final fullAddress =
        ((data['fullAddress'] ?? data['address']) as String?)?.trim() ?? '';
    return SavedAddressItem(id: id, label: label, fullAddress: fullAddress);
  }
}

abstract class AddressRepository {
  Future<List<SavedAddressItem>> listAddresses(String userId);
  Future<void> addAddress(String userId, String label, String fullAddress);
  Future<void> updateAddress(
    String userId,
    String addressId,
    String label,
    String fullAddress,
  );
  Future<void> deleteAddress(String userId, String addressId);
}

class FirestoreAddressRepository implements AddressRepository {
  const FirestoreAddressRepository();

  CollectionReference<Map<String, dynamic>> _collection(String userId) {
    return FirebaseBackend.firestore
        .collection('users')
        .doc(userId)
        .collection('addresses');
  }

  @override
  Future<List<SavedAddressItem>> listAddresses(String userId) async {
    final col = _collection(userId);
    var snapshot = await col.orderBy('createdAt', descending: true).get();

    // One-time migration from legacy device-only storage if present.
    if (snapshot.docs.isEmpty) {
      final migrated = await _migrateLegacyLocalAddresses(userId, col);
      if (migrated) {
        snapshot = await col.orderBy('createdAt', descending: true).get();
      }
    }

    return snapshot.docs
        .map((doc) => SavedAddressItem.fromFirestore(doc.id, doc.data()))
        .where((item) => item.label.isNotEmpty && item.fullAddress.isNotEmpty)
        .toList();
  }

  Future<bool> _migrateLegacyLocalAddresses(
    String userId,
    CollectionReference<Map<String, dynamic>> col,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacyKey = AlamatSayaScreen.legacyStorageKeyFor(userId);
      final encoded = prefs.getString(legacyKey);
      if (encoded == null || encoded.isEmpty) return false;

      final decoded = jsonDecode(encoded) as List;
      var migratedAny = false;
      for (final raw in decoded) {
        if (raw is! Map) continue;
        final label = (raw['label'] as String?)?.trim() ?? '';
        final fullAddress =
            ((raw['fullAddress'] ?? raw['address']) as String?)?.trim() ?? '';
        if (label.isEmpty || fullAddress.isEmpty) continue;
        await col.add({
          'label': label,
          'fullAddress': fullAddress,
          'createdAt': FieldValue.serverTimestamp(),
        });
        migratedAny = true;
      }
      await prefs.remove(legacyKey);
      return migratedAny;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> addAddress(
    String userId,
    String label,
    String fullAddress,
  ) async {
    await _collection(userId).add({
      'label': label.trim(),
      'fullAddress': fullAddress.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateAddress(
    String userId,
    String addressId,
    String label,
    String fullAddress,
  ) async {
    await _collection(userId).doc(addressId).update({
      'label': label.trim(),
      'fullAddress': fullAddress.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteAddress(String userId, String addressId) async {
    await _collection(userId).doc(addressId).delete();
  }
}

/// Used only in offline widget tests when Firebase is not initialized.
class InMemoryAddressRepository implements AddressRepository {
  static final Map<String, List<SavedAddressItem>> _byUser = {};
  static int _counter = 0;

  const InMemoryAddressRepository();

  static void clear() {
    _byUser.clear();
    _counter = 0;
  }

  @override
  Future<List<SavedAddressItem>> listAddresses(String userId) async {
    return List<SavedAddressItem>.unmodifiable(_byUser[userId] ?? const []);
  }

  @override
  Future<void> addAddress(
    String userId,
    String label,
    String fullAddress,
  ) async {
    final list = _byUser.putIfAbsent(userId, () => []);
    list.insert(
      0,
      SavedAddressItem(
        id: 'addr-${++_counter}',
        label: label.trim(),
        fullAddress: fullAddress.trim(),
      ),
    );
  }

  @override
  Future<void> updateAddress(
    String userId,
    String addressId,
    String label,
    String fullAddress,
  ) async {
    final list = _byUser[userId];
    if (list == null) return;
    final idx = list.indexWhere((item) => item.id == addressId);
    if (idx == -1) return;
    list[idx] = SavedAddressItem(
      id: addressId,
      label: label.trim(),
      fullAddress: fullAddress.trim(),
    );
  }

  @override
  Future<void> deleteAddress(String userId, String addressId) async {
    _byUser[userId]?.removeWhere((item) => item.id == addressId);
  }
}

class AlamatSayaScreen extends StatefulWidget {
  /// Overrides the signed-in user's id; used by tests.
  final String? userId;
  final AddressRepository? repository;

  const AlamatSayaScreen({super.key, this.userId, this.repository});

  static String legacyStorageKeyFor(String userId) => 'saved_addresses_$userId';

  @override
  State<AlamatSayaScreen> createState() => _AlamatSayaScreenState();
}

class _AlamatSayaScreenState extends State<AlamatSayaScreen> {
  List<SavedAddressItem> _addresses = [];
  bool _isLoading = true;
  String? _loadError;

  String? get _userId =>
      widget.userId ??
      (Firebase.apps.isEmpty ? null : FirebaseBackend.auth.currentUser?.uid);

  AddressRepository get _repository =>
      widget.repository ??
      (Firebase.apps.isEmpty
          ? const InMemoryAddressRepository()
          : const FirestoreAddressRepository());

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  @override
  void didUpdateWidget(covariant AlamatSayaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.repository != widget.repository) {
      _loadAddresses();
    }
  }

  Future<void> _loadAddresses() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    final uid = _userId;
    if (uid == null) {
      setState(() {
        _isLoading = false;
        _loadError = 'Silakan masuk untuk mengelola alamat.';
      });
      return;
    }
    try {
      final addresses = await _repository.listAddresses(uid);
      if (mounted) {
        setState(() {
          _addresses = addresses;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Gagal memuat alamat dari server: $error';
        });
      }
    }
  }

  Future<void> _editAddress([int? index]) async {
    final existing = index == null ? null : _addresses[index];
    final draft = await showDialog<_AddressDraft>(
      context: context,
      builder: (context) => _AddressEditorDialog(initialAddress: existing),
    );
    if (draft == null || !mounted) return;
    final uid = _userId;
    if (uid == null) return;

    try {
      if (existing == null) {
        await _repository.addAddress(uid, draft.label, draft.fullAddress);
      } else {
        await _repository.updateAddress(
          uid,
          existing.id,
          draft.label,
          draft.fullAddress,
        );
      }
      await _loadAddresses();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan alamat: $error')),
        );
      }
    }
  }

  Future<void> _deleteAddress(int index) async {
    final target = _addresses[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus alamat?'),
        content: Text('Alamat "${target.label}" akan dihapus dari akun Anda.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final uid = _userId;
    if (uid == null) return;

    try {
      await _repository.deleteAddress(uid, target.id);
      await _loadAddresses();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus alamat: $error')),
        );
      }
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
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Alamat Saya'),
          leading: IconButton(
            icon: const BackButtonIcon(),
            onPressed: _handleBack,
          ),
        ),
        body: _buildBody(),
        floatingActionButton: FloatingActionButton(
          onPressed: _isLoading ? null : () => _editAddress(),
          backgroundColor: const Color(0xFFFF3B45),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _loadAddresses,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_addresses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_outlined, size: 48),
              const SizedBox(height: 12),
              Text(
                'Belum ada alamat tersimpan',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Tambahkan alamat untuk disinkronkan di semua perangkat Anda.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Alamat tersinkron otomatis dengan akun Anda.',
          style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 8),
        for (var index = 0; index < _addresses.length; index++)
          _AddressCard(
            address: _addresses[index],
            onEdit: () => _editAddress(index),
            onDelete: () => _deleteAddress(index),
          ),
      ],
    );
  }
}

class _AddressDraft {
  final String label;
  final String fullAddress;

  const _AddressDraft({required this.label, required this.fullAddress});
}

class _AddressCard extends StatelessWidget {
  final SavedAddressItem address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFF3B45),
          child: Icon(Icons.location_on, color: Colors.white),
        ),
        title: Text(
          address.label,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          address.fullAddress,
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        trailing: Wrap(
          children: [
            IconButton(
              tooltip: 'Edit alamat',
              icon: const Icon(Icons.edit),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: 'Hapus alamat',
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressEditorDialog extends StatefulWidget {
  final SavedAddressItem? initialAddress;

  const _AddressEditorDialog({required this.initialAddress});

  @override
  State<_AddressEditorDialog> createState() => _AddressEditorDialogState();
}

class _AddressEditorDialogState extends State<_AddressEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _addressController;

  @override
  void initState() {
    super.initState();
    _labelController =
        TextEditingController(text: widget.initialAddress?.label ?? '');
    _addressController =
        TextEditingController(text: widget.initialAddress?.fullAddress ?? '');
  }

  @override
  void dispose() {
    _labelController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title:
          Text(widget.initialAddress == null ? 'Tambah Alamat' : 'Edit Alamat'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _labelController,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Label'),
              validator: _requiredValidator,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _addressController,
              maxLength: 300,
              decoration: const InputDecoration(labelText: 'Alamat lengkap'),
              maxLines: 3,
              validator: _requiredValidator,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              _AddressDraft(
                label: _labelController.text.trim(),
                fullAddress: _addressController.text.trim(),
              ),
            );
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    return null;
  }
}
