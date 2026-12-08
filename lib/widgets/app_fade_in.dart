import 'package:flutter/material.dart';

import '../core/theme/app_motion.dart';

/// Fades its child in while lifting it a few pixels, once, when it first
/// appears. Pass [index] for list items so they arrive one after another.
class AppFadeIn extends StatefulWidget {
  const AppFadeIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<AppFadeIn> createState() => _AppFadeInState();
}

class _AppFadeInState extends State<AppFadeIn>
    with SingleTickerProviderStateMixin {
  static const _stagger = Duration(milliseconds: 45);

  late final Duration _delay = _stagger * widget.index.clamp(0, 7);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.medium + _delay,
  );
  // The stagger is the silent start of one animation, so there is no timer.
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delay.inMilliseconds / _controller.duration!.inMilliseconds,
      1,
      curve: AppMotion.enter,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    // Only the first screenful animates; items built later while scrolling
    // (or rebuilt when scrolling back) appear at once instead of re-fading.
    if (AppMotion.reduced(context) || widget.index > 7) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}
