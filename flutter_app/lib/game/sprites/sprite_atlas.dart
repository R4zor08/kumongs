// SPLATIK gameplay sprites: per-character atlases cut from HD animation sheets,
// plus the animation state machine (ported from `spriteAtlas.ts`).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../../data/ids.dart';
import '../../data/sheets.dart';

const int _pad = 6;
const int _atlasCols = 10;
const double _rollRecover = 0.12;
const double _blendSeconds = 0.09;

typedef BackAnim = AnimName;

/// Atlas sequence key: front view or `back:idle` / `back:run`.
typedef AnimKey = String;

AnimKey backAnimKey(BackAnim anim) => 'back:${anim.name}';

class AnimSpec {
  const AnimSpec({required this.fps, required this.loop});
  final double fps;
  final bool loop;
}

/// How each sequence plays (mirrors TS `ANIM_SPEC`).
const Map<AnimName, AnimSpec> animSpec = {
  AnimName.idle: AnimSpec(fps: 7, loop: true),
  AnimName.run: AnimSpec(fps: 15, loop: true),
  AnimName.aim: AnimSpec(fps: 22, loop: false),
  AnimName.spray: AnimSpec(fps: 26, loop: false),
  AnimName.roll: AnimSpec(fps: 21, loop: false),
  AnimName.lob: AnimSpec(fps: 17, loop: false),
  AnimName.refill: AnimSpec(fps: 10, loop: true),
  AnimName.hit: AnimSpec(fps: 16, loop: false),
  AnimName.ko: AnimSpec(fps: 10, loop: false),
  AnimName.respawn: AnimSpec(fps: 11, loop: false),
  AnimName.victory: AnimSpec(fps: 10, loop: true),
  AnimName.defeat: AnimSpec(fps: 8, loop: false),
};

class AtlasAnimRange {
  const AtlasAnimRange({required this.start, required this.count});
  final int start;
  final int count;
}

class SpriteAtlas {
  SpriteAtlas({
    required this.image,
    required this.cellW,
    required this.cellH,
    required this.anchorX,
    required this.anchorY,
    required this.cols,
    required this.anims,
    required this.cleaned,
  });

  final ui.Image image;
  final int cellW;
  final int cellH;
  final int anchorX;
  final int anchorY;
  final int cols;
  final Map<AnimKey, AtlasAnimRange> anims;
  final bool cleaned;

  void dispose() => image.dispose();
}

final Map<CharId, SpriteAtlas> _built = {};
final Map<CharId, Future<SpriteAtlas>> _loading = {};

/// Returns a ready atlas, or starts loading and returns null (web `getAtlas`).
SpriteAtlas? peekSpriteAtlas(CharId id) {
  if (_built[id] == null) {
    unawaited(loadSpriteAtlas(id));
  }
  return _built[id];
}

Future<SpriteAtlas> loadSpriteAtlas(CharId id, {AssetBundle? bundle}) {
  final existing = _built[id];
  if (existing != null) return Future.value(existing);
  final inflight = _loading[id];
  if (inflight != null) return inflight;
  final fut = _loadAtlasImpl(id, bundle ?? rootBundle);
  _loading[id] = fut;
  return fut;
}

Future<void> disposeSpriteAtlas(CharId id) async {
  _loading.remove(id);
  _built.remove(id)?.dispose();
}

Future<void> disposeAllSpriteAtlases() async {
  _loading.clear();
  for (final a in _built.values) {
    a.dispose();
  }
  _built.clear();
}

Future<SpriteAtlas> _loadAtlasImpl(CharId id, AssetBundle bundle) async {
  try {
    final sheet = sheetsFor(id);
    final used = <int>{};
    for (final list in sheet.anims.values) {
      for (final f in list) {
        used.add(f.source);
      }
    }
    for (final f in sheet.back.idle) {
      used.add(f.source);
    }
    for (final f in sheet.back.run) {
      used.add(f.source);
    }

    final imgs = await Future.wait(
      List.generate(sheet.sources.length, (k) async {
        if (!used.contains(k)) return null;
        return _loadUiImage(sheet.sources[k].assetPath, bundle);
      }),
    );

    final atlas = await buildSpriteAtlas(id, imgs);
    _built[id] = atlas;
    _loading.remove(id);
    return atlas;
  } catch (e, st) {
    _loading.remove(id);
    Error.throwWithStackTrace(
      Exception('Sprite sheet for $id failed to load: $e'),
      st,
    );
  }
}

Future<ui.Image> _loadUiImage(String assetPath, AssetBundle bundle) async {
  final data = await bundle.load(assetPath);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  final frame = await codec.getNextFrame();
  return frame.image;
}

class _RgbaSheet {
  _RgbaSheet(this.width, this.height, this.data);
  final int width;
  final int height;
  final Uint8List data;
}

Future<_RgbaSheet?> _readRgba(ui.Image img) async {
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (bd == null) return null;
  return _RgbaSheet(img.width, img.height, bd.buffer.asUint8List());
}

Future<ui.Image> _imageFromRgba(int w, int h, Uint8List rgba) async {
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, c.complete);
  return c.future;
}

/// Packs all frames for [id] into one atlas image.
Future<SpriteAtlas> buildSpriteAtlas(CharId id, List<ui.Image?> imgs) async {
  final sheet = sheetsFor(id);
  double scaleOf(int src) => sheet.sources[src].scale;

  final groups = <(AnimKey, List<FrameRect>)>[
    for (final a in AnimName.values) (a.name, sheet.anims[a]!),
    (backAnimKey(AnimName.idle), sheet.back.idle),
    (backAnimKey(AnimName.run), sheet.back.run),
  ];
  final all = groups.expand((g) => g.$2).toList();

  var left = 0.0;
  var right = 0.0;
  var up = 0.0;
  var down = 0.0;
  for (final f in all) {
    final s = scaleOf(f.source);
    left = math.max(left, f.anchorX * s);
    right = math.max(right, (f.w - f.anchorX) * s);
    up = math.max(up, f.anchorY * s);
    down = math.max(down, (f.h - f.anchorY) * s);
  }
  final ax = (left + _pad).ceil();
  final ay = (up + _pad).ceil();
  final cellW = (ax + right + _pad).ceil();
  final cellH = (ay + down + _pad).ceil();
  final rows = (all.length / _atlasCols).ceil();

  var cleaned = true;
  final data = await Future.wait(
    imgs.map((img) async {
      if (img == null) return null;
      try {
        return await _readRgba(img);
      } catch (_) {
        cleaned = false;
        return null;
      }
    }),
  );

  final recorder = ui.PictureRecorder();
  final ctx = Canvas(recorder);
  final anims = <AnimKey, AtlasAnimRange>{};
  var i = 0;
  for (final (key, list) in groups) {
    anims[key] = AtlasAnimRange(start: i, count: list.length);
    for (final f in list) {
      final s = scaleOf(f.source);
      final dx = (i % _atlasCols) * cellW + ax - f.anchorX * s;
      final dy = (i ~/ _atlasCols) * cellH + ay - f.anchorY * s;
      final d = f.source < data.length ? data[f.source] : null;
      final img = f.source < imgs.length ? imgs[f.source] : null;

      if (d != null) {
        final frameRgba = _cleanFrame(d, f.x, f.y, f.w, f.h);
        if (s == 1) {
          final frameImg = await _imageFromRgba(f.w, f.h, frameRgba);
          ctx.drawImage(
            frameImg,
            Offset(dx.roundToDouble(), dy.roundToDouble()),
            Paint()..filterQuality = FilterQuality.high,
          );
          frameImg.dispose();
        } else {
          final frameImg = await _imageFromRgba(f.w, f.h, frameRgba);
          final dstW = f.w * s;
          final dstH = f.h * s;
          ctx.drawImageRect(
            frameImg,
            Rect.fromLTWH(0, 0, f.w.toDouble(), f.h.toDouble()),
            Rect.fromLTWH(dx, dy, dstW, dstH),
            Paint()..filterQuality = FilterQuality.high,
          );
          frameImg.dispose();
        }
      } else if (img != null) {
        ctx.drawImageRect(
          img,
          Rect.fromLTWH(
            f.x.toDouble(),
            f.y.toDouble(),
            f.w.toDouble(),
            f.h.toDouble(),
          ),
          Rect.fromLTWH(dx, dy, f.w * s, f.h * s),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      i++;
    }
  }

  final picture = recorder.endRecording();
  final atlasImage = await picture.toImage(_atlasCols * cellW, rows * cellH);
  picture.dispose();

  return SpriteAtlas(
    image: atlasImage,
    cellW: cellW,
    cellH: cellH,
    anchorX: ax,
    anchorY: ay,
    cols: _atlasCols,
    anims: anims,
    cleaned: cleaned,
  );
}

/// Cuts one frame with transparent sheet haze (TS `cleanFrame`).
Uint8List _cleanFrame(_RgbaSheet sheet, int x0, int y0, int w, int h) {
  final out = Uint8List(w * h * 4);
  final s = sheet.data;
  final sw = sheet.width;
  final solid = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final k = ((y0 + y) * sw + x0 + x) * 4;
      final r = s[k];
      final g = s[k + 1];
      final b = s[k + 2];
      final a = s[k + 3];
      final mx = math.max(r, math.max(g, b));
      final mn = math.min(r, math.min(g, b));
      solid[y * w + x] = a >= 120 && (mx - mn > 40 || mx < 150) ? 1 : 0;
    }
  }

  final bg = Uint8List(w * h);
  final stack = <int>[];

  void seed(int i) {
    if (solid[i] == 0 && bg[i] == 0) {
      bg[i] = 1;
      stack.add(i);
    }
  }

  for (var x = 0; x < w; x++) {
    seed(x);
    seed((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    seed(y * w);
    seed(y * w + w - 1);
  }
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    final x = i % w;
    final y = i ~/ w;
    if (x > 0) seed(i - 1);
    if (x < w - 1) seed(i + 1);
    if (y > 0) seed(i - w);
    if (y < h - 1) seed(i + w);
  }

  final seen = Uint8List(w * h);
  for (var i = 0; i < w * h; i++) {
    if (solid[i] == 0 || seen[i] != 0) continue;
    final comp = <int>[i];
    seen[i] = 1;
    var touches = false;
    for (var n = 0; n < comp.length; n++) {
      final c = comp[n];
      final x = c % w;
      final y = c ~/ w;
      if (x == 0 || y == 0 || x == w - 1 || y == h - 1) touches = true;
      for (final d in [-1, 1, -w, w]) {
        final j = c + d;
        if (j < 0 || j >= w * h || seen[j] != 0 || solid[j] == 0) continue;
        if ((d == -1 && x == 0) || (d == 1 && x == w - 1)) continue;
        seen[j] = 1;
        comp.add(j);
      }
    }
    if (touches && comp.length < 400) {
      for (final c in comp) {
        bg[c] = 1;
      }
    }
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final k = ((y0 + y) * sw + x0 + x) * 4;
      final r = s[k];
      final g = s[k + 1];
      final b = s[k + 2];
      final a = s[k + 3];
      var keep = bg[i] == 0;
      if (!keep && a > 40) {
        final near =
            (x > 0 && bg[i - 1] == 0) ||
            (x < w - 1 && bg[i + 1] == 0) ||
            (y > 0 && bg[i - w] == 0) ||
            (y < h - 1 && bg[i + w] == 0);
        final mx = math.max(r, math.max(g, b));
        keep = near && mx < 200;
      }
      if (!keep) continue;
      final mx = math.max(r, math.max(g, b));
      final mn = math.min(r, math.min(g, b));
      if (a < 200 && mx - mn < 40 && mx >= 150) continue;
      final o = i * 4;
      out[o] = r;
      out[o + 1] = g;
      out[o + 2] = b;
      out[o + 3] = a;
    }
  }
  return out;
}

/* ───────────── Animation state machine ───────────── */

enum MatchOutcome { victory, defeat }

class AnimInput {
  const AnimInput({
    required this.t,
    required this.alive,
    required this.koAt,
    required this.spawnedAt,
    required this.moving,
    required this.rollStart,
    required this.rollUntil,
    required this.hitAt,
    required this.lastShotAt,
    required this.lastLobAt,
    required this.firing,
    required this.refilling,
    required this.outcome,
    required this.dir,
  });

  final double t;
  final bool alive;
  final double koAt;
  final double spawnedAt;
  final double moving;
  final double rollStart;
  final double rollUntil;
  final double hitAt;
  final double lastShotAt;
  final double lastLobAt;
  final bool firing;
  final bool refilling;
  final MatchOutcome? outcome;
  final double dir;
}

enum Facing { s, se, e, ne, n, nw, w, sw }

class PrevAnimFrame {
  PrevAnimFrame({
    required this.key,
    required this.frame,
    required this.at,
    required this.flip,
  });

  final AnimKey key;
  final int frame;
  final double at;
  final int flip;
}

class AnimTrack {
  AnimTrack({
    required this.state,
    required this.key,
    required this.since,
    required this.clock,
    required this.lastT,
    required this.prev,
    required this.frame,
    required this.facing,
    required this.flip,
  });

  AnimName state;
  AnimKey key;
  double since;
  double clock;
  double lastT;
  PrevAnimFrame? prev;
  int frame;
  Facing facing;
  int flip;
}

const _facings = [
  Facing.e,
  Facing.se,
  Facing.s,
  Facing.sw,
  Facing.w,
  Facing.nw,
  Facing.n,
  Facing.ne,
];

AnimTrack newTrack(double t, {int flip = 1}) => AnimTrack(
  state: AnimName.idle,
  key: AnimName.idle.name,
  since: t,
  clock: 0,
  lastT: t,
  prev: null,
  frame: 0,
  facing: flip < 0 ? Facing.w : Facing.e,
  flip: flip,
);

Facing facingOf(double dir, Facing current) {
  const sector = math.pi / 4;
  var a = dir % (math.pi * 2);
  if (a < 0) a += math.pi * 2;
  final cur = _facings.indexOf(current);
  var diff = (a - cur * sector).abs();
  diff = math.min(diff, math.pi * 2 - diff);
  if (diff < sector * 0.62) return current;
  return _facings[(a / sector).round() % 8];
}

({bool back, int flip}) _viewFor(Facing facing, int flip) {
  switch (facing) {
    case Facing.e:
    case Facing.se:
      return (back: false, flip: 1);
    case Facing.w:
    case Facing.sw:
      return (back: false, flip: -1);
    case Facing.ne:
      return (back: true, flip: 1);
    case Facing.nw:
      return (back: true, flip: -1);
    case Facing.n:
      return (back: true, flip: flip);
    case Facing.s:
      return (back: false, flip: flip);
  }
}

bool _hasBack(AnimName a) => a == AnimName.idle || a == AnimName.run;

AnimName pickAnim(AnimInput i) {
  final t = i.t;
  if (i.outcome == MatchOutcome.victory) return AnimName.victory;
  if (i.outcome == MatchOutcome.defeat) return AnimName.defeat;
  if (!i.alive) return AnimName.ko;
  if (t - i.spawnedAt < 0.55) return AnimName.respawn;
  if (t >= i.rollStart && t < i.rollUntil + _rollRecover) return AnimName.roll;
  if (t - i.hitAt < 0.28) return AnimName.hit;
  if (t - i.lastLobAt < 0.36) return AnimName.lob;
  if (t - i.lastShotAt < 0.22 && i.lastShotAt != i.lastLobAt) {
    return AnimName.spray;
  }
  if (i.refilling) return AnimName.refill;
  if (i.moving > 0.22) return AnimName.run;
  if (i.firing || t - i.lastShotAt < 0.7) return AnimName.aim;
  return AnimName.idle;
}

({AnimKey anim, int frame}) advance(
  AnimTrack track,
  SpriteAtlas atlas,
  AnimInput i,
) {
  final next = pickAnim(i);
  final dt = math.max(0, math.min(0.1, i.t - track.lastT));
  track.lastT = i.t;

  final holdFacing =
      next == AnimName.ko ||
      next == AnimName.respawn ||
      next == AnimName.victory ||
      next == AnimName.defeat;
  if (!holdFacing) track.facing = facingOf(i.dir, track.facing);
  final view = _viewFor(track.facing, track.flip);
  final key = view.back && _hasBack(next) ? backAnimKey(next) : next.name;

  if (key != track.key || view.flip != track.flip) {
    track.prev = PrevAnimFrame(
      key: track.key,
      frame: track.frame,
      at: i.t,
      flip: track.flip,
    );
  }
  track.flip = view.flip;
  track.key = key;

  final retrigger =
      (next == AnimName.spray &&
          track.state == AnimName.spray &&
          i.lastShotAt > track.since) ||
      (next == AnimName.hit &&
          track.state == AnimName.hit &&
          i.hitAt > track.since);
  if (next != track.state || retrigger) {
    track.state = next;
    track.since = i.t;
    track.clock = switch (next) {
      AnimName.roll => math.max(0, i.t - i.rollStart),
      AnimName.ko => math.max(0, i.t - i.koAt),
      _ => 0,
    };
  } else {
    track.clock +=
        dt * (next == AnimName.run ? 0.55 + 0.45 * math.min(1, i.moving) : 1);
  }

  final count = atlas.anims[key]!.count;
  final spec = animSpec[next]!;
  late final int frame;
  if (next == AnimName.roll) {
    final total = i.rollUntil - i.rollStart + _rollRecover;
    frame = math.min(count - 1, ((track.clock / total) * count).floor());
  } else {
    final n = (track.clock * spec.fps).floor();
    frame = spec.loop ? n % count : math.min(count - 1, n);
  }
  track.frame = frame;
  return (anim: key, frame: frame);
}

class DrawFrameOpts {
  const DrawFrameOpts({
    this.face = 1,
    this.scale = 1,
    this.alpha = 1,
    this.flash = 0,
    this.outline,
    this.filterQuality = FilterQuality.high,
  });

  /// 1 = facing right, -1 = mirrored (overridden by track.flip in [drawAnimTrack]).
  final int face;
  final double scale;
  final double alpha;
  final double flash;
  final Color? outline;
  final FilterQuality filterQuality;
}

void drawAtlasFrame(
  Canvas canvas,
  SpriteAtlas atlas,
  AnimKey anim,
  int frame,
  DrawFrameOpts o,
) {
  final range = atlas.anims[anim]!;
  final idx = range.start + frame;
  final sx = (idx % atlas.cols) * atlas.cellW;
  final sy = (idx ~/ atlas.cols) * atlas.cellH;
  final src = Rect.fromLTWH(
    sx.toDouble(),
    sy.toDouble(),
    atlas.cellW.toDouble(),
    atlas.cellH.toDouble(),
  );
  final dst = Rect.fromLTWH(
    -atlas.anchorX.toDouble(),
    -atlas.anchorY.toDouble(),
    atlas.cellW.toDouble(),
    atlas.cellH.toDouble(),
  );

  canvas.save();
  final sxScale = o.face < 0 ? -o.scale : o.scale;
  canvas.scale(sxScale, o.scale);

  final paint = Paint()..filterQuality = o.filterQuality;
  if (o.outline != null) {
    final rim = Paint()
      ..filterQuality = o.filterQuality
      ..color = o.outline!.withValues(alpha: o.alpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    // Single outline pass on Battery/low quality; triple on High.
    final offsets = o.filterQuality == FilterQuality.high
        ? const [Offset(0, 0), Offset(1, 0), Offset(-1, 0)]
        : const [Offset(0, 0)];
    for (final off in offsets) {
      canvas.save();
      canvas.translate(off.dx, off.dy);
      canvas.drawImageRect(atlas.image, src, dst, rim);
      canvas.restore();
    }
  }

  if (o.alpha < 1) {
    paint.color = Color.fromRGBO(255, 255, 255, o.alpha);
  }
  canvas.drawImageRect(atlas.image, src, dst, paint);

  if (o.flash > 0) {
    final flashPaint = Paint()
      ..filterQuality = o.filterQuality
      ..color = Color.fromRGBO(255, 255, 255, o.alpha * o.flash)
      ..colorFilter = const ColorFilter.matrix(<double>[
        3,
        0,
        0,
        0,
        0,
        0,
        3,
        0,
        0,
        0,
        0,
        0,
        3,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]);
    canvas.drawImageRect(atlas.image, src, dst, flashPaint);
  }
  canvas.restore();
}

void drawAnimTrack(
  Canvas canvas,
  SpriteAtlas atlas,
  AnimTrack track,
  double t,
  DrawFrameOpts o,
) {
  final p = track.prev;
  final now = DrawFrameOpts(
    face: track.flip,
    scale: o.scale,
    alpha: o.alpha,
    flash: o.flash,
    outline: o.outline,
    filterQuality: o.filterQuality,
  );
  if (p != null && t - p.at < _blendSeconds) {
    final k = (t - p.at) / _blendSeconds;
    drawAtlasFrame(canvas, atlas, track.key, track.frame, now);
    final prevCount = atlas.anims[p.key]!.count;
    drawAtlasFrame(
      canvas,
      atlas,
      p.key,
      math.min(p.frame, prevCount - 1),
      DrawFrameOpts(
        face: p.flip,
        scale: o.scale,
        alpha: o.alpha * (1 - k),
        flash: 0,
        outline: o.outline,
        filterQuality: o.filterQuality,
      ),
    );
    return;
  }
  drawAtlasFrame(canvas, atlas, track.key, track.frame, now);
}

Map<AnimName, int> frameCounts(CharId id) {
  final a = sheetsFor(id).anims;
  return {for (final e in a.entries) e.key: e.value.length};
}
