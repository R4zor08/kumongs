import 'package:flutter/material.dart';

import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../services/app_services.dart';
import '../services/sfx.dart';
import 'splat.dart';
import 'typography.dart';

enum ArcadeButtonSize { sm, md, lg }

class ArcadeButton extends StatefulWidget {
  const ArcadeButton({
    super.key,
    this.tone = ArcadeTone.gold,
    this.size = ArcadeButtonSize.md,
    this.onPressed,
    this.disabled = false,
    this.fullWidth = false,
    this.icon,
    this.child,
    this.tooltip,
  });

  final ArcadeTone tone;
  final ArcadeButtonSize size;
  final VoidCallback? onPressed;
  final bool disabled;
  final bool fullWidth;
  final Widget? icon;
  final Widget? child;
  final String? tooltip;

  @override
  State<ArcadeButton> createState() => _ArcadeButtonState();
}

class _ArcadeButtonState extends State<ArcadeButton> {
  bool _pressed = false;

  Widget _inkLabel(Widget child, double fontSize) {
    if (child is Text && child.data != null) {
      return StrokeInkText(
        child.data!,
        style: (child.style ?? const TextStyle()).merge(
          splatikDisplay(fontSize: fontSize, color: Colors.white),
        ),
        textAlign: child.textAlign,
        maxLines: child.maxLines,
        overflow: child.overflow,
      );
    }
    return child;
  }

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    final style = SplatikTones.of(widget.tone);

    late final double height;
    late final EdgeInsets padding;
    late final double fontSize;
    switch (widget.size) {
      case ArcadeButtonSize.lg:
        height = short ? 48 : 56;
        padding = const EdgeInsets.symmetric(horizontal: 28);
        fontSize = short ? 20 : 24;
      case ArcadeButtonSize.sm:
        height = 36;
        padding = const EdgeInsets.symmetric(horizontal: 12);
        fontSize = 14;
      case ArcadeButtonSize.md:
        height = 44;
        padding = const EdgeInsets.symmetric(horizontal: 20);
        fontSize = 18;
    }

    final yOffset = _pressed && !widget.disabled ? 3.0 : 0.0;

    Widget btn = GestureDetector(
      onTapDown: widget.disabled
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: widget.disabled ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.disabled
          ? null
          : () {
              sfxClick();
              widget.onPressed?.call();
            },
      child: Transform.translate(
        offset: Offset(0, yOffset),
        child: Opacity(
          opacity: widget.disabled ? 0.6 : 1,
          child: ColorFiltered(
            colorFilter: widget.disabled
                ? const ColorFilter.matrix(<double>[
                    0.3,
                    0.59,
                    0.11,
                    0,
                    0,
                    0.3,
                    0.59,
                    0.11,
                    0,
                    0,
                    0.3,
                    0.59,
                    0.11,
                    0,
                    0,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ])
                : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
            child: Container(
              height: height,
              width: widget.fullWidth ? double.infinity : null,
              padding: padding,
              decoration: BoxDecoration(
                gradient: style.face,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SplatikColors.ink, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: SplatikColors.ink,
                    offset: Offset(0, _pressed && !widget.disabled ? 2 : 5),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 8,
                    right: 8,
                    top: 4,
                    height: height * 0.38,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 5,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(13),
                      ),
                      child: ColoredBox(color: style.rim),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: widget.fullWidth
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          widget.icon!,
                          if (widget.child != null) const SizedBox(width: 8),
                        ],
                        if (widget.child != null)
                          _inkLabel(widget.child!, fontSize),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      btn = Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}

class RoundButton extends StatefulWidget {
  const RoundButton({
    super.key,
    required this.label,
    required this.child,
    this.onPressed,
    this.tone = ArcadeTone.purple,
    this.size = 44,
    this.active = false,
  });

  final String label;
  final Widget child;
  final VoidCallback? onPressed;
  final ArcadeTone tone;
  final double size;
  final bool active;

  @override
  State<RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<RoundButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final style = SplatikTones.of(widget.tone);
    final y = _pressed ? 3.0 : 0.0;

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          sfxClick();
          widget.onPressed?.call();
        },
        child: Transform.translate(
          offset: Offset(0, y),
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: style.face,
              border: Border.all(color: SplatikColors.ink, width: 3),
              boxShadow: [
                BoxShadow(
                  color: SplatikColors.ink,
                  offset: Offset(0, _pressed ? 1 : 4),
                ),
                if (widget.active)
                  const BoxShadow(
                    color: SplatikColors.gold,
                    blurRadius: 0,
                    spreadRadius: 4,
                  ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: widget.size * 0.18,
                  right: widget.size * 0.18,
                  top: widget.size * 0.08,
                  height: widget.size * 0.34,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.size),
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ),
                widget.child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GlossyPlayButton extends StatefulWidget {
  const GlossyPlayButton({super.key, this.onPressed, this.label = 'PLAY!'});

  final VoidCallback? onPressed;
  final String label;

  @override
  State<GlossyPlayButton> createState() => _GlossyPlayButtonState();
}

class _GlossyPlayButtonState extends State<GlossyPlayButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    _shine.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce =
        MediaQuery.disableAnimationsOf(context) ||
        AppServices.instance.settingsStore.settings.reducedMotion;
    if (reduce) {
      _shine.stop();
      _shine.value = 0;
    } else if (!_shine.isAnimating) {
      _shine.repeat();
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    final width = short ? 240.0 : 280.0;
    final height = short ? 78.0 : 92.0;
    final fontSize = short ? 44.0 : 52.0;
    final y = _pressed ? 5.0 : 0.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        sfxConfirm();
        widget.onPressed?.call();
      },
      child: Transform.translate(
        offset: Offset(0, y),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned(
                left: -28,
                top: -28,
                child: Splat(
                  color: SplatikColors.ocean,
                  size: 96,
                  rotation: -12,
                ),
              ),
              Positioned(
                right: -24,
                bottom: -24,
                child: Splat(color: SplatikColors.pink, size: 80, rotation: 45),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: PlayButtonStyle.face,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: PlayButtonStyle.border, width: 4),
                  boxShadow: [
                    const BoxShadow(
                      color: PlayButtonStyle.drop,
                      offset: Offset(0, 8),
                    ),
                    BoxShadow(
                      color: SplatikColors.ink.withValues(alpha: 0.45),
                      offset: const Offset(0, 14),
                      blurRadius: 24,
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 8,
                      height: height * 0.36,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 9,
                      child: const ColoredBox(color: PlayButtonStyle.rim),
                    ),
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _shine,
                        builder: (context, _) {
                          return Transform.translate(
                            offset: Offset(
                              -width * 0.33 + _shine.value * width * 1.4,
                              0,
                            ),
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.skewX(-0.36),
                              child: Container(
                                width: width * 0.25,
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.skewX(-0.14),
                child: StrokeBrownText(
                  widget.label,
                  style: splatikDisplay(
                    fontSize: fontSize,
                    color: Colors.white,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CircleNavButton extends StatefulWidget {
  const CircleNavButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.accent = SplatikColors.gold,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;
  final Color accent;

  @override
  State<CircleNavButton> createState() => _CircleNavButtonState();
}

class _CircleNavButtonState extends State<CircleNavButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    final columnWidth = short ? 72.0 : 76.0;
    final circle = short ? 48.0 : 56.0;
    final iconSize = short ? 28.0 : 32.0;
    final gold = SplatikTones.of(ArcadeTone.gold);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        sfxClick();
        widget.onPressed?.call();
      },
      child: Transform.translate(
        offset: Offset(0, _pressed ? 3 : 0),
        child: SizedBox(
          width: columnWidth,
          child: Column(
            children: [
              Container(
                width: circle,
                height: circle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: gold.face,
                  border: Border.all(color: SplatikColors.ink, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: SplatikColors.ink,
                      offset: Offset(0, _pressed ? 2 : 5),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 4,
                      height: circle * 0.34,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(circle),
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                    ),
                    IconTheme(
                      data: IconThemeData(size: iconSize),
                      child: widget.icon,
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: SplatikColors.ink3,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: SplatikColors.ink, width: 3),
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border: Border(
                      bottom: BorderSide(color: widget.accent, width: 3),
                    ),
                  ),
                  child: StrokeInkText(
                    widget.label,
                    style: splatikDisplay(
                      fontSize: short ? 10 : 11,
                      color: Colors.white,
                      fontStyle: FontStyle.normal,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
