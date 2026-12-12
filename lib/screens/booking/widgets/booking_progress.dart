import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Langkah-langkah booking pelanggan, berurutan.
const bookingSteps = ['Kendaraan', 'Layanan', 'Jadwal', 'Konfirmasi'];

/// Indikator langkah booking: langkah sebelum [current] dicentang, [current]
/// menyala dengan nomornya, sisanya garis luar. Garis antarlangkah merah
/// bila langkah di kirinya sudah lewat.
class BookingProgress extends StatelessWidget {
  const BookingProgress({super.key, required this.current});

  /// Langkah yang sedang dibuka, mulai dari 1.
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Langkah $current dari ${bookingSteps.length}: '
          '${bookingSteps[current - 1]}',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < bookingSteps.length; i++)
              Expanded(child: _Step(index: i, current: current)),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.index, required this.current});

  final int index;
  final int current;

  static const _circle = 26.0;

  @override
  Widget build(BuildContext context) {
    final step = index + 1;
    final done = step < current;
    final active = step == current;
    final lit = done || active;

    // Separuh garis kiri dan kanan tiap langkah; disambung langkah sebelah.
    Widget line({required bool visible, required bool red}) => Expanded(
          child: Container(
            height: 2,
            color: !visible
                ? Colors.transparent
                : red
                    ? AppColors.accentRed
                    : AppColors.outline,
          ),
        );

    return Column(
      children: [
        SizedBox(
          height: _circle,
          child: Row(
            children: [
              line(visible: index > 0, red: lit),
              Container(
                width: _circle,
                height: _circle,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: lit ? AppColors.accentRed : AppColors.cardBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: lit ? AppColors.accentRed : AppColors.outline,
                    width: 1.5,
                  ),
                ),
                child: done
                    ? const Icon(Icons.check_rounded,
                        size: 16, color: Colors.white)
                    : Text(
                        '$step',
                        style: context.text.small.copyWith(
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : AppColors.textMuted,
                        ),
                      ),
              ),
              line(visible: index < bookingSteps.length - 1, red: done),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          bookingSteps[index],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: context.text.caption.copyWith(
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: lit ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
