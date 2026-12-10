import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/design/design_scale.dart';
import '../core/theme.dart';
import '../services/sfx.dart';
import 'typography.dart';

/// Cream-disc dock button from main menu (`MenuTile` in web).
///
/// Label chips use `softWrap: false` so short-landscape phones never break
/// CHARACTERS / MULTIPLAYER / SPLATIK CUP the way aggressive [DesignScale]
/// shrink would otherwise force.
class MenuTile extends StatefulWidget {
  const MenuTile({
    super.key,
    required this.icon,
    required this.label,
    required this.face,
    required this.rim,
    this.onPressed,
  });

  final Widget icon;
  final String label;
  final Color face;
  final Color rim;
  final VoidCallback? onPressed;

  @override
  State<MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends State<MenuTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    final wide = scale.contentWidth >= 640;
    // Floor widths so labels stay single-line on short landscape (scale≈0.5).
    final disc = math.max(scale.s(short ? 48 : (wide ? 76 : 56)), short ? 44.0 : 52.0);
    final iconBox = math.max(scale.s(short ? 24 : (wide ? 40 : 28)), short ? 22.0 : 26.0);
    final tileW = math.max(scale.s(short ? 80 : (wide ? 116 : 86)), short ? 88.0 : 96.0);
    final labelSize = short ? 10.0 : (wide ? 14.0 : 11.0);
    final y = _pressed ? 3.0 : 0.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        sfxClick();
        widget.onPressed?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: Transform.translate(
        offset: Offset(0, y),
        child: SizedBox(
          width: tileW,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: disc,
                height: disc,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.face,
                  border: Border.all(color: SplatikColors.ink, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: widget.rim,
                      offset: const Offset(0, -5),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.45),
                      offset: const Offset(0, 3),
                      blurRadius: 0,
                    ),
                    const BoxShadow(
                      color: SplatikColors.ink,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      margin: EdgeInsets.all(math.max(disc * 0.12, 5)),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: SplatikColors.cream,
                        border: Border.all(color: SplatikColors.ink, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: SplatikColors.ink.withValues(alpha: 0.14),
                            offset: const Offset(0, -3),
                          ),
                        ],
                      ),
                    ),
                    IconTheme(
                      data: IconThemeData(size: iconBox),
                      child: widget.icon,
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3D2C55),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: SplatikColors.ink, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: widget.face,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    textAlign: TextAlign.center,
                    style: splatikDisplay(
                      fontSize: labelSize,
                      color: Colors.white,
                      letterSpacing: 0.6,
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
