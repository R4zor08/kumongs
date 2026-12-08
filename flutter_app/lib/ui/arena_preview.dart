import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/ids.dart';
import '../data/models.dart';

/// Top-down arena postcard — `src/shared/splatik/ui.tsx` ArenaPreview.
class ArenaPreview extends StatelessWidget {
  const ArenaPreview({
    super.key,
    required this.map,
    this.rotation = 0,
  });

  final ArenaMap map;
  final double rotation;

  static const _arenaW = 1600.0;
  static const _arenaH = 1000.0;

  @override
  Widget build(BuildContext context) {
    Widget child = AspectRatio(
      aspectRatio: 8 / 5,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: map.frame.main,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SplatikColors.ink, width: 3),
          boxShadow: [
            BoxShadow(
              color: map.frame.trim,
              spreadRadius: -1,
              blurRadius: 0,
              offset: Offset.zero,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              offset: const Offset(0, -4),
              blurRadius: 0,
              spreadRadius: 0,
            ),
            const BoxShadow(
              color: SplatikColors.ink,
              offset: Offset(0, 5),
            ),
          ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: map.frame.trim, width: 3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: map.floor,
              border: Border.all(color: SplatikColors.ink, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  map.arenaAsset,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
                CustomPaint(
                  painter: _ObstacleOverlayPainter(
                    map: map,
                    ink: SplatikColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (rotation != 0) {
      child = Transform.rotate(angle: rotation * 3.14159265 / 180, child: child);
    }
    return child;
  }
}

class _ObstacleOverlayPainter extends CustomPainter {
  _ObstacleOverlayPainter({required this.map, required this.ink});

  final ArenaMap map;
  final Color ink;

  static Color _glyphFill(ObstacleKind kind, EdgeKind edge) {
    if (edge == EdgeKind.lava && kind == ObstacleKind.rock) {
      return const Color(0xFF2A2226);
    }
    return switch (kind) {
      ObstacleKind.stall => const Color(0xFFFFF1D6),
      ObstacleKind.crate => const Color(0xFFC8874E),
      ObstacleKind.barrel => const Color(0xFFA0622D),
      ObstacleKind.palm => const Color(0xFF3FA34D),
      ObstacleKind.planter => const Color(0xFFD9603B),
      ObstacleKind.bamboo => const Color(0xFF6FBF3F),
      ObstacleKind.rock => const Color(0xFF7D7A86),
      ObstacleKind.lantern => const Color(0xFFFF529C),
      ObstacleKind.crystal => const Color(0xFFA855F7),
      ObstacleKind.hut => const Color(0xFFE8B44A),
      ObstacleKind.slide => const Color(0xFFFFF1D6),
      ObstacleKind.umbrella => const Color(0xFFFFB800),
      ObstacleKind.pool => const Color(0xFF16A6E8),
      ObstacleKind.fence => const Color(0xFF8B5A2B),
      ObstacleKind.fountain => const Color(0xFF16A6E8),
      ObstacleKind.stage => const Color(0xFFA855F7),
    };
  }

  static bool _round(ObstacleKind kind) =>
      kind == ObstacleKind.barrel ||
      kind == ObstacleKind.palm ||
      kind == ObstacleKind.rock ||
      kind == ObstacleKind.lantern ||
      kind == ObstacleKind.umbrella ||
      kind == ObstacleKind.fountain;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / ArenaPreview._arenaW;
    final sy = size.height / ArenaPreview._arenaH;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = ink
      ..strokeWidth = 10 * ((sx + sy) / 2)
      ..strokeJoin = StrokeJoin.round;

    for (final o in map.obstacles) {
      final fill = Paint()
        ..style = PaintingStyle.fill
        ..color = _glyphFill(o.kind, map.edgeKind);
      final x = o.x * sx;
      final y = o.y * sy;
      final w = o.w * sx;
      final h = o.h * sy;
      if (_round(o.kind)) {
        final inflate = o.kind == ObstacleKind.palm ? 14.0 * sx : 0.0;
        final rect = Rect.fromLTWH(x, y, w, h);
        canvas.drawOval(rect.inflate(inflate), fill);
        canvas.drawOval(rect.inflate(inflate), stroke);
      } else {
        final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(18 * sx),
        );
        canvas.drawRRect(rrect, fill);
        canvas.drawRRect(rrect, stroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ObstacleOverlayPainter oldDelegate) =>
      oldDelegate.map.id != map.id;
}