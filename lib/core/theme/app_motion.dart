import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Motion tokens. Short, light transitions that stay smooth on entry-level
/// phones; all of them collapse to instant when the user turns animations off.
class AppMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;

  /// True when the phone's "remove animations" accessibility setting is on.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Bottom-navigation tabs cross-fade instead of sliding or zooming.
  static Page<void> tabPage(GoRouterState state, Widget child) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      name: state.name,
      child: child,
      transitionDuration: fast,
      reverseTransitionDuration: fast,
      transitionsBuilder: (context, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: enter),
        child: child,
      ),
    );
  }
}

/// Android page transition: the new page fades in while sliding a short way
/// from the right; the page underneath fades back slightly. Cheaper than the
/// default zoom, which snapshots and scales the whole screen.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.medium;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) return child;
    final incoming = CurvedAnimation(
      parent: animation,
      curve: AppMotion.enter,
      reverseCurve: AppMotion.exit,
    );
    final outgoing = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.enter,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.85).animate(outgoing),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.08, 0),
          end: Offset.zero,
        ).animate(incoming),
        child: FadeTransition(opacity: incoming, child: child),
      ),
    );
  }
}
