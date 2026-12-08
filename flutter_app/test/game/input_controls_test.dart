import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/game/engine/types.dart';
import 'package:splatik/game/input/match_controls.dart';
import 'package:splatik/game/render/arena_renderer.dart';

void main() {
  late MatchControls c;
  final cam = Camera2D()
    ..x = 800
    ..y = 500
    ..zoom = 1;
  const view = Size(1280, 720);

  setUp(() => c = MatchControls());

  Input sample({bool live = true}) => c.sample(
        cam: cam,
        view: view,
        playerX: 800,
        playerY: 500,
        live: live,
      );

  test('keyboard axes produce normalized diagonal movement', () {
    c.keys.addAll([LogicalKeyboardKey.keyD, LogicalKeyboardKey.keyW]);
    final i = sample();
    expect(i.moveX, closeTo(0.7071, 0.01));
    expect(i.moveY, closeTo(-0.7071, 0.01));
  });

  test('space and Q edges fire once per sample', () {
    c.rollEdge = true;
    c.lobEdge = true;
    final a = sample();
    expect(a.roll, isTrue);
    expect(a.lob, isTrue);
    final b = sample();
    expect(b.roll, isFalse);
    expect(b.lob, isFalse);
  });

  test('move stick and aim stick can be active together', () {
    c.touchMove = const Offset(1, 0);
    c.touchAiming = true;
    c.touchAim = 1.2;
    c.stickFiring = true;
    final i = sample();
    expect(i.moveX, 1);
    expect(i.moveY, 0);
    expect(i.aim, 1.2);
    expect(i.firing, isTrue);
  });

  test('rapid roll edges for 60s-equivalent samples stay edge-triggered', () {
    // 60 FPS * 60s = 3600 presses — no stuck edge, no accumulation.
    for (var n = 0; n < 3600; n++) {
      c.rollEdge = true;
      c.lobEdge = true;
      final i = sample();
      expect(i.roll, isTrue);
      expect(i.lob, isTrue);
      expect(c.rollEdge, isFalse);
      expect(c.lobEdge, isFalse);
    }
  });

  test('releaseAllHeld clears stuck keys and fire pointers', () {
    c.keys.add(LogicalKeyboardKey.keyA);
    c.pressFire(7);
    c.stickFiring = true;
    c.touchMove = const Offset(0.5, 0.5);
    c.releaseAllHeld();
    final i = sample();
    expect(i.moveX, 0);
    expect(i.moveY, 0);
    expect(i.firing, isFalse);
    expect(c.keys, isEmpty);
    expect(c.firePointers, isEmpty);
  });

  test('live=false zeros movement and actions but keeps aim', () {
    c.touchMove = const Offset(1, 0);
    c.stickFiring = true;
    c.rollEdge = true;
    c.setMouse(const Offset(900, 400), active: true);
    final i = sample(live: false);
    expect(i.moveX, 0);
    expect(i.firing, isFalse);
    expect(i.roll, isFalse);
    expect(i.aim, isNotNull);
  });

  test('mouse aim maps screen coords through camera', () {
    c.setMouse(const Offset(640 + 100, 360), active: true);
    final i = sample();
    expect(i.aim, closeTo(0, 0.05));
    expect(i.aimDist, closeTo(100, 1));
  });

  test('keyboard and touch axes merge per-axis like the web game', () {
    c.touchMove = const Offset(0, 1);
    c.keys.add(LogicalKeyboardKey.keyD);
    final i = sample();
    // kx from D, ky from stick → normalized diagonal
    expect(i.moveX, closeTo(0.7071, 0.01));
    expect(i.moveY, closeTo(0.7071, 0.01));
  });

  test('touch cancel path clears stick fire without affecting arena fire', () {
    c.pressFire(1);
    c.stickFiring = true;
    c.touchAiming = true;
    c.stickFiring = false;
    c.touchAiming = false;
    expect(sample().firing, isTrue);
    c.releaseFire(1);
    expect(sample().firing, isFalse);
  });
}
