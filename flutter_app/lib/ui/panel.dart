import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../services/app_services.dart';
import 'buttons.dart';
import 'icons.dart';
import 'typography.dart';

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.tone = PanelTone.ink,
    this.padding,
  });

  final Widget child;
  final PanelTone tone;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: SplatikColors.ink2,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: [
          BoxShadow(color: SplatikColors.ink, offset: const Offset(0, 6)),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: tone == PanelTone.gold
              ? SplatikColors.gold
              : const Color(0xFF4E3A6B),
          width: tone == PanelTone.gold ? 3 : 2,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(21),
                ),
                color: Colors.black.withValues(alpha: 0.25),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

enum PanelTone { ink, gold }

class TropicalBackground extends StatefulWidget {
  const TropicalBackground({
    super.key,
    required this.image,
    this.tint = const Color(0x5921182E),
    this.gradientColors,
    this.gradientBegin = Alignment.topCenter,
    this.gradientEnd = Alignment.bottomCenter,
    this.imageBlur = 0,
    this.particles = true,
    this.child,
  });

  final String image;

  /// Solid overlay when [gradientColors] is null (web CSS color tint).
  final Color tint;

  /// Optional multi-stop overlay matching web `linear-gradient(...)` tints.
  final List<Color>? gradientColors;
  final AlignmentGeometry gradientBegin;
  final AlignmentGeometry gradientEnd;

  /// Web `[&>img]:blur-*` — sigma in logical pixels (0 = sharp).
  final double imageBlur;
  final bool particles;
  final Widget? child;

  @override
  State<TropicalBackground> createState() => _TropicalBackgroundState();
}

class _TropicalBackgroundState extends State<TropicalBackground>
    with TickerProviderStateMixin {
  static const _particles = <_Particle>[
    _Particle(8, 6, 10, '#FF529C', 0, 5),
    _Particle(22, 12, 7, '#00BFFF', 1.4, 6),
    _Particle(41, 4, 9, '#FFB800', 2.6, 5.5),
    _Particle(63, 10, 8, '#42E0B1', 0.8, 6.5),
    _Particle(78, 5, 11, '#A855F7', 2, 5),
    _Particle(91, 14, 7, '#FF7900', 3.2, 6),
  ];

  final List<AnimationController> _controllers = [];
  final List<Timer> _startTimers = [];

  @override
  void initState() {
    super.initState();
    for (final p in _particles) {
      final c = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: (p.duration * 1000).round()),
      );
      _startTimers.add(
        Timer(Duration(milliseconds: (p.delay * 1000).round()), () {
          if (mounted) {
            c.repeat();
          }
        }),
      );
      _controllers.add(c);
    }
  }

  @override
  void dispose() {
    for (final t in _startTimers) {
      t.cancel();
    }
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.instance.settingsStore.settings;
    final reduced = settings.reducedMotion;
    final bodySize = settings.readableText ? 17.0 : null;

    return DefaultTextStyle(
      style: splatikBody(fontSize: bodySize),
      child: ColoredBox(
        color: SplatikColors.ink,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bgImage = Transform.scale(
              scale: 1.05,
              child: Image.asset(
                widget.image,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                if (widget.imageBlur > 0)
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(
                      sigmaX: widget.imageBlur,
                      sigmaY: widget.imageBlur,
                    ),
                    child: bgImage,
                  )
                else
                  bgImage,
                if (widget.gradientColors != null &&
                    widget.gradientColors!.length >= 2)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: widget.gradientBegin,
                        end: widget.gradientEnd,
                        colors: widget.gradientColors!,
                      ),
                    ),
                  )
                else
                  ColoredBox(color: widget.tint),
                if (widget.particles && !reduced)
                  ...List.generate(_particles.length, (i) {
                    final p = _particles[i];
                    final color = colorFromHex(p.colorHex);
                    return AnimatedBuilder(
                      animation: _controllers[i],
                      builder: (context, _) {
                        final t = _controllers[i].value;
                        final rise = -120 * t;
                        final opacity = t < 0.15
                            ? (t / 0.15) * 0.9
                            : math.max(0, 0.9 * (1 - (t - 0.15) / 0.85));
                        return Positioned(
                          left: constraints.maxWidth * p.x / 100,
                          bottom: constraints.maxHeight * p.y / 100 + rise,
                          child: Opacity(
                            opacity: opacity.toDouble(),
                            child: Container(
                              width: p.size,
                              height: p.size,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: SplatikColors.ink,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }),
                if (widget.child != null)
                  Positioned.fill(
                    child: Material(
                      type: MaterialType.transparency,
                      child: widget.child,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle(
    this.x,
    this.y,
    this.size,
    this.colorHex,
    this.delay,
    this.duration,
  );

  final double x;
  final double y;
  final double size;
  final String colorHex;
  final double delay;
  final double duration;
}

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.right,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? right;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    final titleSize = short ? 26.0 : 40.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        scale.s(12),
        scale.s(short ? 8 : 12),
        scale.s(12),
        0,
      ),
      child: Row(
        children: [
          if (onBack != null)
            RoundButton(
              label: 'Back',
              tone: ArcadeTone.purple,
              size: 44,
              onPressed: onBack,
              child: const IconBack(size: 22),
            ),
          if (onBack != null) SizedBox(width: scale.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DisplayHeadline(
                  title,
                  style: splatikDisplay(
                    fontSize: titleSize,
                    color: SplatikColors.gold,
                    height: 1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null && !short)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: splatikBody(
                        fontSize: 14,
                        color: SplatikColors.cream.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ?right,
        ],
      ),
    );
  }
}
