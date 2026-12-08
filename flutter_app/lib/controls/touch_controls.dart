import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../game/input/match_controls.dart';
import '../ui/icons.dart';
import '../ui/typography.dart';

/// Twin-stick touch overlay mirroring web `TouchControls.tsx`.
///
/// Writes stick and button state directly into [controls]; the parent does not
/// need [setState] when sticks move. Only interactive regions absorb pointers;
/// other overlay areas pass hits through to widgets below.
class TouchControls extends StatelessWidget {
  const TouchControls({
    super.key,
    required this.controls,
    required this.hp,
    required this.maxHp,
    this.rollReady = true,
    this.lobReady = true,
    this.size = 1.0,
    this.buttonSize = 1.0,
    this.opacity = 1.0,
    this.leftHanded = false,
    this.hpTop = 86,
    this.heartScale = 1,
  });

  final MatchControls controls;
  final double hp;
  final double maxHp;
  final bool rollReady;
  final bool lobReady;

  /// Joystick scale multiplier (base stick diameter 128).
  final double size;

  /// Action button scale multiplier (base diameter 58).
  final double buttonSize;

  /// Overlay opacity multiplier.
  final double opacity;

  final bool leftHanded;

  /// Distance from top of arena stack to HP strip (below pause/timer chrome).
  final double hpTop;

  /// Heart icon scale for readable-text mode.
  final double heartScale;

  @override
  Widget build(BuildContext context) {
    final stick = (128 * size).roundToDouble();
    final btn = (58 * buttonSize).roundToDouble();
    final dir = leftHanded ? TextDirection.rtl : TextDirection.ltr;
    final heartSlots = (maxHp / 25).round().clamp(1, 8);

    return Opacity(
      opacity: opacity.clamp(0, 1),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: hpTop,
            left: 0,
            right: 0,
            child: Center(
              child: _HpStrip(
                hp: hp,
                heartSlots: heartSlots,
                heartSize: 16 * heartScale,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                textDirection: dir,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _VirtualStick(
                    size: stick,
                    tone: const Color(0xFF42E0B1),
                    onChange: (x, y, active) {
                      controls.touchMove =
                          active ? Offset(x, y) : Offset.zero;
                    },
                  ),
                  Row(
                    textDirection: dir,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ActionButton(
                            size: btn,
                            label: 'Lob',
                            ready: lobReady,
                            tone: SplatikColors.pink,
                            onPress: () => controls.lobEdge = true,
                            icon: IconLob(size: btn * 0.55),
                          ),
                          const SizedBox(height: 12),
                          _ActionButton(
                            size: btn,
                            label: 'Roll',
                            ready: rollReady,
                            tone: const Color(0xFF42E0B1),
                            onPress: () => controls.rollEdge = true,
                            icon: IconRoll(size: btn * 0.55),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      _VirtualStick(
                        size: stick,
                        tone: const Color(0xFFFFB800),
                        label: 'SPRAY',
                        onChange: (x, y, active) {
                          final mag = math.sqrt(x * x + y * y);
                          controls.touchAiming = active && mag > 0.25;
                          if (controls.touchAiming) {
                            controls.touchAim = math.atan2(y, x);
                            controls.stickFiring = true;
                          } else {
                            controls.stickFiring = false;
                            if (!active) {
                              controls.touchAiming = false;
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HpStrip extends StatelessWidget {
  const _HpStrip({
    required this.hp,
    required this.heartSlots,
    this.heartSize = 16,
  });

  final double hp;
  final int heartSlots;
  final double heartSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SplatikColors.ink2.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SplatikColors.ink, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < heartSlots; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: IconHeart(size: heartSize, empty: hp <= i * 25),
              ),
          ],
        ),
      ),
    );
  }
}

class _VirtualStick extends StatefulWidget {
  const _VirtualStick({
    required this.size,
    required this.tone,
    required this.onChange,
    this.label,
  });

  final double size;
  final Color tone;
  final String? label;
  final void Function(double x, double y, bool active) onChange;

  @override
  State<_VirtualStick> createState() => _VirtualStickState();
}

class _VirtualStickState extends State<_VirtualStick> {
  Offset _knob = Offset.zero;
  int? _pointerId;

  @override
  Widget build(BuildContext context) {
    final knobSize = widget.size * 0.44;
    final insetRing = widget.tone.withValues(alpha: 0.33);

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onEnd,
      onPointerCancel: _onEnd,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF2E2140).withValues(alpha: 0.7),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: [
              BoxShadow(
                color: insetRing,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: _knob,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.tone,
                    border: Border.all(color: SplatikColors.ink, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40000000),
                        offset: Offset(0, 3),
                        blurRadius: 0,
                        spreadRadius: -4,
                      ),
                      BoxShadow(
                        color: SplatikColors.ink,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: knobSize,
                    height: knobSize,
                    child: widget.label != null
                        ? Center(
                            child: Text(
                              widget.label!,
                              style: splatikDisplay(
                                fontSize: 10,
                                color: SplatikColors.ink,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onDown(PointerDownEvent e) {
    if (_pointerId != null) return;
    _pointerId = e.pointer;
    _update(e.localPosition);
  }

  void _onMove(PointerMoveEvent e) {
    if (e.pointer != _pointerId) return;
    _update(e.localPosition);
  }

  void _onEnd(PointerEvent e) {
    if (e.pointer != _pointerId) return;
    _pointerId = null;
    setState(() => _knob = Offset.zero);
    widget.onChange(0, 0, false);
  }

  void _update(Offset local) {
    final max = widget.size / 2;
    final center = Offset(max, max);
    var delta = local - center;
    final d = delta.distance;
    if (d > max) {
      delta = Offset.fromDirection(delta.direction, max);
    }
    // Always push input to MatchControls; throttle knob setState for UI.
    widget.onChange(delta.dx / max, delta.dy / max, true);
    final moved = (delta - _knob).distance;
    if (moved < 1.5 && _knob != Offset.zero) return;
    setState(() => _knob = delta);
  }
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.size,
    required this.label,
    required this.ready,
    required this.tone,
    required this.onPress,
    required this.icon,
  });

  final double size;
  final String label;
  final bool ready;
  final Color tone;
  final VoidCallback onPress;
  final Widget icon;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final y = _pressed ? 3.0 : 0.0;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        setState(() => _pressed = true);
        widget.onPress();
      },
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: Opacity(
        opacity: widget.ready ? 1 : 0.5,
        child: Transform.translate(
          offset: Offset(0, y),
          child: Semantics(
            button: true,
            label: widget.label,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.tone,
                border: Border.all(color: SplatikColors.ink, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0x40000000),
                    offset: Offset(0, _pressed ? 1 : 4),
                    blurRadius: 0,
                    spreadRadius: -5,
                  ),
                  BoxShadow(
                    color: SplatikColors.ink,
                    offset: Offset(0, _pressed ? 1 : 4),
                  ),
                ],
              ),
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Center(child: widget.icon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}