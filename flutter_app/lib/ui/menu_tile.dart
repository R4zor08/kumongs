import 'package:flutter/material.dart';

import '../core/design/design_scale.dart';
import '../core/theme.dart';
import '../services/sfx.dart';
import 'typography.dart';

/// Cream-disc dock button from main menu (`MenuTile` in web).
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
    final wide = scale.size.width >= 640;
    final disc = short ? 48.0 : (wide ? 76.0 : 56.0);
    final iconBox = short ? 24.0 : (wide ? 40.0 : 28.0);
    final tileW = short ? 80.0 : (wide ? 116.0 : 86.0);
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
          width: scale.s(tileW),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: scale.s(disc),
                height: scale.s(disc),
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
                      margin: EdgeInsets.all(scale.s(6)),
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
                      data: IconThemeData(size: scale.s(iconBox)),
                      child: widget.icon,
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: Offset(0, -scale.s(8)),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: scale.s(8),
                    vertical: scale.s(2),
                  ),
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
                  child: StrokeInkText(
                    widget.label,
                    style: splatikDisplay(
                      fontSize: short ? 10 : (wide ? 14 : 11),
                      color: Colors.white,
                      letterSpacing: 1,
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
