import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Minimal SVG `d` parser for SPLATIK icon / splat paths (M/L/H/V/C/S/Q/A/Z).
Path splatikSvgPath(String d) => SvgPathParser(d).parse();

class SvgPathParser {
  SvgPathParser(this._data);

  final String _data;
  int _i = 0;
  double _x = 0;
  double _y = 0;
  double _startX = 0;
  double _startY = 0;
  double? _cx;
  double? _cy;
  Path? _path;

  Path parse() {
    _path = Path();
    while (_i < _data.length) {
      _skip();
      if (_i >= _data.length) {
        break;
      }
      final cmd = _data[_i];
      if (_isCmd(cmd)) {
        _i++;
        _command(cmd);
      } else {
        _command('L');
      }
    }
    return _path!;
  }

  bool _isCmd(String c) =>
      'MmLlHhVvCcSsQqAaZz'.contains(c);

  void _command(String cmd) {
    switch (cmd) {
      case 'M':
        _x = _num();
        _y = _num();
        _startX = _x;
        _startY = _y;
        _path!.moveTo(_x, _y);
        while (_hasNum()) {
          _x = _num();
          _y = _num();
          _path!.lineTo(_x, _y);
        }
      case 'm':
        _x += _num();
        _y += _num();
        _startX = _x;
        _startY = _y;
        _path!.moveTo(_x, _y);
        while (_hasNum()) {
          _x += _num();
          _y += _num();
          _path!.lineTo(_x, _y);
        }
      case 'L':
        while (_hasNum()) {
          _x = _num();
          _y = _num();
          _path!.lineTo(_x, _y);
        }
      case 'l':
        while (_hasNum()) {
          _x += _num();
          _y += _num();
          _path!.lineTo(_x, _y);
        }
      case 'H':
        while (_hasNum()) {
          _x = _num();
          _path!.lineTo(_x, _y);
        }
      case 'h':
        while (_hasNum()) {
          _x += _num();
          _path!.lineTo(_x, _y);
        }
      case 'V':
        while (_hasNum()) {
          _y = _num();
          _path!.lineTo(_x, _y);
        }
      case 'v':
        while (_hasNum()) {
          _y += _num();
          _path!.lineTo(_x, _y);
        }
      case 'C':
        while (_hasNum()) {
          final x1 = _num();
          final y1 = _num();
          final x2 = _num();
          final y2 = _num();
          _x = _num();
          _y = _num();
          _path!.cubicTo(x1, y1, x2, y2, _x, _y);
          _cx = x2;
          _cy = y2;
        }
      case 'c':
        while (_hasNum()) {
          final x1 = _x + _num();
          final y1 = _y + _num();
          final x2 = _x + _num();
          final y2 = _y + _num();
          _x += _num();
          _y += _num();
          _path!.cubicTo(x1, y1, x2, y2, _x, _y);
          _cx = x2;
          _cy = y2;
        }
      case 'S':
        while (_hasNum()) {
          final x2 = _num();
          final y2 = _num();
          _x = _num();
          _y = _num();
          final x1 = _x + (_x - (_cx ?? _x));
          final y1 = _y + (_y - (_cy ?? _y));
          _path!.cubicTo(x1, y1, x2, y2, _x, _y);
          _cx = x2;
          _cy = y2;
        }
      case 's':
        while (_hasNum()) {
          final x2 = _x + _num();
          final y2 = _y + _num();
          _x += _num();
          _y += _num();
          final x1 = _x + (_x - (_cx ?? _x));
          final y1 = _y + (_y - (_cy ?? _y));
          _path!.cubicTo(x1, y1, x2, y2, _x, _y);
          _cx = x2;
          _cy = y2;
        }
      case 'Q':
        while (_hasNum()) {
          final x1 = _num();
          final y1 = _num();
          _x = _num();
          _y = _num();
          _path!.quadraticBezierTo(x1, y1, _x, _y);
          _cx = x1;
          _cy = y1;
        }
      case 'q':
        while (_hasNum()) {
          final x1 = _x + _num();
          final y1 = _y + _num();
          _x += _num();
          _y += _num();
          _path!.quadraticBezierTo(x1, y1, _x, _y);
          _cx = x1;
          _cy = y1;
        }
      case 'A':
        while (_hasNum()) {
          final rx = _num();
          final ry = _num();
          final rot = _num();
          final large = _num().toInt();
          final sweep = _num().toInt();
          final x = _num();
          final y = _num();
          _arcTo(rx, ry, rot, large == 1, sweep == 1, x, y);
          _x = x;
          _y = y;
        }
      case 'a':
        while (_hasNum()) {
          final rx = _num();
          final ry = _num();
          final rot = _num();
          final large = _num().toInt();
          final sweep = _num().toInt();
          final x = _x + _num();
          final y = _y + _num();
          _arcTo(rx, ry, rot, large == 1, sweep == 1, x, y);
          _x = x;
          _y = y;
        }
      case 'Z':
      case 'z':
        _path!.close();
        _x = _startX;
        _y = _startY;
      default:
        break;
    }
  }

  void _arcTo(
    double rx,
    double ry,
    double xAxisRotation,
    bool largeArc,
    bool sweep,
    double x,
    double y,
  ) {
    if (rx == 0 || ry == 0) {
      _path!.lineTo(x, y);
      return;
    }
    final sinPhi = math.sin(xAxisRotation * math.pi / 180);
    final cosPhi = math.cos(xAxisRotation * math.pi / 180);
    final dx = (_x - x) / 2;
    final dy = (_y - y) / 2;
    final x1p = cosPhi * dx + sinPhi * dy;
    final y1p = -sinPhi * dx + cosPhi * dy;
    rx = rx.abs();
    ry = ry.abs();
    var rxSq = rx * rx;
    var rySq = ry * ry;
    final x1pSq = x1p * x1p;
    final y1pSq = y1p * y1p;
    var lambda = x1pSq / rxSq + y1pSq / rySq;
    if (lambda > 1) {
      final root = math.sqrt(lambda);
      rx *= root;
      ry *= root;
      rxSq = rx * rx;
      rySq = ry * ry;
    }
    final sign = largeArc == sweep ? -1 : 1;
    final coef = sign *
        math.sqrt(
          ((rxSq * rySq) - (rxSq * y1pSq) - (rySq * x1pSq)).abs() /
              (rxSq * y1pSq + rySq * x1pSq),
        );
    final cxp = coef * rx * y1p / ry;
    final cyp = coef * -ry * x1p / rx;
    final cx =
        cosPhi * cxp - sinPhi * cyp + (_x + x) / 2;
    final cy =
        sinPhi * cxp + cosPhi * cyp + (_y + y) / 2;
    final theta1 = _angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry);
    var dTheta = _angle(
      (x1p - cxp) / rx,
      (y1p - cyp) / ry,
      (-x1p - cxp) / rx,
      (-y1p - cyp) / ry,
    );
    if (!sweep && dTheta > 0) {
      dTheta -= 2 * math.pi;
    } else if (sweep && dTheta < 0) {
      dTheta += 2 * math.pi;
    }
  final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2,
      height: ry * 2,
    );
    _path!.addArc(rect, theta1, dTheta);
  }

  double _angle(double ux, double uy, double vx, double vy) =>
      math.atan2(ux * vy - uy * vx, ux * vx + uy * vy);

  void _skip() {
    while (_i < _data.length && (', \t\n\r'.contains(_data[_i]))) {
      _i++;
    }
  }

  bool _hasNum() {
    _skip();
    if (_i >= _data.length) {
      return false;
    }
    final c = _data[_i];
    return c == '-' ||
        c == '+' ||
        c == '.' ||
        (c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57);
  }

  double _num() {
    _skip();
    final start = _i;
    if (_i < _data.length && (_data[_i] == '-' || _data[_i] == '+')) {
      _i++;
    }
    while (_i < _data.length &&
        ((_data[_i].codeUnitAt(0) >= 48 && _data[_i].codeUnitAt(0) <= 57) ||
            _data[_i] == '.')) {
      _i++;
    }
    if (_i == start) {
      return 0;
    }
    return double.parse(_data.substring(start, _i));
  }
}

const _splatBlobD =
    'M52 8c6 0 7 12 13 13s12-8 17-3-4 13 0 18 15 2 15 9-11 7-12 13 9 12 4 17-13-2-17 3-1 15-9 15-7-11-13-12-12 9-17 4 2-13-3-17-15 0-15-8 11-8 12-14-9-12-4-17 13 1 17-4-1-14 7-15 4 8 9 6 2-12 9-12Z';

/// Paint splash from `ui.tsx` — same SVG path, ink outline, highlight ellipse.
class Splat extends StatelessWidget {
  const Splat({
    super.key,
    required this.color,
    this.size = 100,
    this.rotation = 0,
  });

  final Color color;
  final double size;
  final double rotation;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation * math.pi / 180,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _SplatPainter(fill: color),
        ),
      ),
    );
  }
}

class _SplatPainter extends CustomPainter {
  _SplatPainter({required this.fill});

  final Color fill;

  static final Path _blob = splatikSvgPath(_splatBlobD);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas.scale(scale, scale);

    final inkStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = SplatikColors.ink
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()..color = fill;

    canvas.drawPath(_blob, fillPaint);
    canvas.drawPath(_blob, inkStroke);

    canvas.drawCircle(
      const Offset(90, 14),
      5,
      fillPaint,
    );
    canvas.drawCircle(
      const Offset(90, 14),
      5,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = SplatikColors.ink
        ..strokeWidth = 2.5,
    );

    canvas.drawCircle(
      const Offset(10, 86),
      4,
      fillPaint,
    );
    canvas.drawCircle(
      const Offset(10, 86),
      4,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = SplatikColors.ink
        ..strokeWidth = 2.5,
    );

    canvas.save();
    canvas.translate(40, 36);
    canvas.rotate(-30 * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 18, height: 10),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplatPainter oldDelegate) =>
      oldDelegate.fill != fill;
}