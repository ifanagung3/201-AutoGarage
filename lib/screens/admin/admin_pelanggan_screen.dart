import '../../core/config/firebase_backend.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_load_more.dart';
import '../../core/utils/friendly_error.dart';
import '../../services/booking_service.dart';

class AdminPelangganScreen extends StatefulWidget {
  const AdminPelangganScreen(
      {super.key,
      this.customersStream,
      this.olderCustomers,
      this.bookingCount});

  /// Untuk tes; halaman pertama pelanggan.
  final Stream<List<Map<String, dynamic>>>? customersStream;

  /// Untuk tes; satu halaman pelanggan setelah ID `afterId`.
  final Future<List<Map<String, dynamic>>> Function(String afterId)?
      olderCustomers;

  /// Untuk tes; jumlah booking seorang pelanggan.
  final Future<int> Function(String userId)? bookingCount;

  @override
  State<AdminPelangganScreen> createState() => _AdminPelangganScreenState();
}

class _AdminPelangganScreenState extends State<AdminPelangganScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  late Stream<List<Map<String, dynamic>>> _customers;
  // Halaman pertama realtime; halaman berikutnya dibaca sekali per tekan
  // "Muat lebih banyak", jadi halaman yang sudah tampil tidak dibaca ulang.
  List<Map<String, dynamic>> _firstPage = const [];
  final List<Map<String, dynamic>> _older = [];
  bool _olderHasMore = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _customers = _streamPelanggan();
  }

  void _refreshCustomers() => setState(() {
        _customers = _streamPelanggan();
        _older.clear();
        _olderHasMore = true;
      });

  bool get _hasMore =>
      _older.isEmpty ? _firstPage.length >= adminPageSize : _olderHasMore;

  // Diurutkan menurut ID dokumen supaya halaman berikutnya bisa dilanjutkan
  // tepat setelah pelanggan terakhir yang sudah tampil.
  Query<Map<String, dynamic>> get _query =>
      FirebaseBackend.firestore.collection('users').where('role',
          whereIn: ['user', 'customer']).orderBy(FieldPath.documentId);

  static List<Map<String, dynamic>> _rows(
          QuerySnapshot<Map<String, dynamic>> snapshot) =>
      snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();

  Stream<List<Map<String, dynamic>>> _streamPelanggan() {
    return widget.customersStream ??
        _query.limit(adminPageSize).snapshots().map(_rows);
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    final afterId =
        (_older.isNotEmpty ? _older.last : _firstPage.last)['id'] as String;
    setState(() => _loadingMore = true);
    try {
      final page = await (widget.olderCustomers?.call(afterId) ??
          _query.startAfter([afterId]).limit(adminPageSize).get().then(_rows));
      if (!mounted) return;
      setState(() {
        _older.addAll(page);
        _olderHasMore = page.length >= adminPageSize;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(error,
              fallback: 'Pelanggan lain gagal dimuat. Coba lagi.'))));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softBg,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        title: Text('Data Pelanggan',
            style: context.text.title.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ),
      body: SafeArea(
          top: false,
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Cari nama pelanggan, email, atau nomor HP...',
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    prefixIcon:
                        const Icon(Icons.search, color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.cardBg,
                    border: OutlineInputBorder(
                        borderRadius: AppRadius.lgAll,
                        borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
              ),
              Expanded(
                child: AppRefresh(
                    onResubscribe: _refreshCustomers,
                    builder: (_) => StreamBuilder<List<Map<String, dynamic>>>(
                          stream: _customers,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              final error = snapshot.error;
                              final denied = error is FirebaseException &&
                                  error.code == 'permission-denied';
                              return AppErrorState(
                                  title: 'Pelanggan gagal dimuat',
                                  message: denied
                                      ? 'Akses pelanggan ditolak. Periksa role admin dan Firestore Rules.'
                                      : 'Gagal menyinkronkan pelanggan. Periksa koneksi internet.',
                                  onRetry: () => setState(
                                      () => _customers = _streamPelanggan()));
                            }
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const AppSkeletonList(itemHeight: 76);
                            }

                            _firstPage = snapshot.data ?? [];
                            final seen = {for (final p in _firstPage) p['id']};
                            final allPelanggan = [
                              ..._firstPage,
                              ..._older.where((p) => !seen.contains(p['id'])),
                            ];
                            // Halaman penuh berarti mungkin masih ada
                            // pelanggan lain di server.
                            final hasMore = _hasMore;
                            final filtered = allPelanggan.where((p) {
                              final q = _searchQuery.trim().toLowerCase();
                              return (p['name'] ?? '')
                                      .toLowerCase()
                                      .contains(q) ||
                                  (p['email'] ?? '')
                                      .toLowerCase()
                                      .contains(q) ||
                                  (p['phone'] ?? '').toLowerCase().contains(q);
                            }).toList();

                            if (filtered.isEmpty && !hasMore) {
                              return AppEmptyState(
                                  icon: Icons.people_outline,
                                  title: allPelanggan.isEmpty
                                      ? 'Belum ada pelanggan terdaftar di database'
                                      : 'Pelanggan tidak ditemukan');
                            }

                            return ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              itemCount: filtered.length + (hasMore ? 1 : 0),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) => index ==
                                      filtered.length
                                  ? AppLoadMoreButton(
                                      onPressed: _loadMore,
                                      loading: _loadingMore)
                                  : AppFadeIn(
                                      index: index,
                                      child: (() {
                                        final pelanggan = filtered[index];
                                        return _PelangganCard(
                                            pelanggan: pelanggan,
                                            bookingCount: widget.bookingCount ??
                                                BookingService.instance
                                                    .countCustomerBookings);
                                      })(),
                                    ),
                            );
                          },
                        )),
              ),
            ],
          )),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class _PelangganCard extends StatelessWidget {
  final Map<String, dynamic> pelanggan;
  const _PelangganCard({required this.pelanggan, required this.bookingCount});
  final Future<int> Function(String userId) bookingCount;

  void _showDetailDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pelanggan['name'] ?? 'Pelanggan',
                style: context.text.titleLarge.copyWith(
                    color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            _InfoRow('Email', pelanggan['email'] ?? '-'),
            _InfoRow('Nomor HP', pelanggan['phone'] ?? '-'),
            _InfoRow('Alamat', pelanggan['address'] ?? '-'),
            _InfoRow(
                'Tanggal Daftar',
                pelanggan['createdAt']?.toDate()?.toString().split(' ')[0] ??
                    '-'),
            // Dihitung dari koleksi bookings: dokumen pengguna tidak
            // menyimpan jumlah booking.
            FutureBuilder<int>(
              future: bookingCount('${pelanggan['id'] ?? ''}'),
              builder: (context, snap) => _InfoRow(
                  'Total Booking',
                  snap.hasData
                      ? '${snap.data}'
                      : snap.hasError
                          ? '-'
                          : 'Memuat...'),
            ),
            _InfoRow('Status',
                pelanggan['isActive'] ?? true ? 'Aktif' : 'Tidak Aktif',
                isStatus: true),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                (pelanggan['name'] as String? ?? '').trim().isEmpty
                    ? 'P'
                    : (pelanggan['name'] as String).trim()[0].toUpperCase(),
                style: context.text.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pelanggan['name'] ?? 'Pelanggan',
                    style: context.text.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    )),
                const SizedBox(height: 2),
                Text(pelanggan['email'] ?? '-',
                    style: context.text.small
                        .copyWith(color: AppColors.textMuted)),
                const SizedBox(height: 2),
                Text(pelanggan['phone'] ?? '-',
                    style: context.text.small
                        .copyWith(color: AppColors.textSubtle)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded,
                color: AppColors.primary),
            onPressed: () => _showDetailDialog(context),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  final bool isStatus;
  const _InfoRow(this.label, this.value, {this.isStatus = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: context.text.small.copyWith(
                    color: AppColors.textMuted, fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: isStatus
                ? Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: value == 'Aktif'
                          ? AppColors.success.withValues(alpha: 0.2)
                          : AppColors.danger.withValues(alpha: 0.2),
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Text(value,
                        style: context.text.small.copyWith(
                            color: value == 'Aktif'
                                ? AppColors.success
                                : AppColors.danger,
                            fontWeight: FontWeight.bold)),
                  )
                : Text(value,
                    style: context.text.small.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
