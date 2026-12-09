import 'package:flutter/material.dart';

/// Page transition: the new page fades in while rising slightly; the page
/// underneath dims a little. Uses only opacity and translation (both cheap,
/// compositor-friendly), so it stays smooth while prices are ticking.
class FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeSlidePageTransitionsBuilder();

  static final Animatable<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.04),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  static final Animatable<double> _fadeIn = CurveTween(curve: Curves.easeOut);

  static final Animatable<double> _dimBelow = Tween<double>(
    begin: 1,
    end: 0.6,
  ).chain(CurveTween(curve: Curves.easeOut));

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: _dimBelow.animate(secondaryAnimation),
      child: FadeTransition(
        opacity: _fadeIn.animate(animation),
        child: SlideTransition(
          position: _slide.animate(animation),
          child: child,
        ),
      ),
    );
  }
}
