import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Soft fade+scale matching web menu motion (~0.24s, cubic 0.23,1,0.32,1).
CustomTransitionPage<void> splatikFadeScalePage({
  required LocalKey key,
  required Widget child,
  bool reducedMotion = false,
}) {
  if (reducedMotion) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: Duration.zero,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          child,
    );
  }
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: const Cubic(0.23, 1, 0.32, 1),
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}
