import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'splat.dart';

const Color _ink = SplatikColors.ink;

class SplatikIcon extends StatelessWidget {
  const SplatikIcon({super.key, required this.painter, this.size = 32});

  final CustomPainter painter;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: painter),
    );
  }
}

abstract class _ViewBoxPainter extends CustomPainter {
  const _ViewBoxPainter();

  void paintIcon(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    paintIcon(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;

  void fillPath(Canvas canvas, String d, Color color) {
    canvas.drawPath(
      splatikSvgPath(d),
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  void strokePath(
    Canvas canvas,
    String d, {
    Color color = _ink,
    double width = 3,
    List<double>? dash,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (dash != null) {
      // manual dash not needed for most paths
    }
    canvas.drawPath(splatikSvgPath(d), paint);
  }

  void fillCircle(Canvas canvas, double cx, double cy, double r, Color color) {
    canvas.drawCircle(Offset(cx, cy), r, Paint()..color = color);
  }

  void strokeCircle(
    Canvas canvas,
    double cx,
    double cy,
    double r, {
    Color color = _ink,
    double width = 3,
  }) {
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  void fillRect(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    Color color, {
    double rx = 0,
  }) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      Radius.circular(rx),
    );
    canvas.drawRRect(rrect, Paint()..color = color);
  }

  void strokeLine(
    Canvas canvas,
    Offset a,
    Offset b, {
    Color color = _ink,
    double width = 3,
  }) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }
}

String _gearPath(double cx, double cy, double r1, double r2, int teeth) {
  final pts = <String>[];
  for (var i = 0; i < teeth * 2; i++) {
    final r = i.isEven ? r2 : r1;
    final a0 = (i / (teeth * 2)) * math.pi * 2 - 0.18;
    final a1 = (i / (teeth * 2)) * math.pi * 2 + 0.18;
    pts.add(
      '${(cx + math.cos(a0) * r).toStringAsFixed(1)},'
      '${(cy + math.sin(a0) * r).toStringAsFixed(1)}',
    );
    pts.add(
      '${(cx + math.cos(a1) * r).toStringAsFixed(1)},'
      '${(cy + math.sin(a1) * r).toStringAsFixed(1)}',
    );
  }
  return 'M${pts.join('L')}Z';
}

class IconTrophy extends StatelessWidget {
  const IconTrophy({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconTrophyPainter());
}

class _IconTrophyPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(
      canvas,
      'M14 9h20v9c0 7-4.5 12-10 12S14 25 14 18V9Z',
      SplatikColors.gold,
    );
    strokePath(canvas, 'M14 13H8c0 6 3 9 7 9M34 13h6c0 6-3 9-7 9');
    fillPath(canvas, 'M21 30h6v6h-6z', SplatikColors.orange);
    fillPath(canvas, 'M14 36h20v6H14z', SplatikColors.crystal);
    strokePath(
      canvas,
      'M18 12v6c0 3 1 5 3 6',
      color: SplatikColors.cream,
      width: 2.5,
    );
  }
}

class IconCrew extends StatelessWidget {
  const IconCrew({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconCrewPainter());
}

class _IconCrewPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillCircle(canvas, 31, 20, 9, SplatikColors.ocean);
    fillPath(canvas, 'M18 42c0-7 6-12 13-12s13 5 13 12', SplatikColors.ocean);
    fillCircle(canvas, 17, 19, 10, SplatikColors.gold);
    fillPath(canvas, 'M3 42c0-8 6-13 14-13s14 5 14 13', SplatikColors.gold);
    fillCircle(canvas, 14, 18, 1.6, _ink);
    fillCircle(canvas, 20, 18, 1.6, _ink);
    strokePath(
      canvas,
      'M13 14c1-2 3-3 5-3',
      color: SplatikColors.cream,
      width: 2.5,
    );
    strokeCircle(canvas, 31, 20, 9);
    strokeCircle(canvas, 17, 19, 10);
    strokePath(canvas, 'M18 42c0-7 6-12 13-12s13 5 13 12');
    strokePath(canvas, 'M3 42c0-8 6-13 14-13s14 5 14 13');
  }
}

class IconMap extends StatelessWidget {
  const IconMap({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconMapPainter());
}

class _IconMapPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(
      canvas,
      'M5 11l12-4 14 4 12-4v30l-12 4-14-4-12 4V11Z',
      SplatikColors.cream,
    );
    strokePath(canvas, 'M5 11l12-4 14 4 12-4v30l-12 4-14-4-12 4V11Z');
    strokePath(canvas, 'M17 7v30M31 11v30');
    strokePath(
      canvas,
      'M9 26c3-4 6-4 8-2s4 3 6 0',
      color: SplatikColors.mint,
      width: 3.5,
    );
    strokeLine(
      canvas,
      const Offset(34, 19),
      const Offset(39, 24),
      color: SplatikColors.pink,
      width: 3.5,
    );
    strokeLine(
      canvas,
      const Offset(39, 19),
      const Offset(34, 24),
      color: SplatikColors.pink,
      width: 3.5,
    );
  }
}

class IconMultiplayer extends StatelessWidget {
  const IconMultiplayer({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconMultiplayerPainter());
}

class _IconMultiplayerPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillCircle(canvas, 16, 25, 7, SplatikColors.mint);
    fillPath(canvas, 'M5 43c0-6 5-10 11-10s11 4 11 10', SplatikColors.mint);
    fillCircle(canvas, 32, 25, 7, SplatikColors.pink);
    fillPath(canvas, 'M21 43c0-6 5-10 11-10s11 4 11 10', SplatikColors.pink);
    strokePath(
      canvas,
      'M16 11a12 12 0 0 1 16 0M19.5 15a6.5 6.5 0 0 1 9 0',
      color: SplatikColors.gold,
      width: 3.5,
    );
    strokeCircle(canvas, 16, 25, 7);
    strokePath(canvas, 'M5 43c0-6 5-10 11-10s11 4 11 10');
    strokeCircle(canvas, 32, 25, 7);
    strokePath(canvas, 'M21 43c0-6 5-10 11-10s11 4 11 10');
  }
}

class IconGear extends StatelessWidget {
  const IconGear({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconGearPainter());
}

class _IconGearPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(canvas, _gearPath(24, 24, 14, 19, 8), SplatikColors.crystal);
    strokePath(canvas, _gearPath(24, 24, 14, 19, 8));
    fillCircle(canvas, 24, 24, 6, SplatikColors.cream);
    strokeCircle(canvas, 24, 24, 6);
  }
}

class IconSpeaker extends StatelessWidget {
  const IconSpeaker({super.key, this.size = 32, this.muted = false});
  final double size;
  final bool muted;
  @override
  Widget build(BuildContext context) => SplatikIcon(
    size: size,
    painter: _IconSpeakerPainter(muted: muted),
  );
}

class _IconSpeakerPainter extends _ViewBoxPainter {
  const _IconSpeakerPainter({required this.muted});
  final bool muted;
  @override
  void paintIcon(Canvas canvas) {
    fillPath(canvas, 'M7 19h8l10-8v26l-10-8H7V19Z', SplatikColors.gold);
    strokePath(canvas, 'M7 19h8l10-8v26l-10-8H7V19Z');
    if (muted) {
      strokeLine(
        canvas,
        const Offset(32, 18),
        const Offset(42, 30),
        color: SplatikColors.danger,
        width: 4,
      );
      strokeLine(
        canvas,
        const Offset(42, 18),
        const Offset(32, 30),
        color: SplatikColors.danger,
        width: 4,
      );
    } else {
      strokePath(canvas, 'M31 18c3 3 3 9 0 12M36 13c6 6 6 16 0 22');
    }
  }

  @override
  bool shouldRepaint(covariant _IconSpeakerPainter oldDelegate) =>
      oldDelegate.muted != muted;
}

class IconHelp extends StatelessWidget {
  const IconHelp({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconHelpPainter());
}

class _IconHelpPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillCircle(canvas, 24, 24, 18, SplatikColors.ocean);
    strokeCircle(canvas, 24, 24, 18);
    strokePath(
      canvas,
      'M18 19c0-4 3-6 6-6s6 2 6 5c0 4-6 4-6 9',
      color: SplatikColors.cream,
      width: 4,
    );
    fillCircle(canvas, 24, 34, 2.5, SplatikColors.cream);
  }
}

class IconBack extends StatelessWidget {
  const IconBack({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconBackPainter());
}

class _IconBackPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(canvas, 'M22 9L7 24l15 15v-9h18V18H22V9Z', SplatikColors.cream);
    strokePath(canvas, 'M22 9L7 24l15 15v-9h18V18H22V9Z');
  }
}

enum ChevronDir { left, right }

class IconChevron extends StatelessWidget {
  const IconChevron({super.key, this.size = 32, this.dir = ChevronDir.right});
  final double size;
  final ChevronDir dir;
  @override
  Widget build(BuildContext context) => SplatikIcon(
    size: size,
    painter: _IconChevronPainter(dir: dir),
  );
}

class _IconChevronPainter extends _ViewBoxPainter {
  const _IconChevronPainter({required this.dir});
  final ChevronDir dir;
  @override
  void paintIcon(Canvas canvas) {
    final d = dir == ChevronDir.right
        ? 'M17 8l16 16-16 16-5-5 11-11-11-11 5-5Z'
        : 'M31 8L15 24l16 16 5-5-11-11 11-11-5-5Z';
    fillPath(canvas, d, SplatikColors.cream);
    strokePath(canvas, d);
  }

  @override
  bool shouldRepaint(covariant _IconChevronPainter oldDelegate) =>
      oldDelegate.dir != dir;
}

class IconCrown extends StatelessWidget {
  const IconCrown({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconCrownPainter());
}

class _IconCrownPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(
      canvas,
      'M6 16l9 8 9-13 9 13 9-8-4 22H10L6 16Z',
      SplatikColors.gold,
    );
    strokePath(canvas, 'M6 16l9 8 9-13 9 13 9-8-4 22H10L6 16Z');
    strokePath(canvas, 'M10 38h28');
    fillCircle(canvas, 24, 29, 3, SplatikColors.pink);
  }
}

class IconHeart extends StatelessWidget {
  const IconHeart({super.key, this.size = 32, this.empty = false});
  final double size;
  final bool empty;
  @override
  Widget build(BuildContext context) => SplatikIcon(
    size: size,
    painter: _IconHeartPainter(empty: empty),
  );
}

class _IconHeartPainter extends _ViewBoxPainter {
  const _IconHeartPainter({required this.empty});
  final bool empty;
  @override
  void paintIcon(Canvas canvas) {
    const d =
        'M24 41S6 30 6 18c0-6 4-10 9-10 4 0 7 2 9 6 2-4 5-6 9-6 5 0 9 4 9 10 0 12-18 23-18 23Z';
    fillPath(canvas, d, empty ? SplatikColors.ink3 : SplatikColors.pink);
    strokePath(canvas, d);
    if (!empty) {
      strokePath(
        canvas,
        'M13 15c1-2 3-3 5-3',
        color: SplatikColors.cream,
        width: 3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IconHeartPainter oldDelegate) =>
      oldDelegate.empty != empty;
}

class IconDrop extends StatelessWidget {
  const IconDrop({super.key, this.size = 32, this.color = SplatikColors.ocean});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => SplatikIcon(
    size: size,
    painter: _IconDropPainter(color: color),
  );
}

class _IconDropPainter extends _ViewBoxPainter {
  const _IconDropPainter({required this.color});
  final Color color;
  @override
  void paintIcon(Canvas canvas) {
    fillPath(
      canvas,
      'M24 5s13 15 13 25a13 13 0 0 1-26 0C11 20 24 5 24 5Z',
      color,
    );
    strokePath(canvas, 'M24 5s13 15 13 25a13 13 0 0 1-26 0C11 20 24 5 24 5Z');
    strokePath(
      canvas,
      'M18 29c0 3 2 6 5 7',
      color: SplatikColors.cream,
      width: 3,
    );
  }

  @override
  bool shouldRepaint(covariant _IconDropPainter oldDelegate) =>
      oldDelegate.color != color;
}

class IconRoll extends StatelessWidget {
  const IconRoll({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconRollPainter());
}

class _IconRollPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillCircle(canvas, 24, 24, 13, SplatikColors.mint);
    strokeCircle(canvas, 24, 24, 13);
    strokePath(
      canvas,
      'M24 11a13 13 0 0 1 13 13',
      color: SplatikColors.cream,
      width: 3,
    );
    strokePath(canvas, 'M4 22h6', width: 3.5);
    strokePath(canvas, 'M2 30h8', width: 3.5);
    strokePath(canvas, 'M6 38h6', width: 3.5);
  }
}

class IconLob extends StatelessWidget {
  const IconLob({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconLobPainter());
}

void _drawDashedPath(
  Canvas canvas,
  Path path,
  Paint paint,
  List<double> pattern,
) {
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    var draw = true;
    var index = 0;
    while (distance < metric.length) {
      final len = pattern[index % pattern.length];
      if (draw) {
        canvas.drawPath(
          metric.extractPath(
            distance,
            (distance + len).clamp(0, metric.length),
          ),
          paint,
        );
      }
      distance += len;
      draw = !draw;
      index++;
    }
  }
}

class _IconLobPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    final dash = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final arc = splatikSvgPath('M6 40C10 16 30 8 40 22');
    _drawDashedPath(canvas, arc, dash, const [4, 5]);
    fillPath(
      canvas,
      'M37 22s7 7 7 11a7 7 0 0 1-14 0c0-4 7-11 7-11Z',
      SplatikColors.pink,
    );
    strokePath(canvas, 'M37 22s7 7 7 11a7 7 0 0 1-14 0c0-4 7-11 7-11Z');
    fillCircle(canvas, 9, 40, 4, SplatikColors.gold);
    strokeCircle(canvas, 9, 40, 4);
  }
}

class IconRefill extends StatelessWidget {
  const IconRefill({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconRefillPainter());
}

class _IconRefillPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(canvas, 'M17 12h14v6l4 4v19H13V22l4-4v-6Z', SplatikColors.ocean);
    strokePath(canvas, 'M17 12h14v6l4 4v19H13V22l4-4v-6Z');
    fillPath(canvas, 'M19 6h10v6H19z', SplatikColors.gold);
    strokePath(canvas, 'M19 6h10v6H19z');
    strokePath(canvas, 'M24 26v10', color: SplatikColors.cream, width: 4);
    strokePath(canvas, 'M19 31h10', color: SplatikColors.cream, width: 4);
  }
}

class IconPause extends StatelessWidget {
  const IconPause({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconPausePainter());
}

class _IconPausePainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillRect(canvas, 11, 9, 9, 30, SplatikColors.cream, rx: 2);
    fillRect(canvas, 28, 9, 9, 30, SplatikColors.cream, rx: 2);
    strokePath(canvas, 'M11 9h9v30h-9zM28 9h9v30h-9z');
  }
}

class IconPlay extends StatelessWidget {
  const IconPlay({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconPlayPainter());
}

class _IconPlayPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(canvas, 'M14 8l26 16-26 16V8Z', SplatikColors.cream);
    strokePath(canvas, 'M14 8l26 16-26 16V8Z');
  }
}

class IconRefresh extends StatelessWidget {
  const IconRefresh({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconRefreshPainter());
}

class _IconRefreshPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    final arc = 'M38 20A15 15 0 1 0 38 30';
    strokePath(canvas, arc, width: 5);
    strokePath(canvas, arc, color: SplatikColors.cream, width: 2.5);
    fillPath(canvas, 'M30 18h10V8z', SplatikColors.cream);
    strokePath(canvas, 'M30 18h10V8z');
  }
}

class IconCopy extends StatelessWidget {
  const IconCopy({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconCopyPainter());
}

class _IconCopyPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillRect(canvas, 15, 14, 24, 28, SplatikColors.cream, rx: 4);
    strokePath(canvas, 'M15 14h24v28H15z');
    strokePath(canvas, 'M10 34V10a4 4 0 0 1 4-4h18');
  }
}

class IconSignal extends StatelessWidget {
  const IconSignal({super.key, this.size = 32, this.strength = 3});
  final double size;
  final int strength;
  @override
  Widget build(BuildContext context) => SplatikIcon(
    size: size,
    painter: _IconSignalPainter(strength: strength),
  );
}

class _IconSignalPainter extends _ViewBoxPainter {
  const _IconSignalPainter({required this.strength});
  final int strength;
  @override
  void paintIcon(Canvas canvas) {
    for (var i = 0; i < 3; i++) {
      final h = 8.0 + i * 10;
      fillRect(
        canvas,
        10 + i * 11,
        34 - h,
        8,
        h,
        i < strength ? SplatikColors.mint : SplatikColors.ink3,
        rx: 2,
      );
      strokePath(
        canvas,
        'M${10 + i * 11} ${34 - h}h8v${h.toStringAsFixed(0)}h-8z',
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IconSignalPainter oldDelegate) =>
      oldDelegate.strength != strength;
}

class IconCheck extends StatelessWidget {
  const IconCheck({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconCheckPainter());
}

class _IconCheckPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    strokePath(canvas, 'M8 25l10 10 22-22', width: 8);
    strokePath(
      canvas,
      'M8 25l10 10 22-22',
      color: SplatikColors.cream,
      width: 4,
    );
  }
}

class IconBot extends StatelessWidget {
  const IconBot({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconBotPainter());
}

class _IconBotPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    strokePath(canvas, 'M24 6v6');
    fillCircle(canvas, 24, 5, 2.5, SplatikColors.pink);
    fillRect(canvas, 9, 12, 30, 24, SplatikColors.crystal, rx: 8);
    strokePath(canvas, 'M9 12h30v24H9z');
    fillCircle(canvas, 18, 24, 3.5, SplatikColors.mint);
    fillCircle(canvas, 30, 24, 3.5, SplatikColors.mint);
    strokeCircle(canvas, 18, 24, 3.5);
    strokeCircle(canvas, 30, 24, 3.5);
    strokePath(canvas, 'M14 42h20');
  }
}

class IconSun extends StatelessWidget {
  const IconSun({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconSunPainter());
}

class _IconSunPainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillCircle(canvas, 24, 24, 10, SplatikColors.gold);
    strokeCircle(canvas, 24, 24, 10);
    for (final a in [0, 45, 90, 135, 180, 225, 270, 315]) {
      canvas.save();
      canvas.translate(24, 24);
      canvas.rotate(a * math.pi / 180);
      strokeLine(canvas, const Offset(0, -20), const Offset(0, -14));
      canvas.restore();
    }
  }
}

class IconWave extends StatelessWidget {
  const IconWave({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) =>
      SplatikIcon(size: size, painter: _IconWavePainter());
}

class _IconWavePainter extends _ViewBoxPainter {
  @override
  void paintIcon(Canvas canvas) {
    fillPath(
      canvas,
      'M4 30c5-12 14-18 24-14-6 2-8 8-4 12 4 3 10 1 14-3 2 7-4 15-14 15S4 36 4 30Z',
      SplatikColors.ocean,
    );
    strokePath(
      canvas,
      'M4 30c5-12 14-18 24-14-6 2-8 8-4 12 4 3 10 1 14-3 2 7-4 15-14 15S4 36 4 30Z',
    );
    strokePath(
      canvas,
      'M14 30c2-5 6-8 10-8',
      color: SplatikColors.cream,
      width: 2.5,
    );
  }
}
