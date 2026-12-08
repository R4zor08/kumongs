import 'package:flutter/widgets.dart';

import '../constants.dart';

/// Scales UI from the original 1280×720 design viewport.
class DesignScale {
  DesignScale._(this.scale, this.size);

  final double scale;
  final Size size;

  factory DesignScale.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final sx = size.width / designWidth;
    final sy = size.height / designHeight;
    return DesignScale._(sx < sy ? sx : sy, size);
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
}
