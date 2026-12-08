import 'package:flutter/material.dart';

import '../core/design/design_scale.dart';
import '../core/theme.dart';
import '../services/app_services.dart';
import 'splat.dart';
import 'typography.dart';

enum SplatikLogoSize { sm, md, lg }

class SplatikLogo extends StatefulWidget {
  const SplatikLogo({
    super.key,
    this.size = SplatikLogoSize.lg,
    this.tagline = true,
    this.float = true,
  });

  final SplatikLogoSize size;
  final bool tagline;
  final bool float;

  @override
  State<SplatikLogo> createState() => _SplatikLogoState();
}

class _SplatikLogoState extends State<SplatikLogo>
    with SingleTickerProviderStateMixin {
  static const _letters = 'SPLATIK';
  static const _colors = [
    Color(0xFFFFB800),
    Color(0xFFFFB800),
    Color(0xFFFFC933),
    Color(0xFFFFB800),
    Color(0xFFFFC933),
    Color(0xFFFFB800),
    Color(0xFFFFB800),
  ];
  static const _offsetsY = [0.0, -3.0, 2.0, -2.0, 3.0, -1.0, 1.0];
  static const _rots = [-4.0, 2.0, -2.0, 3.0, -3.0, 2.0, -2.0];

  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void initState() {
    super.initState();
    final reduced = AppServices.instance.settingsStore.settings.reducedMotion;
    if (widget.float && !reduced) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  double _textSize(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    switch (widget.size) {
      case SplatikLogoSize.lg:
        return short ? 44 : 84;
      case SplatikLogoSize.md:
        return 48;
      case SplatikLogoSize.sm:
        return 26;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppServices.instance.settingsStore.settings.reducedMotion;
    final textSize = _textSize(context);
    final tagSize = MediaQuery.sizeOf(context).width >= 640 ? 16.0 : 13.0;
    final splatMain = textSize * 0.3;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: textSize * 1.1,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned(
                left: -textSize * 0.28,
                top: -textSize * 0.18,
                child: Splat(
                  color: SplatikColors.ocean,
                  size: splatMain,
                  rotation: -12,
                ),
              ),
              Positioned(
                right: -textSize * 0.22,
                bottom: -textSize * 0.06,
                child: Splat(
                  color: SplatikColors.pink,
                  size: splatMain * 0.87,
                  rotation: 45,
                ),
              ),
              Positioned(
                right: -textSize * 0.05,
                top: -textSize * 0.22,
                child: Splat(color: SplatikColors.mint, size: splatMain * 0.43),
              ),
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.skewX(-0.105),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_letters.length, (i) {
                    return Transform.translate(
                      offset: Offset(0, _offsetsY[i]),
                      child: Transform.rotate(
                        angle: _rots[i] * 3.14159265 / 180,
                        child: Text(
                          _letters[i],
                          style:
                              splatikDisplay(
                                fontSize: textSize,
                                color: _colors[i],
                                fontStyle: FontStyle.italic,
                                letterSpacing: 2,
                                height: 1,
                              ).copyWith(
                                shadows: [
                                  Shadow(
                                    color: SplatikColors.ink,
                                    offset: Offset(0, textSize * 0.09),
                                  ),
                                  Shadow(
                                    color: SplatikColors.orange,
                                    offset: Offset(0, textSize * 0.04),
                                  ),
                                ],
                              ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        if (widget.tagline)
          Transform.translate(
            offset: const Offset(0, -4),
            child: StrokeInkText(
              'SPLASH. ROLL. RULE.',
              style: splatikDisplay(
                fontSize: tagSize,
                color: SplatikColors.cream,
                fontStyle: FontStyle.normal,
                letterSpacing: tagSize * 0.18,
              ),
            ),
          ),
      ],
    );

    if (widget.float && !reduced) {
      content = AnimatedBuilder(
        animation: _float,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, -6 * _float.value),
            child: child,
          );
        },
        child: content,
      );
    }

    if (reduced) {
      return content;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: const Cubic(0.23, 1, 0.32, 1),
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: Opacity(opacity: scale.clamp(0, 1), child: child),
      ),
      child: content,
    );
  }
}
