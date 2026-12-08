import 'package:flutter/material.dart';

/// Kartu di daftar yang "membesar" menjadi kepala halaman detail.
///
/// Selama transisi yang terbang hanya bidang warnanya (warna dan sudutnya
/// berpindah halus dari kartu ke header), bukan isinya. Isi yang ikut
/// diperkecil-diperbesar akan meluap di ukuran tengah dan terlihat patah.
class AppCardHero extends StatelessWidget {
  const AppCardHero({
    super.key,
    required this.tag,
    required this.color,
    required this.borderRadius,
    required this.child,
  });

  final Object tag;
  final Color color;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: tag,
      flightShuttleBuilder: _shuttle,
      child: Material(type: MaterialType.transparency, child: child),
    );
  }

  static Widget _shuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final from = fromHeroContext.findAncestorWidgetOfExactType<AppCardHero>();
    final to = toHeroContext.findAncestorWidgetOfExactType<AppCardHero>();
    if (from == null || to == null) return const SizedBox.shrink();
    // Saat pop, animasinya berjalan mundur dan from/to tertukar.
    final list = direction == HeroFlightDirection.push ? from : to;
    final detail = direction == HeroFlightDirection.push ? to : from;
    final curved =
        CurvedAnimation(parent: animation, curve: Curves.easeInOutCubic);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(list.color, detail.color, curved.value),
          borderRadius: BorderRadius.lerp(
              list.borderRadius, detail.borderRadius, curved.value),
        ),
      ),
    );
  }
}
