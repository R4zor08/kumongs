import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Display / body families from the original `@theme` (`Lilita One`, `Nunito`).
abstract final class SplatikFonts {
  static const String display = 'LilitaOne';
  static const String body = 'Nunito';
}

TextStyle splatikDisplay({
  double? fontSize,
  Color color = SplatikColors.cream,
  FontStyle fontStyle = FontStyle.italic,
  double? letterSpacing,
  double? height,
}) {
  return TextStyle(
    fontFamily: SplatikFonts.display,
    fontSize: fontSize,
    color: color,
    fontStyle: fontStyle,
    letterSpacing: letterSpacing,
    height: height,
  );
}

TextStyle splatikBody({
  double? fontSize,
  Color color = SplatikColors.cream,
  FontWeight fontWeight = FontWeight.w800,
  double? letterSpacing,
  double? height,
}) {
  return TextStyle(
    fontFamily: SplatikFonts.body,
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
    letterSpacing: letterSpacing,
    height: height,
  );
}

double _strokeWidth(double fontSize) => fontSize * 0.14;

/// Approximates `.stroke-ink` — ink stroke under fill + bottom ink shadow.
class StrokeInkText extends StatelessWidget {
  const StrokeInkText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final merged = (style ?? splatikDisplay()).copyWith(
      shadows: const [],
      foreground: null,
    );
    final fontSize = merged.fontSize ?? 16;
    final stroke = _strokeWidth(fontSize);
  final shadowDy = fontSize * 0.09;

    final strokeStyle = merged.copyWith(
      color: null,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = SplatikColors.ink
        ..strokeJoin = StrokeJoin.round,
      shadows: const [],
    );

    final fillStyle = merged.copyWith(
      shadows: [
        Shadow(
          color: SplatikColors.ink,
          offset: Offset(0, shadowDy),
        ),
      ],
    );

    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          style: strokeStyle,
        ),
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          style: fillStyle,
        ),
      ],
    );
  }
}

/// Approximates `.stroke-brown` — brown stroke under fill + bottom brown shadow.
class StrokeBrownText extends StatelessWidget {
  const StrokeBrownText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final merged = (style ?? splatikDisplay(color: Colors.white)).copyWith(
      shadows: const [],
      foreground: null,
    );
    final fontSize = merged.fontSize ?? 16;
    final stroke = _strokeWidth(fontSize);
    final shadowDy = fontSize * 0.1;

    final strokeStyle = merged.copyWith(
      color: null,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = SplatikColors.brown
        ..strokeJoin = StrokeJoin.round,
      shadows: const [],
    );

    final fillStyle = merged.copyWith(
      shadows: [
        Shadow(
          color: SplatikColors.brown,
          offset: Offset(0, shadowDy),
        ),
      ],
    );

    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          style: strokeStyle,
        ),
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          style: fillStyle,
        ),
      ],
    );
  }
}

/// Display headline with `skewX(-6deg)` from the original frames.
class DisplayHeadline extends StatelessWidget {
  const DisplayHeadline(
    this.text, {
    super.key,
    this.style,
    this.skew = -0.105, // ~tan(-6°)
    this.strokeInk = true,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final double skew;
  final bool strokeInk;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final child = strokeInk
        ? StrokeInkText(
            text,
            style: style,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
          )
        : Text(
            text,
            style: style,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
          );

    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.skewX(skew),
      child: child,
    );
  }
}