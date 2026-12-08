/// Local match controls → engine [Input].
/// Keyboard / mouse (Windows) + twin-stick touch (mobile). Sampled each sim tick.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';

import '../engine/types.dart';
import '../render/arena_renderer.dart';

/// Mutable input state written by UI / platform callbacks; read once per sim step.
class MatchControls {
  final Set<LogicalKeyboardKey> keys = {};

  /// Mouse / touch pointers currently holding primary fire (arena click).
  final Set<int> firePointers = {};

  /// Stick-driven spray (aim stick magnitude > 0.25).
  bool stickFiring = false;

  double? aim;
  double? aimDist;
  bool rollEdge = false;
  bool lobEdge = false;

  /// Screen-space mouse (relative to game view).
  Offset? mouse;
  bool mouseAim = false;

  /// Virtual move stick (−1..1).
  Offset touchMove = Offset.zero;
  bool touchAiming = false;
  double? touchAim;

  /// True after a coarse/touch pointer was seen this match.
  bool preferTouchUi = false;

  bool get firing => stickFiring || firePointers.isNotEmpty;

  void onKeyDown(KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return;
    keys.add(e.logicalKey);
    if (e is KeyDownEvent) {
      if (e.logicalKey == LogicalKeyboardKey.space) rollEdge = true;
      if (e.logicalKey == LogicalKeyboardKey.keyQ) lobEdge = true;
    }
  }

  void onKeyUp(KeyEvent e) {
    if (e is KeyUpEvent) keys.remove(e.logicalKey);
  }

  void setMouse(Offset? local, {required bool active}) {
    mouse = local;
    mouseAim = active && local != null;
  }

  void pressFire(int pointerId) => firePointers.add(pointerId);

  void releaseFire(int pointerId) => firePointers.remove(pointerId);

  void pressLobEdge() => lobEdge = true;

  void pressRollEdge() => rollEdge = true;

  /// Clears held keys / fire / sticks (focus loss, pause resume, dispose).
  void releaseAllHeld() {
    keys.clear();
    firePointers.clear();
    stickFiring = false;
    rollEdge = false;
    lobEdge = false;
    mouse = null;
    mouseAim = false;
    touchMove = Offset.zero;
    touchAiming = false;
    touchAim = null;
  }

  Input sample({
    required Camera2D cam,
    required Size view,
    required double playerX,
    required double playerY,
    required bool live,
  }) {
    final kx = (_down(LogicalKeyboardKey.keyD) ||
                _down(LogicalKeyboardKey.arrowRight)
            ? 1.0
            : 0.0) -
        (_down(LogicalKeyboardKey.keyA) || _down(LogicalKeyboardKey.arrowLeft)
            ? 1.0
            : 0.0);
    final ky = (_down(LogicalKeyboardKey.keyS) ||
                _down(LogicalKeyboardKey.arrowDown)
            ? 1.0
            : 0.0) -
        (_down(LogicalKeyboardKey.keyW) || _down(LogicalKeyboardKey.arrowUp)
            ? 1.0
            : 0.0);

    var mx = kx != 0 ? kx : touchMove.dx;
    var my = ky != 0 ? ky : touchMove.dy;
    final len = math.sqrt(mx * mx + my * my);
    if (len > 1) {
      mx /= len;
      my /= len;
    }

    double? a = aim;
    double? ad = aimDist;

    if (mouseAim && mouse != null && !touchAiming) {
      final wx = cam.x + (mouse!.dx - view.width / 2) / cam.zoom;
      final wy = cam.y + (mouse!.dy - view.height / 2) / cam.zoom;
      a = math.atan2(wy - playerY, wx - playerX);
      ad = math.sqrt(
        (wx - playerX) * (wx - playerX) + (wy - playerY) * (wy - playerY),
      );
    } else if (touchAiming && touchAim != null) {
      a = touchAim;
      ad = null;
    } else if (!touchAiming && (touchMove.dx != 0 || touchMove.dy != 0)) {
      a = math.atan2(touchMove.dy, touchMove.dx);
      ad = null;
    }

    final roll = rollEdge;
    final lob = lobEdge;
    rollEdge = false;
    lobEdge = false;

    if (!live) {
      return Input(
        moveX: 0,
        moveY: 0,
        aim: a,
        aimDist: ad,
        firing: false,
        roll: false,
        lob: false,
        refill: false,
      );
    }

    return Input(
      moveX: mx,
      moveY: my,
      aim: a,
      aimDist: ad,
      firing: firing,
      roll: roll,
      lob: lob,
      refill: false,
    );
  }

  bool _down(LogicalKeyboardKey k) => keys.contains(k);

  void clear() => releaseAllHeld();
}
