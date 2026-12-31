import 'package:flutter/material.dart';

/// Daftar kartu Admin: satu kolom di HP, dua atau tiga kolom di layar lebar.
class AdminCardGrid extends StatelessWidget {
  const AdminCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.spacing = 12,
    this.padding = const EdgeInsets.all(16),
    this.footer,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double spacing;
  final EdgeInsets padding;

  /// Ditampilkan selebar daftar setelah kartu terakhir.
  final Widget? footer;

  static const double _minCardWidth = 400;
  static const int _maxColumns = 3;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              ((constraints.maxWidth - padding.horizontal) / _minCardWidth)
                  .floor()
                  .clamp(1, _maxColumns);
          final rows = (itemCount / columns).ceil();
          return ListView.separated(
            padding: padding,
            itemCount: rows + (footer == null ? 0 : 1),
            separatorBuilder: (_, __) => SizedBox(height: spacing),
            itemBuilder: (context, row) {
              if (row == rows) return footer!;
              if (columns == 1) return itemBuilder(context, row);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: spacing,
                  children: [
                    for (var i = row * columns; i < (row + 1) * columns; i++)
                      Expanded(
                        child: i < itemCount
                            ? itemBuilder(context, i)
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              );
            },
          );
        },
      );
}
