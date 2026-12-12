import '../../core/config/firebase_backend.dart';
import 'package:flutter/material.dart';
import '../../core/utils/data_parse.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_haptics.dart';
import '../../services/notification_preference_service.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../core/utils/friendly_error.dart';
import '../../widgets/app_refresh.dart';

/// A single notification item loaded from Firestore.
class NotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime createdAt;
  final String category; // 'Booking' | 'Promo' | 'Info'
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.category,
    required this.isRead,
  });

  factory NotificationItem.fromFirestore(
      Map<String, dynamic> data, String docId) {
    return NotificationItem(
      id: docId,
      // Toleran terhadap jenis data yang salah: satu dokumen rusak tidak
      // boleh membuat seluruh daftar notifikasi gagal tampil.
      title: asString(data['title']),
      message: asString(data['message']),
      createdAt: asDateOrNull(data['createdAt']) ?? DateTime.now(),
      category: asStringOrNull(data['category']) ?? 'Info',
      isRead: data['isRead'] == true,
    );
  }

  /// Relative time label (e.g. "5 menit lalu").
  String get timeLabel {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }
}

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen(
      {super.key, this.notificationsStream, this.deleteNotification});

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<NotificationItem>>? notificationsStream;

  /// Untuk tes; bawaan menghapus dokumen di Firestore.
  final Future<void> Function(String id)? deleteNotification;

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  String _selectedFilter = 'Semua';
  bool _notificationsEnabled = true;
  bool _isPreferenceLoading = true;
  String? _preferenceError;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    try {
      final enabled = await NotificationPreferenceService.isEnabled();
      if (mounted) {
        setState(() {
          _notificationsEnabled = enabled;
          _isPreferenceLoading = false;
          _preferenceError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isPreferenceLoading = false;
          _preferenceError = friendlyError(error,
              fallback: 'Pengaturan notifikasi belum bisa dimuat. Coba lagi.');
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Firestore helpers
  // ---------------------------------------------------------------------------

  String? get _uid => FirebaseBackend.auth.currentUser?.uid;

  // Created once so changing the filter chip doesn't resubscribe the query.
  late Stream<List<NotificationItem>> _notifications = _stream();

  void _refreshNotifications() => setState(() => _notifications = _stream());

  /// Stream of this user's notifications, newest first.
  Stream<List<NotificationItem>> _stream() {
    final injected = widget.notificationsStream;
    if (injected != null) return injected;
    final uid = _uid;
    if (uid == null) return const Stream.empty();

    return FirebaseBackend.firestore
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => NotificationItem.fromFirestore(d.data(), d.id))
            .toList());
  }

  // Tanda "dibaca" tampil seketika lewat cache lokal Firestore; bila server
  // menolak, tandanya kembali dan pengguna diberi tahu.
  Future<void> _markRead(String docId) => _optimistic(FirebaseBackend.firestore
      .collection('notifications')
      .doc(docId)
      .update({'isRead': true}));

  Future<void> _optimistic(Future<void> write) async {
    try {
      await write;
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(friendlyError(error,
            fallback: 'Notifikasi belum ditandai dibaca. Coba lagi.')),
      ));
    }
  }

  Future<void> _markAllRead(List<NotificationItem> items) async {
    final batch = FirebaseBackend.firestore.batch();
    for (final item in items.where((i) => !i.isRead)) {
      batch.update(
        FirebaseBackend.firestore.collection('notifications').doc(item.id),
        {'isRead': true},
      );
    }
    await _optimistic(batch.commit());
  }

  /// ID yang baru digeser-hapus. Kartunya langsung disembunyikan agar
  /// Dismissible tidak muncul lagi di daftar sebelum Firestore mengirim
  /// data terbaru (penyebab layar merah).
  final _hidden = <String>{};

  /// Kartu yang dimunculkan lagi butuh key baru: Dismissible lama sudah
  /// berstatus "tergeser" dan tidak boleh kembali ke daftar.
  final _restored = <String, int>{};

  Future<void> _delete(String docId) async {
    setState(() => _hidden.add(docId));
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Notifikasi dihapus')));
    try {
      await (widget.deleteNotification ??
          (id) => FirebaseBackend.firestore
              .collection('notifications')
              .doc(id)
              .delete())(docId);
    } catch (error) {
      if (!mounted) return;
      // Server menolak: tampilkan lagi kartunya.
      setState(() {
        _hidden.remove(docId);
        _restored[docId] = (_restored[docId] ?? 0) + 1;
      });
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(friendlyError(error,
                fallback: 'Notifikasi belum terhapus. Coba lagi.'))));
    }
  }

  // ---------------------------------------------------------------------------

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('home');
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Booking':
        return Icons.build_circle_outlined;
      case 'Promo':
        return Icons.local_offer_outlined;
      case 'Info':
        return Icons.info_outline;
      default:
        return Icons.notifications_none;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Booking':
        return AppColors.primary;
      case 'Promo':
        return AppColors.categoryPink;
      case 'Info':
        return AppColors.warning;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Ada halaman di bawah: biarkan sistem yang pop, agar swipe back iOS
      // dan gesture back Android jalan. Tanpa itu, handler memakai fallback.
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.softBg,
        appBar: AppBar(
          backgroundColor: AppColors.cardBg,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: Text(
            'Notifikasi',
            style: context.text.title.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: _handleBack,
          ),
        ),
        body: SafeArea(
            top: false,
            child: _isPreferenceLoading
                ? const AppLoadingView()
                : _preferenceError != null
                    ? AppErrorState(
                        title: 'Pengaturan notifikasi gagal dimuat',
                        message: _preferenceError!,
                        onRetry: _loadNotificationPreference)
                    : !_notificationsEnabled
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.notifications_off_outlined,
                                    size: 64, color: AppColors.textSubtle),
                                const SizedBox(height: 12),
                                Text(
                                  'Notifikasi dinonaktifkan',
                                  style: context.text.bodyLarge.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Aktifkan notifikasi melalui Pengaturan untuk melihat update servis.',
                                  textAlign: TextAlign.center,
                                  style: context.text.small.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : AppRefresh(
                            onResubscribe: _refreshNotifications,
                            builder:
                                (_) => StreamBuilder<List<NotificationItem>>(
                                      stream: _notifications,
                                      builder: (context, snapshot) {
                                        final raw = snapshot.data ??
                                            const <NotificationItem>[];
                                        // Salin hanya bila ada kartu yang
                                        // sedang dihapus (daftar bisa besar).
                                        final allItems = _hidden.isEmpty
                                            ? raw
                                            : [
                                                for (final item in raw)
                                                  if (!_hidden
                                                      .contains(item.id))
                                                    item
                                              ];
                                        final unreadCount = allItems
                                            .where((i) => !i.isRead)
                                            .length;
                                        final filtered =
                                            _selectedFilter == 'Semua'
                                                ? allItems
                                                : allItems
                                                    .where((i) =>
                                                        i.category ==
                                                        _selectedFilter)
                                                    .toList();

                                        return Column(
                                          children: [
                                            // Mark-all-read action bar (shown only when there are unreads)
                                            if (unreadCount > 0)
                                              Container(
                                                color: AppColors.cardBg,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 20,
                                                        vertical: 6),
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.end,
                                                  children: [
                                                    Flexible(
                                                        child: TextButton(
                                                      onPressed: () =>
                                                          _markAllRead(
                                                              allItems),
                                                      child: Text(
                                                        'Tandai Semua Dibaca ($unreadCount)',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: context
                                                            .text.small
                                                            .copyWith(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: AppColors
                                                              .accentRed,
                                                        ),
                                                      ),
                                                    )),
                                                  ],
                                                ),
                                              ),

                                            // Category Filter Chips
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                      vertical: 10),
                                              color: Colors.white,
                                              width: double.infinity,
                                              // Wrap: chip turun ke baris
                                              // berikutnya di layar sempit.
                                              child: Wrap(
                                                runSpacing: 8,
                                                children: [
                                                  'Semua',
                                                  'Booking',
                                                  'Promo',
                                                  'Info'
                                                ].map((filter) {
                                                  final isSelected =
                                                      _selectedFilter == filter;
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            right: 8),
                                                    child: ChoiceChip(
                                                      label: Text(filter),
                                                      selected: isSelected,
                                                      selectedColor:
                                                          AppColors.primary,
                                                      labelStyle: context
                                                          .text.small
                                                          .copyWith(
                                                        fontWeight: isSelected
                                                            ? FontWeight.bold
                                                            : FontWeight.normal,
                                                        color: isSelected
                                                            ? Colors.white
                                                            : AppColors
                                                                .textMuted,
                                                      ),
                                                      onSelected: (selected) {
                                                        if (selected) {
                                                          AppHaptics
                                                              .selection();
                                                          setState(() =>
                                                              _selectedFilter =
                                                                  filter);
                                                        }
                                                      },
                                                    ),
                                                  );
                                                }).toList(),
                                              ),
                                            ),

                                            // Notification List
                                            Expanded(
                                              child: snapshot.connectionState ==
                                                      ConnectionState.waiting
                                                  ? const AppSkeletonList(
                                                      itemHeight: 76)
                                                  : snapshot.hasError
                                                      ? const AppErrorState(
                                                          title:
                                                              'Notifikasi gagal dimuat')
                                                      : filtered.isEmpty
                                                          ? const AppEmptyState(
                                                              icon: Icons
                                                                  .notifications_off_outlined,
                                                              title:
                                                                  'Belum Ada Notifikasi',
                                                              message:
                                                                  'Notifikasi terbaru Anda akan muncul di sini.')
                                                          : ListView.separated(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .all(20),
                                                              itemCount:
                                                                  filtered
                                                                      .length,
                                                              separatorBuilder: (_,
                                                                      __) =>
                                                                  const SizedBox(
                                                                      height:
                                                                          12),
                                                              itemBuilder:
                                                                  (context,
                                                                      index) {
                                                                final item =
                                                                    filtered[
                                                                        index];
                                                                final categoryColor =
                                                                    _getCategoryColor(
                                                                        item.category);

                                                                return Dismissible(
                                                                  key: Key(
                                                                      '${item.id}#${_restored[item.id] ?? 0}'),
                                                                  direction:
                                                                      DismissDirection
                                                                          .endToStart,
                                                                  background:
                                                                      Container(
                                                                    alignment:
                                                                        Alignment
                                                                            .centerRight,
                                                                    padding: const EdgeInsets
                                                                        .only(
                                                                        right:
                                                                            20),
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      color: AppColors
                                                                          .danger,
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              16),
                                                                    ),
                                                                    child: const Icon(
                                                                        Icons
                                                                            .delete_outline,
                                                                        color: Colors
                                                                            .white,
                                                                        size:
                                                                            28),
                                                                  ),
                                                                  onDismissed: (_) =>
                                                                      _delete(item
                                                                          .id),
                                                                  child:
                                                                      InkWell(
                                                                    onTap: () {
                                                                      _markRead(
                                                                          item.id);
                                                                      if (item.category ==
                                                                          'Booking') {
                                                                        context.goNamed(
                                                                            'serviceStatus');
                                                                      } else if (item
                                                                              .category ==
                                                                          'Promo') {
                                                                        context.goNamed(
                                                                            'accountPromos');
                                                                      }
                                                                    },
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            16),
                                                                    child:
                                                                        Container(
                                                                      padding: const EdgeInsets
                                                                          .all(
                                                                          16),
                                                                      decoration:
                                                                          BoxDecoration(
                                                                        color: AppColors
                                                                            .cardBg,
                                                                        borderRadius:
                                                                            BorderRadius.circular(16),
                                                                        border:
                                                                            Border.all(
                                                                          color: item.isRead
                                                                              ? AppColors.outline
                                                                              : const Color(0xFFFF3B45).withValues(alpha: 0.3),
                                                                        ),
                                                                        boxShadow: [
                                                                          BoxShadow(
                                                                            color:
                                                                                Colors.black.withValues(alpha: 0.03),
                                                                            blurRadius:
                                                                                8,
                                                                            offset:
                                                                                const Offset(0, 2),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                      child:
                                                                          Row(
                                                                        crossAxisAlignment:
                                                                            CrossAxisAlignment.start,
                                                                        children: [
                                                                          Container(
                                                                            padding:
                                                                                const EdgeInsets.all(10),
                                                                            decoration:
                                                                                BoxDecoration(
                                                                              color: categoryColor.withValues(alpha: 0.12),
                                                                              shape: BoxShape.circle,
                                                                            ),
                                                                            child:
                                                                                Icon(
                                                                              _getCategoryIcon(item.category),
                                                                              color: categoryColor,
                                                                              size: 22,
                                                                            ),
                                                                          ),
                                                                          const SizedBox(
                                                                              width: 14),
                                                                          Expanded(
                                                                            child:
                                                                                Column(
                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                              children: [
                                                                                Row(
                                                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                                  children: [
                                                                                    Expanded(
                                                                                      child: Text(
                                                                                        item.title,
                                                                                        style: context.text.body.copyWith(
                                                                                          fontWeight: item.isRead ? FontWeight.w600 : FontWeight.bold,
                                                                                          color: AppColors.textPrimary,
                                                                                        ),
                                                                                      ),
                                                                                    ),
                                                                                    if (!item.isRead)
                                                                                      Container(
                                                                                        width: 8,
                                                                                        height: 8,
                                                                                        decoration: const BoxDecoration(
                                                                                          color: AppColors.primary,
                                                                                          shape: BoxShape.circle,
                                                                                        ),
                                                                                      ),
                                                                                  ],
                                                                                ),
                                                                                const SizedBox(height: 4),
                                                                                Text(
                                                                                  item.message,
                                                                                  style: context.text.small.copyWith(
                                                                                    color: AppColors.textMuted,
                                                                                  ),
                                                                                ),
                                                                                const SizedBox(height: 8),
                                                                                Text(
                                                                                  item.timeLabel,
                                                                                  style: context.text.caption.copyWith(
                                                                                    color: AppColors.textSubtle,
                                                                                  ),
                                                                                ),
                                                                              ],
                                                                            ),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                );
                                                              },
                                                            ),
                                            ),
                                          ],
                                        );
                                      },
                                    ))),
      ),
    );
  }
}
