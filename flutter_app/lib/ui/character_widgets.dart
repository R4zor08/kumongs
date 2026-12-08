import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/ids.dart';
import '../data/models.dart';
import 'splat.dart';
import 'typography.dart';

class Motif extends StatelessWidget {
  const Motif({super.key, required this.char, this.size = 40});

  final CharId char;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MotifPainter(char: char),
      ),
    );
  }
}

class _MotifPainter extends CustomPainter {
  _MotifPainter({required this.char});

  final CharId char;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 40, size.height / 40);
    switch (char) {
      case CharId.mango:
        _mango(canvas);
      case CharId.tiki:
        _tiki(canvas);
      case CharId.miso:
        _miso(canvas);
      case CharId.ube:
        _ube(canvas);
    }
    canvas.restore();
  }

  void _stroke(Canvas canvas, Path path) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = SplatikColors.ink
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _mango(Canvas canvas) {
    final leaf = splatikSvgPath('M4 22C8 8 22 4 30 8 24 12 16 22 4 22Z');
    canvas.drawPath(leaf, Paint()..color = const Color(0xFF3FA34D));
    _stroke(canvas, leaf);
    final fruit = Rect.fromCenter(
      center: const Offset(25, 27),
      width: 20,
      height: 18,
    );
    canvas.drawOval(fruit, Paint()..color = const Color(0xFFFF9A1F));
    _stroke(canvas, Path()..addOval(fruit));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(22, 24), width: 6, height: 4),
      Paint()..color = const Color(0xFFFFE27A),
    );
  }

  void _tiki(Canvas canvas) {
    final wave = splatikSvgPath(
      'M2 30c6-10 16-12 22-6-6 0-7 6-2 8 5 1 10-2 12-6 3 8-6 12-16 12S2 34 2 30Z',
    );
    canvas.drawPath(wave, Paint()..color = SplatikColors.ocean);
    _stroke(canvas, wave);
    final flame = splatikSvgPath('M24 4c8 4 12 12 10 18-6-2-10-8-10-18Z');
    canvas.drawPath(flame, Paint()..color = SplatikColors.orange);
    _stroke(canvas, flame);
  }

  void _miso(Canvas canvas) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = SplatikColors.ink
      ..strokeWidth = 2.5;
    for (final a in [0.0, 72, 144, 216, 288]) {
      canvas.save();
      canvas.translate(20, 20);
      canvas.rotate(a * math.pi / 180);
      canvas.translate(-20, -20);
      final petal = Rect.fromCenter(
        center: const Offset(20, 11),
        width: 14,
        height: 18,
      );
      canvas.drawOval(petal, Paint()..color = SplatikColors.pink);
      canvas.drawOval(petal, stroke);
      canvas.restore();
    }
    canvas.drawCircle(
      const Offset(20, 20),
      4.5,
      Paint()..color = SplatikColors.gold,
    );
    canvas.drawCircle(
      const Offset(20, 20),
      4.5,
      stroke,
    );
  }

  void _ube(Canvas canvas) {
    final left = splatikSvgPath('M8 36l4-20 6-8 5 10-3 18Z');
    canvas.drawPath(left, Paint()..color = SplatikColors.crystal);
    _stroke(canvas, left);
    final right = splatikSvgPath('M20 36l5-26 7-6 4 12-4 20Z');
    canvas.drawPath(right, Paint()..color = const Color(0xFFC084FC));
    _stroke(canvas, right);
    canvas.drawLine(
      const Offset(27, 12),
      const Offset(30, 26),
      Paint()
        ..color = const Color(0xFFF3E8FF)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _MotifPainter oldDelegate) =>
      oldDelegate.char != char;
}

Alignment _focusFromCss(String focus) {
  final parts = focus.trim().split(RegExp(r'\s+'));
  final horiz = parts.isNotEmpty ? parts[0] : 'center';
  final vert = parts.length > 1 ? parts[1] : 'center';
  double x = 0;
  if (horiz == 'left') {
    x = -1;
  } else if (horiz == 'right') {
    x = 1;
  }
  double y = 0;
  if (vert.endsWith('%')) {
    final pct = double.tryParse(vert.replaceAll('%', '')) ?? 50;
    y = 1 - (pct / 50);
  }
  return Alignment(x, y.clamp(-1.0, 1.0));
}

class CharacterFrame extends StatelessWidget {
  const CharacterFrame({
    super.key,
    required this.char,
    this.size = 96,
    this.selected = false,
    this.focus = 'center 30%',
  });

  final Character char;
  final double size;
  final bool selected;
  final String focus;

  @override
  Widget build(BuildContext context) {
    final big = size >= 64;
    final radius = size * 0.24;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: SplatikColors.ink, width: 3),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [char.light, char.color, char.dark],
                stops: const [0.0, 0.42, 1.0],
              ),
              boxShadow: [
                const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
                if (selected) ...[
                  BoxShadow(
                    color: char.color,
                    spreadRadius: 3,
                  ),
                  const BoxShadow(
                    color: Color(0xFFFFF1D6),
                    spreadRadius: 1.5,
                  ),
                ],
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  left: size * 0.09,
                  right: size * 0.09,
                  top: size * 0.09,
                  bottom: size * 0.09,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: char.light,
                      borderRadius: BorderRadius.circular(radius * 0.75),
                      border: Border.all(color: SplatikColors.ink, width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(radius * 0.75),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            char.artAsset,
                            fit: BoxFit.cover,
                            alignment: _focusFromCss(focus),
                            gaplessPlayback: true,
                          ),
                          Align(
                            alignment: Alignment.topCenter,
                            child: FractionallySizedBox(
                              heightFactor: 0.38,
                              widthFactor: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.2),
                                      Colors.transparent,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.vertical(
                                    bottom: Radius.circular(size * 0.15),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (big) ..._rivets(size, radius),
              ],
            ),
          ),
          if (big)
            Positioned(
              right: -size * 0.08,
              bottom: -size * 0.08,
              child: Container(
                width: size * 0.36,
                height: size * 0.36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: char.dark,
                  border: Border.all(color: SplatikColors.ink, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: SplatikColors.ink,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: char.light, width: 2),
                ),
                child: Center(
                  child: Motif(char: char.id, size: size * 0.36 * 0.72),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

List<Widget> _rivets(double size, double radius) {
  final w = size * 0.07;
  final pos = w < 5 ? 5.0 : w;
  Widget rivet(Alignment a) => Align(
        alignment: a,
        child: Container(
          width: pos,
          height: pos,
          margin: EdgeInsets.all(size * 0.03),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFFFE27A),
            border: Border.all(color: SplatikColors.ink, width: 1.5),
          ),
        ),
      );
  return [
    rivet(Alignment.topLeft),
    rivet(Alignment.topRight),
    rivet(Alignment.bottomLeft),
  ];
}

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.char,
    this.sub,
    this.focus = 'center 22%',
    this.selected = false,
    this.child,
  });

  final Character char;
  final String? sub;
  final String focus;
  final bool selected;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 3 / 4,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final nameSize = (w * 0.11).clamp(14.0, 34.0);
          final subSize = (w * 0.05).clamp(9.0, 13.0);
          return Stack(
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(w * 0.05, w * 0.05, w * 0.05, w * 0.16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: SplatikColors.ink, width: 4),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [char.light, char.color, char.dark],
                    stops: const [0.0, 0.38, 1.0],
                  ),
                  boxShadow: [
                    const BoxShadow(
                      color: SplatikColors.ink,
                      offset: Offset(0, 8),
                    ),
                    if (selected) ...[
                      BoxShadow(color: char.color, spreadRadius: 4),
                      const BoxShadow(
                        color: Color(0xFFFFF1D6),
                        spreadRadius: 2,
                      ),
                    ],
                  ],
                ),
                child: Stack(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: char.light,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: SplatikColors.ink, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFFFE27A),
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(3),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.asset(
                                  char.artAsset,
                                  fit: BoxFit.cover,
                                  alignment: _focusFromCss(focus),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.topCenter,
                              child: FractionallySizedBox(
                                heightFactor: 0.3,
                                widthFactor: 1,
                                child: Container(
                                  margin: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(16),
                                      bottom: Radius.circular(24),
                                    ),
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                ),
                              ),
                            ),
                            ?child,
                          ],
                        ),
                      ),
                    ),
                    ..._rivets(w, 28),
                    Positioned(
                      left: w * 0.03,
                      top: w * 0.03,
                      child: Container(
                        width: w * 0.22,
                        height: w * 0.22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: char.dark,
                          border: Border.all(color: SplatikColors.ink, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: SplatikColors.ink,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        foregroundDecoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: char.light, width: 3),
                        ),
                        child: Center(
                          child: Motif(char: char.id, size: w * 0.22 * 0.7),
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * 0.07,
                      right: w * 0.07,
                      bottom: w * 0.035,
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            decoration: BoxDecoration(
                              color: char.color,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: SplatikColors.ink,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: SplatikColors.ink,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: StrokeInkText(
                              char.name,
                              textAlign: TextAlign.center,
                              style: splatikDisplay(
                                fontSize: nameSize,
                                color: Colors.white,
                                height: 1.1,
                              ),
                            ),
                          ),
                          if (sub != null)
                            Transform.translate(
                              offset: const Offset(0, -4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: SplatikColors.ink3,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: SplatikColors.ink,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  sub!,
                                  style: splatikDisplay(
                                    fontSize: subSize,
                                    color: SplatikColors.cream,
                                    fontStyle: FontStyle.normal,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class Nameplate extends StatelessWidget {
  const Nameplate({
    super.key,
    required this.char,
    this.sub,
  });

  final Character char;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.sizeOf(context).height < 520 ? 30.0 : 48.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: char.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: [
              BoxShadow(color: char.dark, offset: const Offset(0, -5)),
              const BoxShadow(
                color: SplatikColors.ink,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: StrokeInkText(
            char.name,
            style: splatikDisplay(fontSize: scale, color: Colors.white),
          ),
        ),
        if (sub != null)
          Transform.translate(
            offset: const Offset(12, -4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: SplatikColors.ink3,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: SplatikColors.ink, width: 3),
              ),
              child: Text(
                sub!,
                style: splatikDisplay(
                  fontSize: 12,
                  color: SplatikColors.cream,
                  fontStyle: FontStyle.normal,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class Pips extends StatelessWidget {
  const Pips({super.key, required this.value, required this.color});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final on = i + 1 <= value;
        return Container(
          width: 20,
          height: 10,
          margin: EdgeInsets.only(right: i == 4 ? 0 : 4),
          decoration: BoxDecoration(
            color: on ? color : SplatikColors.ink3,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: SplatikColors.ink, width: 2),
          ),
        );
      }),
    );
  }
}