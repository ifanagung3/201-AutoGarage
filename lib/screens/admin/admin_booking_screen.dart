import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking_model.dart';
import '../../models/garage_service.dart';
import '../../services/booking_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_states.dart';
import '../../widgets/app_fade_in.dart';
import '../../core/theme/app_haptics.dart';
import '../../widgets/app_pressable.dart';
import '../../core/utils/friendly_error.dart';
import '../../core/utils/input_rules.dart';
import '../../widgets/app_refresh.dart';
import '../../widgets/app_load_more.dart';
import '../../widgets/app_confirm_sheet.dart';
import '../../widgets/app_controller_scope.dart';

class AdminBookingScreen extends StatefulWidget {
  const AdminBookingScreen(
      {super.key,
      this.activeBookings,
      this.recentBookings,
      this.olderBookings,
      this.reschedule,
      this.slotUsage});

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<BookingModel>> Function()? activeBookings;

  /// Untuk tes; halaman pertama booking terbaru.
  final Stream<List<BookingModel>> Function()? recentBookings;

  /// Untuk tes; satu halaman booking yang lebih lama dari `after`.
  final Future<List<BookingModel>> Function(BookingModel after)? olderBookings;

  /// Untuk tes; bawaan memanggil [BookingService.rescheduleBooking].
  final Future<bool> Function(String bookingId,
      {required DateTime date, required String time})? reschedule;

  /// Untuk tes; bawaan memanggil [BookingService.getSlotUsage].
  final Future<Map<String, int>> Function(DateTime date)? slotUsage;

  @override
  State<AdminBookingScreen> createState() => _AdminBookingScreenState();
}

class _AdminBookingScreenState extends State<AdminBookingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  // Booking aktif selalu lengkap dan realtime. Riwayat: halaman pertama
  // realtime, halaman berikutnya dibaca sekali per tekan "Muat lebih banyak",
  // jadi halaman yang sudah tampil tidak dibaca ulang dari server. Stream
  // disimpan di State supaya mengetik di kolom cari tidak membuka listener baru.
  late Stream<List<BookingModel>> _active = _activeStream();
  late Stream<List<BookingModel>> _recent = _recentStream();
  List<BookingModel> _firstPage = const [];
  final List<BookingModel> _older = [];
  // Booking terakhir dari halaman yang terakhir dibaca; titik lanjut berikutnya.
  BookingModel? _cursor;
  bool _olderHasMore = true;
  bool _loadingMore = false;

  Stream<List<BookingModel>> _activeStream() =>
      widget.activeBookings?.call() ??
      BookingService.instance.streamActiveBookingsForAdmin();

  Stream<List<BookingModel>> _recentStream() =>
      widget.recentBookings?.call() ??
      BookingService.instance.streamAllBookings();

  void _resubscribe() => setState(() {
        _active = _activeStream();
        _recent = _recentStream();
        _older.clear();
        _cursor = null;
        _olderHasMore = true;
      });

  /// Ada kemungkinan booking lama lain di server: halaman terakhir yang
  /// dibaca penuh.
  bool get _hasMore =>
      _cursor == null ? _firstPage.length >= adminPageSize : _olderHasMore;

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    final after = _cursor ?? _firstPage.last;
    setState(() => _loadingMore = true);
    try {
      final page = await (widget.olderBookings?.call(after) ??
          BookingService.instance.getBookingsAfter(after));
      if (!mounted) return;
      setState(() {
        // Booking aktif sudah lengkap lewat stream aktif yang realtime; dari
        // halaman lama cukup ambil riwayatnya.
        _older.addAll(
            page.where((b) => BookingStatus.history.contains(b.status)));
        _olderHasMore = page.length >= adminPageSize;
        if (page.isNotEmpty) _cursor = page.last;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(error,
              fallback: 'Booking lama gagal dimuat. Coba lagi.'))));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabs.dispose();
    super.dispose();
  }

  // Admin manual booking — collects customer name/phone directly since
  // the booking is created under the admin account (no customer UID available).
  void _showManualBookingDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    // Kosong, bukan diisi contoh: contoh yang lupa dihapus ikut tersimpan
    // sebagai data asli. Contohnya ada di hintText.
    final formKey = GlobalKey<FormState>();
    final vehicleController = TextEditingController();
    final platController = TextEditingController();
    final yearController = TextEditingController();
    final kmController = TextEditingController();
    // Layanan dipilih dari katalog: firestore.rules hanya menerima booking
    // baru yang nama layanan dan harganya persis sama dengan katalog.
    var service = GarageServiceCatalog.services.first;
    String? option;
    // Walk-in biasanya dilayani hari ini pada jam berikutnya yang tersedia.
    var date = bookingDay(DateTime.now());
    var time = walkInDefaultTime(DateTime.now());

    showDialog(
      context: context,
      builder: (ctx) => AppControllerScope(
          controllers: [
            nameController,
            phoneController,
            vehicleController,
            platController,
            yearController,
            kmController,
          ],
          child: AlertDialog(
            backgroundColor: AppColors.cardBg,
            title: Text(
              'Tambah Booking Manual',
              style: context.text.body.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: StatefulBuilder(
              builder: (context, setLocal) => SingleChildScrollView(
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      TextFormField(
                        controller: nameController,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(InputLimits.name),
                        ],
                        validator: (v) => validateRequired(v, label: 'Nama'),
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Nama Pelanggan',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                      TextFormField(
                        controller: phoneController,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(InputLimits.phone),
                        ],
                        style: const TextStyle(color: AppColors.textPrimary),
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Nomor HP Pelanggan',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                      TextFormField(
                        controller: vehicleController,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(
                              InputLimits.brand + InputLimits.model),
                        ],
                        validator: (v) =>
                            validateRequired(v, label: 'Kendaraan'),
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Kendaraan',
                          hintText: 'contoh Toyota Avanza',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                      TextFormField(
                        controller: platController,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(InputLimits.plate),
                        ],
                        textCapitalization: TextCapitalization.characters,
                        validator: (v) =>
                            validateRequired(v, label: 'Nomor plat'),
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Nomor Plat',
                          hintText: 'contoh B 1234 AG',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                      TextFormField(
                        controller: yearController,
                        keyboardType: TextInputType.number,
                        validator: validateVehicleYear,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Tahun Kendaraan',
                          hintText: 'contoh 2020',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                      TextFormField(
                        controller: kmController,
                        keyboardType: TextInputType.number,
                        validator: validateKm,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Kilometer (opsional)',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                      DropdownButtonFormField<GarageService>(
                        initialValue: service,
                        isExpanded: true,
                        dropdownColor: AppColors.cardBg,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Jenis Layanan',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                        items: [
                          for (final s in GarageServiceCatalog.services)
                            DropdownMenuItem(
                              value: s,
                              child:
                                  Text(s.name, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (value) => setLocal(() {
                          service = value ?? service;
                          option = null;
                        }),
                      ),
                      if (service.options.isNotEmpty)
                        DropdownButtonFormField<String>(
                          key: ValueKey(service.name),
                          initialValue: option,
                          dropdownColor: AppColors.cardBg,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Pilihan',
                            labelStyle: TextStyle(color: AppColors.textMuted),
                          ),
                          validator: (v) =>
                              v == null ? 'Pilih salah satu' : null,
                          items: [
                            for (final o in service.options)
                              DropdownMenuItem(value: o, child: Text(o)),
                          ],
                          onChanged: (value) => setLocal(() => option = value),
                        ),
                      InkWell(
                        onTap: () async {
                          final today = bookingDay(DateTime.now());
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: date,
                            firstDate: today,
                            lastDate: today.add(const Duration(days: 60)),
                            helpText: 'Tanggal servis',
                          );
                          if (picked != null) {
                            setLocal(() => date = bookingDay(picked));
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Tanggal Servis',
                            labelStyle: TextStyle(color: AppColors.textMuted),
                            suffixIcon: Icon(Icons.calendar_today_outlined,
                                color: AppColors.textMuted),
                          ),
                          child: Text(
                            DateFormat('EEEE, d MMM yyyy', 'id_ID')
                                .format(date),
                            style:
                                const TextStyle(color: AppColors.textPrimary),
                          ),
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: time,
                        dropdownColor: AppColors.cardBg,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Jam Servis',
                          labelStyle: TextStyle(color: AppColors.textMuted),
                        ),
                        items: [
                          for (final t in bookingTimeSlots)
                            DropdownMenuItem(value: t, child: Text('$t WIB')),
                        ],
                        onChanged: (value) =>
                            setLocal(() => time = value ?? time),
                      ),
                      Text(
                        'Biaya awal ${service.priceLabel}. Bisa diubah nanti '
                        'lewat menu Estimasi.',
                        style: context.text.small
                            .copyWith(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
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
                  if (formKey.currentState!.validate()) {
                    try {
                      // createBooking uses the currently signed-in user (admin) as
                      // userId. The customer name/phone override is written
                      // afterwards via patchManualBookingContact.
                      final bookingId =
                          await BookingService.instance.createBooking(
                        vehicleName: vehicleController.text.trim(),
                        vehiclePlat: platController.text.trim(),
                        vehicleYear: int.parse(yearController.text.trim()),
                        vehicleKm: parseKm(kmController.text) ?? 0,
                        serviceName: service.name,
                        serviceOption: option,
                        bookingDate: date,
                        bookingTime: '$time WIB',
                        estimatedCost: service.basePrice.toDouble(),
                        notes: 'Booking manual oleh Admin',
                        // Pelanggan walk-in sudah di bengkel: tidak ikut kuota jam.
                        enforceCapacity: false,
                      );

                      // Patch customer name and phone with admin-provided values.
                      if (nameController.text.trim().isNotEmpty ||
                          phoneController.text.trim().isNotEmpty) {
                        await BookingService.instance.patchManualBookingContact(
                          bookingId: bookingId,
                          userName: nameController.text.trim(),
                          userPhone: phoneController.text.trim(),
                        );
                      }

                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (error) {
                      debugPrint('Failed to create manual booking: $error');
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(friendlyError(error,
                                fallback:
                                    'Booking walk-in belum tersimpan. Coba lagi.')),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Tambah'),
              )),
            ],
          )),
    );
  }

  // Pindah jadwal booking yang masih Menunggu. Jam yang sudah terisi dua
  // mobil dimatikan; server tetap menolak bila jamnya keburu penuh.
  Future<void> _showRescheduleDialog(
      BuildContext context, BookingModel booking) async {
    final usageOf = widget.slotUsage ?? BookingService.instance.getSlotUsage;
    final reschedule =
        widget.reschedule ?? BookingService.instance.rescheduleBooking;
    final today = bookingDay(DateTime.now());
    final lastDate = today.add(const Duration(days: 30));
    final current = bookingDay(booking.bookingDate.toLocal());
    final currentTime = booking.bookingTime.split(' ').first;
    var date = current.isBefore(today) ||
            current.isAfter(lastDate) ||
            current.weekday == DateTime.sunday
        ? firstRescheduleDate(today)
        : current;
    var time = bookingTimeSlots.contains(currentTime)
        ? currentTime
        : bookingTimeSlots.first;
    var usage = <String, int>{};
    DateTime? usageFor;
    var saving = false;

    // Kursi milik booking ini sendiri tidak dihitung penuh.
    bool isFull(String t) =>
        (usage[t] ?? 0) >= slotCapacity &&
        !(date == current && t == currentTime);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) {
        if (usageFor != date) {
          final day = date;
          usageFor = day;
          usageOf(day).then((loaded) {
            if (ctx.mounted && usageFor == day) {
              setLocal(() => usage = loaded);
            }
          }, onError: (_) {
            // Tetap bisa memilih; server menolak bila jamnya ternyata penuh.
          });
        }

        return AlertDialog(
          backgroundColor: AppColors.cardBg,
          title: Text(
            'Ubah Jadwal',
            style: context.text.body.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Text(
                  '${booking.vehiclePlat} (${booking.vehicleName})',
                  style:
                      context.text.small.copyWith(color: AppColors.textMuted),
                ),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: today,
                      lastDate: lastDate,
                      selectableDayPredicate: (d) =>
                          d.weekday != DateTime.sunday,
                      helpText: 'Tanggal servis',
                    );
                    if (picked == null) return;
                    setLocal(() {
                      date = bookingDay(picked);
                      usage = {};
                    });
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Servis',
                      labelStyle: TextStyle(color: AppColors.textMuted),
                      suffixIcon: Icon(Icons.calendar_today_outlined,
                          color: AppColors.textMuted),
                    ),
                    child: Text(
                      DateFormat('EEEE, d MMM yyyy', 'id_ID').format(date),
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                  ),
                ),
                DropdownButtonFormField<String>(
                  key: ValueKey('jam-$date-${usage.length}'),
                  initialValue: isFull(time) ? null : time,
                  dropdownColor: AppColors.cardBg,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Jam Servis',
                    labelStyle: TextStyle(color: AppColors.textMuted),
                  ),
                  items: [
                    for (final t in bookingTimeSlots)
                      DropdownMenuItem(
                        value: t,
                        enabled: !isFull(t),
                        child: Text(isFull(t) ? '$t WIB (penuh)' : '$t WIB',
                            style: isFull(t)
                                ? const TextStyle(color: AppColors.textMuted)
                                : null),
                      ),
                  ],
                  onChanged: (value) => setLocal(() => time = value ?? time),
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
              onPressed: saving || isFull(time)
                  ? null
                  : () async {
                      setLocal(() => saving = true);
                      try {
                        await reschedule(booking.id, date: date, time: time);
                        AppHaptics.success();
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (error) {
                        AppHaptics.failure();
                        if (!ctx.mounted) return;
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(error is BookingRejectedException
                              ? error.message
                              : friendlyError(error,
                                  fallback:
                                      'Jadwal belum tersimpan. Coba lagi.')),
                          backgroundColor: AppColors.danger,
                        ));
                        // Kuota bisa berubah selama dialog terbuka.
                        setLocal(() {
                          saving = false;
                          usageFor = null;
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text('Simpan'),
            )),
          ],
        );
      }),
    );
  }

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required Future<void> Function() onConfirm,
  }) async {
    final confirmed = await showAppConfirmSheet(
      context,
      title: title,
      message: message,
      confirmLabel: 'Ya, lanjutkan',
    );
    if (!confirmed) return;
    // Firestore langsung memperbarui cache lokal, jadi kartu sudah pindah
    // status sebelum server menjawab. Bila server menolak, Firestore
    // mengembalikan datanya sendiri; di sini kita cukup memberi tahu.
    AppHaptics.success();
    try {
      await onConfirm();
    } catch (error) {
      AppHaptics.failure();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(friendlyError(error,
            fallback:
                'Perubahan belum tersimpan dan dikembalikan. Coba lagi.')),
        backgroundColor: AppColors.danger,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softBg,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        title: Text('Kelola Booking',
            style: context.text.title.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Menunggu'),
            Tab(text: 'Proses'),
            Tab(text: 'Selesai'),
          ],
        ),
      ),
      body: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Cari nama, plat nomor, atau layanan...',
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
                    onResubscribe: _resubscribe,
                    builder: (_) => StreamBuilder<List<BookingModel>>(
                        stream: _active,
                        builder: (context, active) =>
                            StreamBuilder<List<BookingModel>>(
                              stream: _recent,
                              builder: (context, recent) {
                                if (active.hasError || recent.hasError) {
                                  return const AppErrorState(
                                      title: 'Booking gagal dimuat');
                                }
                                if (!active.hasData || !recent.hasData) {
                                  return const AppSkeletonList();
                                }

                                // Halaman penuh berarti mungkin masih ada
                                // booking lama di server.
                                _firstPage = recent.data!;
                                final loadMore = _hasMore ? _loadMore : null;
                                final q = _searchQuery.toLowerCase();
                                bool matches(BookingModel b) =>
                                    b.userName.toLowerCase().contains(q) ||
                                    b.vehiclePlat.toLowerCase().contains(q) ||
                                    b.serviceName.toLowerCase().contains(q) ||
                                    (b.serviceOption
                                            ?.toLowerCase()
                                            .contains(q) ??
                                        false) ||
                                    b.id.toLowerCase().contains(q);
                                final filtered = mergeAdminBookings(
                                        active.data!,
                                        [..._firstPage, ..._older])
                                    .where(matches)
                                    .toList();

                                return TabBarView(
                                  controller: _tabs,
                                  children: [
                                    _BookingList(
                                        bookings: filtered,
                                        onLoadMore: loadMore,
                                        loadingMore: _loadingMore,
                                        confirmAction: _confirmAction,
                                        onReschedule: _showRescheduleDialog),
                                    _BookingList(
                                        bookings: filtered
                                            .where((b) =>
                                                b.status ==
                                                BookingStatus.waiting)
                                            .toList(),
                                        confirmAction: _confirmAction,
                                        onReschedule: _showRescheduleDialog),
                                    _BookingList(
                                        bookings: filtered
                                            .where((b) => BookingStatus
                                                .processing
                                                .contains(b.status))
                                            .toList(),
                                        confirmAction: _confirmAction,
                                        onReschedule: _showRescheduleDialog),
                                    _BookingList(
                                        bookings: filtered
                                            .where((b) => BookingStatus.history
                                                .contains(b.status))
                                            .toList(),
                                        onLoadMore: loadMore,
                                        loadingMore: _loadingMore,
                                        confirmAction: _confirmAction,
                                        onReschedule: _showRescheduleDialog),
                                  ],
                                );
                              },
                            ))),
              ),
            ],
          )),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showManualBookingDialog(context),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Tambah Booking',
          style: context.text.body.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _BookingList extends StatelessWidget {
  final List<BookingModel> bookings;
  final void Function(BuildContext, BookingModel) onReschedule;
  final Function(BuildContext,
      {required String title,
      required String message,
      required Future<void> Function() onConfirm}) confirmAction;

  const _BookingList(
      {required this.bookings,
      required this.confirmAction,
      required this.onReschedule,
      this.onLoadMore,
      this.loadingMore = false});

  final bool loadingMore;

  /// Null bila semua data sudah dimuat.
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    final loadMore = onLoadMore;
    if (bookings.isEmpty && loadMore == null) {
      return const AppEmptyState(
          icon: Icons.event_busy_outlined, title: 'Tidak ada data booking');
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length + (loadMore == null ? 0 : 1),
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => index == bookings.length
          ? AppLoadMoreButton(onPressed: loadMore!, loading: loadingMore)
          : AppFadeIn(
              index: index,
              child: (() {
                final booking = bookings[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: AppRadius.lgAll,
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              booking.id,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (booking.status == BookingStatus.completed
                                      ? AppColors.success
                                      : booking.status ==
                                              BookingStatus.cancelled
                                          ? AppColors.danger
                                          : AppColors.primary)
                                  .withValues(alpha: 0.15),
                              borderRadius: AppRadius.smAll,
                            ),
                            child: Text(booking.status,
                                style: context.text.small.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: booking.status ==
                                            BookingStatus.completed
                                        ? AppColors.success
                                        : booking.status ==
                                                BookingStatus.cancelled
                                            ? AppColors.primary
                                            : AppColors.primary)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                          'Pelanggan: ${booking.userName} (${booking.userPhone})',
                          style: context.text.body
                              .copyWith(color: AppColors.textPrimary)),
                      Text(
                          'Kendaraan: ${booking.vehicleName} [${booking.vehiclePlat}]',
                          style: context.text.body
                              .copyWith(color: AppColors.textPrimary)),
                      Text('Layanan: ${booking.serviceName}',
                          style: context.text.body
                              .copyWith(color: AppColors.textMuted)),
                      if (booking.serviceOption != null)
                        Text('Opsi: ${booking.serviceOption}',
                            style: context.text.body
                                .copyWith(color: AppColors.textMuted)),
                      Text(
                          'Jadwal: ${DateFormat('EEEE, d MMM yyyy', 'id_ID').format(booking.bookingDate.toLocal())}, ${booking.bookingTime}',
                          style: context.text.body
                              .copyWith(color: AppColors.textMuted)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (booking.status == BookingStatus.waiting) ...[
                            Expanded(
                                child: AppPressable(
                                    child: ElevatedButton(
                              onPressed: () => confirmAction(
                                context,
                                title: 'Terima Booking?',
                                message:
                                    'Booking ${booking.vehiclePlat} (${booking.vehicleName}) akan diproses ke tahap Pengecekan.',
                                onConfirm: () => BookingService.instance
                                    .updateBookingStatus(booking.id,
                                        BookingStatus.inspection, 2),
                              ),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success),
                              child: const Text('Terima'),
                            ))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: AppPressable(
                                    child: ElevatedButton(
                              onPressed: () => confirmAction(
                                context,
                                title: 'Tolak Booking?',
                                message:
                                    'Booking ${booking.vehiclePlat} (${booking.vehicleName}) akan dibatalkan.',
                                // FIX: step must be 0 for Dibatalkan (Firestore rules enforce this)
                                onConfirm: () => BookingService.instance
                                    .updateBookingStatus(
                                        booking.id, BookingStatus.cancelled, 0),
                              ),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary),
                              child: const Text('Tolak'),
                            ))),
                          ] else
                            const Spacer(),
                          if (booking.status == BookingStatus.waiting)
                            IconButton(
                              icon: const Icon(Icons.edit_calendar_outlined,
                                  color: AppColors.primary),
                              tooltip: 'Ubah Jadwal',
                              onPressed: () => onReschedule(context, booking),
                            ),
                          if (!BookingStatus.history.contains(booking.status))
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppColors.primary),
                              tooltip: 'Batalkan Booking',
                              onPressed: () => confirmAction(
                                context,
                                title: 'Batalkan Booking?',
                                message:
                                    'Apakah Anda yakin ingin membatalkan booking ${booking.vehiclePlat} (${booking.vehicleName})?',
                                onConfirm: () => BookingService.instance
                                    .cancelBooking(booking.id),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              })(),
            ),
    );
  }
}

/// Jam walk-in bawaan: jam layanan pertama yang belum lewat, atau jam
/// terakhir bila bengkel sudah lewat jam layanan.
String walkInDefaultTime(DateTime now) {
  for (final t in bookingTimeSlots) {
    if (int.parse(t.substring(0, 2)) >= now.hour) return t;
  }
  return bookingTimeSlots.last;
}

/// Tanggal bawaan saat jadwal lama sudah lewat: hari ini, atau besok bila
/// hari ini Minggu (bengkel tutup).
DateTime firstRescheduleDate(DateTime today) => today.weekday == DateTime.sunday
    ? today.add(const Duration(days: 1))
    : today;
