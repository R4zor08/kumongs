import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/assets/asset_paths.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/data/sheets.dart';
import 'package:splatik/game/sprites/sprite_atlas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all four chars have front and extra sheet assets', () async {
    final missing = <String>[];
    for (final id in CharId.values) {
      for (final path in [
        AssetPaths.sheetFront(id),
        AssetPaths.sheetExtra(id),
      ]) {
        try {
          await rootBundle.load(path);
        } catch (e) {
          missing.add('$path ($e)');
        }
      }
    }
    expect(missing, isEmpty, reason: missing.join('\n'));
  });

  test('sheet frame data covers core locomotion and outcomes', () {
    const required = [
      AnimName.idle,
      AnimName.run,
      AnimName.aim,
      AnimName.roll,
      AnimName.victory,
      AnimName.defeat,
    ];
    for (final id in CharId.values) {
      final sheet = sheetsFor(id);
      expect(sheet.anims.keys, containsAll(required));
      for (final anim in required) {
        expect(sheet.anims[anim], isNotEmpty, reason: '$id $anim');
      }
      expect(sheet.back.idle, isNotEmpty);
      expect(sheet.back.run, isNotEmpty);
    }
  });

  test('advance idle uses same frame duration as TS animSpec', () async {
    final atlas = await _stubAtlas(CharId.mango);
    final spec = animSpec[AnimName.idle]!;
    final count = atlas.anims[AnimName.idle.name]!.count;
    expect(count, 8);

    final frameDur = 1 / spec.fps;
    expect((frameDur * 0.99 * spec.fps).floor(), 0);
    expect((frameDur * spec.fps).floor(), 1);

    const step = 1 / 120;
    final track = newTrack(100);
    var t = 100.0;
    advance(track, atlas, _idleInput(t));
    final targetClock = frameDur * 1.02;
    while (track.clock < targetClock) {
      t += step;
      advance(track, atlas, _idleInput(t));
    }
    expect(track.state, AnimName.idle);
    expect((track.clock * spec.fps).floor(), 1);
    expect(track.frame, 1);

    final loopTrack = newTrack(200);
    t = 200;
    advance(loopTrack, atlas, _idleInput(t));
    final loopClock = frameDur * count * 1.02;
    while (loopTrack.clock < loopClock) {
      t += step;
      advance(loopTrack, atlas, _idleInput(t));
    }
    expect(loopTrack.frame, 0);
  });

  test('track does not reset when staying in same anim state', () async {
    final atlas = await _stubAtlas(CharId.mango);
    final track = newTrack(1);
    const dt = 1 / 60;

    advance(
      track,
      atlas,
      AnimInput(
        t: 1,
        alive: true,
        koAt: -99,
        spawnedAt: -10,
        moving: 0,
        rollStart: -99,
        rollUntil: -99,
        hitAt: -99,
        lastShotAt: -99,
        lastLobAt: -99,
        firing: false,
        refilling: false,
        outcome: null,
        dir: 0,
      ),
    );
    final since = track.since;
    final clock0 = track.clock;

    advance(
      track,
      atlas,
      AnimInput(
        t: 1 + dt,
        alive: true,
        koAt: -99,
        spawnedAt: -10,
        moving: 0,
        rollStart: -99,
        rollUntil: -99,
        hitAt: -99,
        lastShotAt: -99,
        lastLobAt: -99,
        firing: false,
        refilling: false,
        outcome: null,
        dir: 0,
      ),
    );

    expect(track.state, AnimName.idle);
    expect(track.since, since);
    expect(track.clock, greaterThan(clock0));
    expect(track.frame, greaterThanOrEqualTo(0));
  });

  test('pickAnim maps outcome when match is over', () {
    final v = pickAnim(
      AnimInput(
        t: 10,
        alive: true,
        koAt: 0,
        spawnedAt: 0,
        moving: 0,
        rollStart: -99,
        rollUntil: -99,
        hitAt: -99,
        lastShotAt: -99,
        lastLobAt: -99,
        firing: false,
        refilling: false,
        outcome: MatchOutcome.victory,
        dir: 0,
      ),
    );
    expect(v, AnimName.victory);
  });
}

AnimInput _idleInput(double t) => AnimInput(
  t: t,
  alive: true,
  koAt: -9,
  spawnedAt: -99,
  moving: 0,
  rollStart: -99,
  rollUntil: -99,
  hitAt: -9,
  lastShotAt: -9,
  lastLobAt: -9,
  firing: false,
  refilling: false,
  outcome: null,
  dir: 0,
);

Future<SpriteAtlas> _stubAtlas(CharId id) async {
  final sheet = sheetsFor(id);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, 64, 64),
    ui.Paint()..color = const ui.Color(0x00000000),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(64, 64);
  picture.dispose();

  final anims = <String, AtlasAnimRange>{};
  var i = 0;
  for (final a in AnimName.values) {
    final list = sheet.anims[a]!;
    anims[a.name] = AtlasAnimRange(start: i, count: list.length);
    i += list.length;
  }
  anims[backAnimKey(AnimName.idle)] = AtlasAnimRange(
    start: i,
    count: sheet.back.idle.length,
  );
  i += sheet.back.idle.length;
  anims[backAnimKey(AnimName.run)] = AtlasAnimRange(
    start: i,
    count: sheet.back.run.length,
  );

  return SpriteAtlas(
    image: image,
    cellW: 32,
    cellH: 32,
    anchorX: 10,
    anchorY: 10,
    cols: 10,
    anims: anims,
    cleaned: true,
  );
}
