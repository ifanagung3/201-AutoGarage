import 'package:flutter/material.dart';

/// Mengecilkan [child] sedikit selama ditekan, lalu memantul kembali.
///
/// Memakai [Listener], bukan GestureDetector, supaya tidak berebut gestur
/// dengan tombol di dalamnya: ripple dan onPressed tetap milik tombol.
/// Tombol nonaktif (onPressed null) tidak ikut mengecil.
class AppPressable extends StatefulWidget {
  const AppPressable({super.key, required this.child, this.scale = 0.96});

  final Widget child;
  final double scale;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;

  bool get _enabled {
    final child = widget.child;
    return child is! ButtonStyleButton || child.enabled;
  }

  void _set(bool value) {
    // Kartu bisa ter-scroll keluar layar (dan dibuang) selagi jari masih
    // menempel; pointer-up yang datang sesudahnya tidak boleh setState.
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pressed = _pressed && _enabled && !reduceMotion;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: pressed ? widget.scale : 1,
        duration: Duration(milliseconds: pressed ? 90 : 160),
        curve: pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}
