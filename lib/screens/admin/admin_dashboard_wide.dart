import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../widgets/app_states.dart';
import 'widgets/admin_booking_actions.dart';
import 'widgets/admin_data_error.dart';
import 'widgets/admin_status_chip.dart';

const double _gap = 16;

/// Tombol antrean: tinggi 44 supaya mudah ditekan di tablet, dan garis tebal
/// saat difokus supaya posisi keyboard terlihat.
final ButtonStyle _queueButtonStyle = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
  visualDensity: VisualDensity.standard,
  side: WidgetStateProperty.resolveWith((states) =>
      states.contains(WidgetState.focused)
          ? const BorderSide(color: AppColors.textPrimary, width: 2)
          : null),
);

/// Dashboard Admin untuk layar lebar. Isinya dua antrean yang menunggu
/// keputusan admin: booking yang perlu dijawab dan mobil yang perlu dimajukan
/// tahapnya. Angka ringkasan hanya satu baris di atasnya.
class AdminDashboardWide extends StatefulWidget {
  const AdminDashboardWide(
      {super.key, required this.stats, this.activeBookings});

  final DashboardStats stats;

  /// Untuk tes; null berarti data langsung dari Firestore.
  final Stream<List<BookingModel>>? activeBookings;

  @override
  State<AdminDashboardWide> createState() => _AdminDashboardWideState();
}

class _AdminDashboardWideState extends State<AdminDashboardWide> {
  // Disimpan di State supaya mengubah ukuran jendela tidak membuka listener
  // baru.
  late final Stream<List<BookingModel>> _active = widget.activeBookings ??
      BookingService.instance.streamActiveBookingsForAdmin();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<BookingModel>>(
        stream: _active,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const AdminDataError();
          final active = snapshot.data;
          if (active == null) return const AppLoadingView();

          // Jadwal paling dekat di atas: itu yang harus dijawab lebih dulu.
          final sorted = [...active]..sort(_bySchedule);
          final waiting = _Queue(
            title: 'Menunggu',
            emptyIcon: Icons.event_available_outlined,
            emptyTitle: 'Semua booking sudah dijawab',
            emptyMessage:
                'Booking baru dari aplikasi pelanggan muncul di sini otomatis.',
            rows: [
              for (final booking in sorted)
                if (booking.status == BookingStatus.waiting)
                  _QueueRow(booking: booking, actions: [
                    OutlinedButton(
                      style: _queueButtonStyle,
                      onPressed: () => rejectBooking(context, booking),
                      child: const Text('Tolak'),
                    ),
                    FilledButton(
                      style: _queueButtonStyle.copyWith(
                          backgroundColor: const WidgetStatePropertyAll(
                              AppColors.successStrong)),
                      onPressed: () => acceptBooking(context, booking),
                      child: const Text('Terima'),
                    ),
                  ]),
            ],
          );
          final processing = _Queue(
            title: 'Sedang Proses',
            emptyIcon: Icons.build_circle_outlined,
            emptyTitle: 'Tidak ada servis aktif saat ini',
            emptyMessage: 'Mobil masuk ke sini setelah bookingnya diterima.',
            rows: [
              for (final booking in sorted)
                if (BookingStatus.processing.contains(booking.status))
                  _QueueRow(booking: booking, showStatus: true, actions: [
                    OutlinedButton(
                      style: _queueButtonStyle,
                      onPressed: () => advanceServiceStage(context, booking),
                      child:
                          Text('Lanjut ke ${nextServiceStage(booking).status}'),
                    ),
                  ]),
            ],
          );

          return LayoutBuilder(
            builder: (context, constraints) => ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _SummaryStrip(stats: widget.stats),
                const SizedBox(height: 24),
                if (constraints.maxWidth >= AppBreakpoints.adminTable)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: _gap,
                    children: [
                      Expanded(child: waiting),
                      Expanded(child: processing),
                    ],
                  )
                else ...[
                  waiting,
                  const SizedBox(height: _gap),
                  processing,
                ],
              ],
            ),
          );
        },
      );

  static int _bySchedule(BookingModel a, BookingModel b) {
    final byDate = a.bookingDate.compareTo(b.bookingDate);
    return byDate != 0 ? byDate : a.bookingTime.compareTo(b.bookingTime);
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
      color: AppColors.cardBg,
      borderRadius: AppRadius.lgAll,
      border: Border.all(color: AppColors.outline),
    );

/// Angka yang sama dengan dashboard HP, dalam satu baris.
class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final revenue =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
            .format(stats.revenue);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: _gap,
        children: [
          Expanded(
              flex: 2, child: _Figure('Pendapatan Servis Selesai', revenue)),
          Expanded(child: _Figure('Selesai', '${stats.completed}')),
          Expanded(child: _Figure('Total Booking', '${stats.total}')),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);

  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: context.text.small.copyWith(color: AppColors.textMuted)),
          // Nominal besar mengecil, bukan terpotong.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: context.text.titleLarge.copyWith(
                    fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          ),
        ],
      );
}

class _Queue extends StatelessWidget {
  const _Queue({
    required this.title,
    required this.rows,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final String title;
  final List<Widget> rows;
  final IconData emptyIcon;
  final String emptyTitle, emptyMessage;

  @override
  Widget build(BuildContext context) => Container(
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Semantics(
                header: true,
                child: Text(
                  '$title (${rows.length})',
                  style: context.text.title.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary),
                ),
              ),
            ),
            if (rows.isEmpty)
              AppEmptyState(
                  icon: emptyIcon, title: emptyTitle, message: emptyMessage)
            else
              ...rows,
          ],
        ),
      );
}

class _QueueRow extends StatelessWidget {
  const _QueueRow(
      {required this.booking, required this.actions, this.showStatus = false});

  final BookingModel booking;
  final List<Widget> actions;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.small.copyWith(color: AppColors.textMuted);
    final option = booking.serviceOption;
    final schedule =
        DateFormat('EEE, d MMM', 'id_ID').format(booking.bookingDate.toLocal());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.outline))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${booking.vehiclePlat}, ${booking.vehicleName}',
                        style: context.text.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    Text(
                        option == null
                            ? booking.serviceName
                            : '${booking.serviceName}, $option',
                        style: context.text.body
                            .copyWith(color: AppColors.textPrimary)),
                    Text(
                        [booking.userName, booking.userPhone]
                            .where((part) => part.isNotEmpty)
                            .join(', '),
                        style: muted),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(schedule,
                      style: context.text.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  Text(booking.bookingTime, style: muted),
                ],
              ),
            ],
          ),
          Row(
            children: [
              if (showStatus) AdminStatusChip(booking.status),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: actions,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
