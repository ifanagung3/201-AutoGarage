import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/booking_model.dart';
import 'admin_status_chip.dart';

/// Lebar tiap kolom; dipakai judul dan baris supaya selalu sejajar.
const _flex = (wide: 6, schedule: 5, cost: 5, status: 7);
// Tiga tombol ikon berukuran 48.
const double _actionsWidth = 3 * 48;
const _cellPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

/// Judul kolom tabel booking untuk layar lebar.
class AdminBookingTableHeader extends StatelessWidget {
  const AdminBookingTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final style = context.text.small
        .copyWith(fontWeight: FontWeight.w600, color: AppColors.textMuted);
    Widget cell(String label, int flex) =>
        Expanded(flex: flex, child: Text(label, style: style));
    return Padding(
      padding: _cellPadding,
      child: Row(
        spacing: 12,
        children: [
          cell('Jadwal', _flex.schedule),
          cell('Pelanggan', _flex.wide),
          cell('Kendaraan', _flex.wide),
          cell('Layanan', _flex.wide),
          cell('Biaya', _flex.cost),
          cell('Status', _flex.status),
          SizedBox(
              width: _actionsWidth,
              child: Text('Aksi', textAlign: TextAlign.end, style: style)),
        ],
      ),
    );
  }
}

/// Satu booking di tabel.
class AdminBookingTableRow extends StatelessWidget {
  const AdminBookingTableRow(
      {super.key, required this.booking, required this.actions});

  final BookingModel booking;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final currencyFormat =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      padding: _cellPadding,
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            flex: _flex.schedule,
            child: _Cell(
              DateFormat('d MMM yyyy', 'id_ID')
                  .format(booking.bookingDate.toLocal()),
              detail: booking.bookingTime,
            ),
          ),
          Expanded(
              flex: _flex.wide,
              child: _Cell(booking.userName, detail: booking.userPhone)),
          Expanded(
              flex: _flex.wide,
              child: _Cell(booking.vehicleName, detail: booking.vehiclePlat)),
          Expanded(
              flex: _flex.wide,
              child: _Cell(booking.serviceName, detail: booking.serviceOption)),
          Expanded(
              flex: _flex.cost,
              child: _Cell(currencyFormat.format(booking.estimatedCost))),
          Expanded(
            flex: _flex.status,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AdminStatusChip(booking.status),
            ),
          ),
          SizedBox(
            width: _actionsWidth,
            child: Row(
                mainAxisAlignment: MainAxisAlignment.end, children: actions),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.value, {this.detail});

  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final second = detail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.body.copyWith(
                fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
        if (second != null && second.isNotEmpty)
          Text(second,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.small.copyWith(color: AppColors.textMuted)),
      ],
    );
  }
}
