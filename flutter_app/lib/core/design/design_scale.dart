import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../constants.dart';

/// Scales UI from the original 1280×720 design viewport.
class DesignScale {
  DesignScale._(this.scale, this.size, this.padding);

  final double scale;
  final Size size;
  final EdgeInsets padding;

  factory DesignScale.of(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    // Use the safe content box so landscape notches / taskbars don't clip UI.
    final contentW =
        (size.width - mq.padding.horizontal).clamp(1.0, size.width);
    final contentH =
        (size.height - mq.padding.vertical).clamp(1.0, size.height);
    final sx = contentW / designWidth;
    final sy = contentH / designHeight;
    var scale = sx < sy ? sx : sy;
    // Short landscape phones (e.g. 800×360) would otherwise shrink to ~0.5 and
    // force label wrap / oversized relative icons. Floor toward width scale.
    if (size.width > size.height && size.height < 520) {
      scale = math.max(scale, math.min(sx, 0.82));
    }
    return DesignScale._(scale, size, mq.padding);
  }

  double s(double designPx) => designPx * scale;

  EdgeInsets insets({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) => EdgeInsets.fromLTRB(s(left), s(top), s(right), s(bottom));

  BorderRadius radius(double designPx) => BorderRadius.circular(s(designPx));

  /// True when height is under the original `short` breakpoint (520 CSS px).
  bool get isShort => size.height < 520;

  /// Landscape phone / tablet short-edge layouts (web `short` + wide).
  bool get isLandscape => size.width > size.height;

  /// Content width usable after system insets (notches, gesture bars).
  double get contentWidth =>
      (size.width - padding.horizontal).clamp(1.0, size.width);

  /// Content height usable after system insets.
  double get contentHeight =>
      (size.height - padding.vertical).clamp(1.0, size.height);

  /// Wide dock / two-pane breakpoint aligned with web `min-width: 768`.
  bool get isWide => contentWidth >= 768;

  /// Tablet / desktop-ish width for denser grids.
  bool get isXWide => contentWidth >= 1024;
}
