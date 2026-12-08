/// Arena draw — painted map floors + HD character sprites (Phase 5).
/// Layer order mirrors `render.ts`: floor → terrain → paint → fighters → FX.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../../assets/asset_paths.dart';
import '../../core/theme.dart';
import '../../data/game_content.dart';
import '../engine/engine.dart';
import '../sprites/sprites.dart';
import '../terrain/terrain.dart';

final Map<String, Color> _hexOpaque = {};

Color parseHex(String hex, {double alpha = 1}) {
  var h = hex.trim();
  if (h.startsWith('#')) h = h.substring(1);
  if (h.length == 6) h = 'FF$h';
  if (alpha >= 0.999) {
    final cached = _hexOpaque[h];
    if (cached != null) return cached;
    final v = int.tryParse(h, radix: 16) ?? 0xFF21182E;
    return _hexOpaque[h] = Color(v);
  }
  final v = int.tryParse(h, radix: 16) ?? 0xFF21182E;
  return Color(v).withValues(alpha: alpha);
}

class Camera2D {
  double x = W / 2;
  double y = H / 2;
  double zoom = 1;

  void follow(
    Fighter focus,
    double vw,
    double vh,
    double dt, {
    bool reducedMotion = false,
  }) {
    final halfW = vw / 2 / zoom;
    final halfH = vh / 2 / zoom;
    final tx = halfW * 2 >= W + 160
        ? W / 2
        : _clamp(focus.x, halfW - 80, W - halfW + 80);
    final ty = halfH * 2 >= H + 160
        ? H / 2
        : _clamp(focus.y, halfH - 80, H - halfH + 80);
    final k = reducedMotion ? 1.0 : math.min(1, dt * 6);
    x += (tx - x) * k;
    y += (ty - y) * k;
  }
}

class DrawOpts {
  const DrawOpts({
    this.shapeMarkers = true,
    this.highContrast = false,
    this.aimLine = false,
    this.reducedMotion = false,
    this.filterQuality = FilterQuality.high,
    this.usePaintSaveLayer = true,
    this.detailedFloaters = true,
    this.cullEntities = true,
  });

  final bool shapeMarkers;
  final bool highContrast;
  final bool aimLine;
  final bool reducedMotion;
  final FilterQuality filterQuality;
  final bool usePaintSaveLayer;
  final bool detailedFloaters;
  final bool cullEntities;
}

/// Persistent paint layer + floor bake for one match.
class ArenaRenderer {
  ArenaRenderer(this.map);

  final ArenaMap map;
  ui.Picture? floorPicture;
  ui.Picture? _paintPicture;
  bool _paintDirty = true;
  int _paintBakedCount = 0;
  bool _ready = false;

  final List<PaintSplat> _baked = [];
  final FighterAnimTracks animTracks = FighterAnimTracks();
  final Map<CharId, ui.Image> portraits = {};
  ui.Image? arenaArt;

  // Reused paints — safe because draw is single-threaded on the UI isolate.
  final Paint _fill = Paint();
  final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  final Paint _edgePaint = Paint();
  final Paint _paintTint = Paint()..color = const Color(0xEBFFFFFF);
  final Paint _shotFill = Paint();
  final Paint _shotStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = SplatikColors.ink;
  final Paint _particlePaint = Paint();
  final Paint _aimPaint = Paint()
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  final Paint _blobPaint = Paint();
  final Paint _floorArtPaint = Paint();
  final Map<String, TextPainter> _labelCache = {};
  static const int _maxLabelCache = 64;
  late final Paint _frameMainPaint = Paint()..color = map.frame.main;
  late final Paint _frameTrimPaint = Paint()..color = map.frame.trim;
  final Paint _frameStroke6 = Paint()
    ..color = SplatikColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6;
  final Paint _frameStroke4 = Paint()
    ..color = SplatikColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;
  final Paint _shadowPaint = Paint()..color = const Color(0x5221182E);
  final Paint _hpTrackPaint = Paint()..color = const Color(0x66000000);
  final Paint _hpFillPaint = Paint();

  bool get isReady => _ready;

  /// Live splat objects not yet compacted into [_paintPicture] (soak metrics).
  int get bakedSplatCount => _baked.length;

  /// Floater / name label TextPainter cache size (bounded by [_maxLabelCache]).
  int get labelCacheSize => _labelCache.length;

  /// Test-only: exercise label LRU eviction without a full arena draw.
  @visibleForTesting
  void debugFillLabelCache(int count) {
    for (var i = 0; i < count; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'L$i',
          style: const TextStyle(fontSize: 12, color: Color(0xFFFFFFFF)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      _rememberLabel('debug|$i', tp);
    }
  }

  /// Test-only: bake pending paint without loading sprites.
  @visibleForTesting
  void debugRebuildPaintLayer() {
    _rebuildPaint(full: _paintPicture == null);
  }

  /// Load arena painting, character portraits, and HD sprite atlases.
  /// Pass [chars] to load only roster atlases (defaults to all).
  Future<void> warm({AssetBundle? bundle, Iterable<CharId>? chars}) async {
    final b = bundle ?? rootBundle;
    final ids = (chars == null || chars.isEmpty)
        ? CharId.values
        : chars.toSet().toList();
    await Future.wait([
      _loadArena(b),
      ...ids.map((id) async {
        await loadSpriteAtlas(id, bundle: b);
        portraits[id] = await _loadUiImage(AssetPaths.characterArt(id), b);
      }),
    ]);
    _rebuildFloor();
    _rebuildPaint(full: true);
    _ready = true;
  }

  Future<void> _loadArena(AssetBundle bundle) async {
    try {
      arenaArt = await _loadUiImage(map.arenaAsset, bundle);
    } catch (_) {
      arenaArt = null;
    }
  }

  Future<ui.Image> _loadUiImage(String path, AssetBundle bundle) async {
    final data = await bundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  /// Soft cap on live splat objects once they are baked into [_paintPicture].
  static const int _bakedCompactAt = 256;

  EngineObjectPools? _recyclePools;

  /// Bind the match object pool so compacted paint can be recycled (Phase 15).
  void bindPools(EngineObjectPools pools) => _recyclePools = pools;

  /// Return baked paint splats to [pools] before disposing / rematch (Phase 15).
  void recycleBakedInto(EngineObjectPools pools) {
    for (final s in _baked) {
      pools.recyclePaintSplat(s);
    }
    _baked.clear();
    _paintPicture?.dispose();
    _paintPicture = null;
    _paintDirty = true;
    _paintBakedCount = 0;
  }

  /// Drop splat objects that are already folded into [_paintPicture].
  void _compactBakedIfNeeded() {
    final pools = _recyclePools;
    if (pools == null || _baked.length < _bakedCompactAt) return;
    if (_paintPicture == null || _paintDirty) return;
    for (final s in _baked) {
      pools.recyclePaintSplat(s);
    }
    _baked.clear();
    // Picture retains pixels; next ingest rebuilds incrementally from empty list.
    _paintBakedCount = 0;
  }

  /// Drop floater/name TextPainters under memory pressure or rematch.
  void trimLabelCache() {
    for (final tp in _labelCache.values) {
      tp.dispose();
    }
    _labelCache.clear();
  }

  void _rememberLabel(String key, TextPainter tp) {
    _labelCache[key] = tp;
    if (_labelCache.length <= _maxLabelCache) return;
    // Evict oldest insertion (Map preserves order in Dart).
    final evict = _labelCache.keys.first;
    _labelCache.remove(evict)?.dispose();
  }

  void dispose() {
    floorPicture?.dispose();
    _paintPicture?.dispose();
    arenaArt?.dispose();
    for (final img in portraits.values) {
      img.dispose();
    }
    portraits.clear();
    _baked.clear();
    _recyclePools = null;
    animTracks.clear();
    trimLabelCache();
  }

  void _rebuildFloor() {
    floorPicture?.dispose();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    _drawFloorBase(c, map);
    if (arenaArt != null) {
      _drawArenaFloor(c, arenaArt!, map, _floorArtPaint);
    }
    _drawTerrainStatic(c, map);
    floorPicture = rec.endRecording();
  }

  void ingestSplats(GameState g) {
    final pending = g.pendingSplats;
    if (pending.isEmpty) return;
    _recyclePools ??= g.pools;
    for (final s in pending) {
      _baked.add(
        g.pools.takePaintSplat()
          ..x = s.x
          ..y = s.y
          ..r = s.r
          ..color = s.color
          ..seed = s.seed,
      );
      g.pools.recyclePaintSplat(s);
    }
    pending.clear();
    _paintDirty = true;
  }

  void _rebuildPaint({bool full = false}) {
    final from = full ? 0 : _paintBakedCount;
    if (!full && from >= _baked.length && _paintPicture != null) {
      _paintDirty = false;
      return;
    }
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    // After Phase 15 compact, _paintBakedCount may be 0 while the picture
    // still holds prior paint — always layer the previous picture when not full.
    if (!full && _paintPicture != null) {
      c.drawPicture(_paintPicture!);
    }
    for (var i = from; i < _baked.length; i++) {
      _blob(c, _baked[i], _blobPaint);
    }
    _paintPicture?.dispose();
    _paintPicture = rec.endRecording();
    _paintBakedCount = _baked.length;
    _paintDirty = false;
    _compactBakedIfNeeded();
  }

  ui.Picture _ensurePaintPicture() {
    if (_paintDirty || _paintPicture == null) {
      _rebuildPaint(full: _paintPicture == null);
    }
    return _paintPicture!;
  }

  bool _inView(double x, double y, double margin, Rect viewWorld) {
    return x >= viewWorld.left - margin &&
        x <= viewWorld.right + margin &&
        y >= viewWorld.top - margin &&
        y <= viewWorld.bottom + margin;
  }

  TextPainter _labelPainter(String text, Color color) {
    final key = '$text|${color.toARGB32()}';
    final cached = _labelCache.remove(key);
    if (cached != null) {
      // Re-insert to mark as most-recently used.
      _labelCache[key] = cached;
      return cached;
    }
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 17,
          fontWeight: FontWeight.w900,
          fontFamily: 'LilitaOne',
          shadows: const [
            Shadow(
              color: SplatikColors.ink,
              offset: Offset(0, 0),
              blurRadius: 4,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _rememberLabel(key, tp);
    return tp;
  }

  void draw(
    Canvas canvas,
    GameState g,
    Camera2D cam,
    Size view, {
    DrawOpts opts = const DrawOpts(),
    double alpha = 0,
  }) {
    final vw = view.width;
    final vh = view.height;
    if (vw <= 0 || vh <= 0) return;

    ingestSplats(g);
    _floorArtPaint.filterQuality = opts.filterQuality;

    canvas.drawRect(Offset.zero & view, _edgePaint..color = map.edge);

    final shakeAmp = opts.reducedMotion ? 0.0 : g.shake;
    final sx = shakeAmp != 0 ? (g.random.nextDouble() - 0.5) * shakeAmp : 0.0;
    final sy = shakeAmp != 0 ? (g.random.nextDouble() - 0.5) * shakeAmp : 0.0;

    canvas.save();
    canvas.translate(vw / 2 + sx, vh / 2 + sy);
    canvas.scale(cam.zoom);
    canvas.translate(-cam.x, -cam.y);

    final halfW = vw / 2 / cam.zoom;
    final halfH = vh / 2 / cam.zoom;
    final viewWorld = Rect.fromLTRB(
      cam.x - halfW,
      cam.y - halfH,
      cam.x + halfW,
      cam.y + halfH,
    );
    final cull = opts.cullEntities;

    _drawFrame(canvas);

    if (floorPicture != null) {
      canvas.drawPicture(floorPicture!);
    } else {
      _drawFloorBase(canvas, map);
    }
    _drawLiveTerrain(canvas, map, g.time);

    final paintPic = _ensurePaintPicture();
    if (opts.usePaintSaveLayer) {
      // Phase 13: clip saveLayer to the visible world AABB (not full 1600×1000).
      final layer = viewWorld.intersect(const Rect.fromLTWH(0, 0, W, H));
      if (!layer.isEmpty) {
        canvas.saveLayer(layer.inflate(48), _paintTint);
        canvas.drawPicture(paintPic);
        canvas.restore();
      } else {
        canvas.drawPicture(paintPic);
      }
    } else {
      canvas.drawPicture(paintPic);
    }

    // Extrapolate entities with leftover fixed-timestep alpha (display Hz ≠ 60).
    final extrap = alpha.clamp(0.0, 1.0) * (1 / 60);

    for (final s in g.shots) {
      final sx = s.x + s.vx * extrap;
      final sy = s.y + s.vy * extrap;
      if (cull && !_inView(sx, sy, 24, viewWorld)) continue;
      canvas.drawCircle(
        Offset(sx, sy),
        7,
        _shotFill..color = parseHex(s.color),
      );
      canvas.drawCircle(Offset(sx, sy), 7, _shotStroke);
    }

    for (final lob in g.lobs) {
      final p = lobPos(lob);
      if (cull && !_inView(p.x, p.y, 40, viewWorld)) continue;
      final lift = math.sin(math.pi * (lob.t / lob.dur).clamp(0.0, 1.0)) * 48;
      canvas.drawCircle(
        Offset(p.x, p.y - lift),
        12,
        _fill..color = parseHex(lob.color),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(p.x, p.y), width: 18, height: 8),
        _fill..color = const Color(0x55000000),
      );
    }

    for (final f in g.fighters) {
      if (!f.alive && f.eliminated) continue;
      final fx = f.x + f.vx * extrap;
      final fy = f.y + f.vy * extrap;
      if (cull && !_inView(fx, fy, 120, viewWorld)) continue;
      _drawFighter(canvas, f, g, opts, drawX: fx, drawY: fy);
    }

    if (opts.aimLine) {
      final me = myFighter(g);
      if (me.alive) {
        const len = 140.0;
        final mx = me.x + me.vx * extrap;
        final my = me.y + me.vy * extrap;
        final ax = mx + math.cos(me.aim) * len;
        final ay = my + math.sin(me.aim) * len;
        canvas.drawLine(
          Offset(mx, my),
          Offset(ax, ay),
          _aimPaint..color = parseHex(me.color, alpha: 0.55),
        );
      }
    }

    for (final p in g.particles) {
      if (cull && !_inView(p.x, p.y, 16, viewWorld)) continue;
      final a = (p.life / p.max).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.size * a,
        _particlePaint..color = parseHex(p.color, alpha: a),
      );
    }

    for (final fl in g.floaters) {
      if (cull && !_inView(fl.x, fl.y, 40, viewWorld)) continue;
      final a = (fl.life / 0.9).clamp(0.0, 1.0);
      if (opts.detailedFloaters) {
        final aq = (a * 8).round().clamp(0, 8);
        final key = 'floater|${fl.text}|${fl.color}|$aq';
        var tp = _labelCache.remove(key);
        if (tp != null) {
          _labelCache[key] = tp;
        } else {
          tp = TextPainter(
            text: TextSpan(
              text: fl.text,
              style: TextStyle(
                color: parseHex(fl.color, alpha: aq / 8),
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontFamily: 'LilitaOne',
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          _rememberLabel(key, tp);
        }
        tp.paint(canvas, Offset(fl.x - tp.width / 2, fl.y - 20 - (1 - a) * 30));
      } else {
        canvas.drawCircle(
          Offset(fl.x, fl.y - 10),
          6 * a,
          _fill..color = parseHex(fl.color, alpha: a),
        );
      }
    }

    canvas.drawRect(
      const Rect.fromLTWH(0, 0, W, H),
      _stroke
        ..color = SplatikColors.ink
        ..strokeWidth = 5,
    );

    canvas.restore();
  }

  void _drawFrame(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-26, -26, W + 52, H + 52),
        const Radius.circular(34),
      ),
      _frameMainPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-26, -26, W + 52, H + 52),
        const Radius.circular(34),
      ),
      _frameStroke6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -12, W + 24, H + 24),
        const Radius.circular(22),
      ),
      _frameTrimPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -12, W + 24, H + 24),
        const Radius.circular(22),
      ),
      _frameStroke4,
    );
  }

  void _drawFighter(
    Canvas canvas,
    Fighter f,
    GameState g,
    DrawOpts opts, {
    double? drawX,
    double? drawY,
  }) {
    final t = g.time;
    final fade = fighterSpriteAlpha(f, t);
    if (fade <= 0) return;

    canvas.save();
    canvas.translate(drawX ?? f.x, (drawY ?? f.y) + kFeetOffset);

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 60, height: 20),
      _shadowPaint..color = const Color(0x5221182E).withValues(alpha: fade),
    );

    final atlas = peekSpriteAtlas(f.id);
    if (atlas != null) {
      final track = animTracks.trackFor(f, t);
      advance(track, atlas, animInputFor(f, g));
      drawAnimTrack(
        canvas,
        atlas,
        track,
        t,
        DrawFrameOpts(
          alpha: fade,
          flash: t < f.hitFlashUntil ? 0.55 : 0,
          outline: opts.highContrast ? const Color(0xFFFFFFFF) : null,
          filterQuality: opts.filterQuality,
        ),
      );
    } else {
      drawFallbackFighter(
        canvas,
        f,
        portraits[f.id],
        fade,
        flash: t < f.hitFlashUntil,
      );
    }

    if (!f.alive) {
      canvas.restore();
      return;
    }

    if (f.team != null) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 64, height: 24),
        _stroke
          ..color = f.team == Team.sun
              ? SplatikColors.gold
              : SplatikColors.ocean
          ..strokeWidth = 5,
      );
    }

    canvas.translate(0, -kFeetOffset);

    if (t < f.shieldUntil) {
      final pulse = 0.5 + 0.5 * math.sin(t * 20);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -14), width: 80, height: 104),
        _stroke
          ..color = SplatikColors.cream.withValues(alpha: pulse)
          ..strokeWidth = 3,
      );
    }

    // Name + HP
    const barW = 64.0;
    final top = -RADIUS - 58;
    final label = f.isPlayer ? 'YOU' : f.name;
    final labelX = opts.shapeMarkers ? 8.0 : 0.0;
    final tp = _labelPainter(
      label,
      f.isPlayer ? SplatikColors.gold : SplatikColors.cream,
    );
    tp.paint(canvas, Offset(labelX - tp.width / 2, top - 22));

    if (opts.shapeMarkers) {
      _drawShape(
        canvas,
        f.id,
        Offset(-tp.width / 2 - 4 + labelX, top - 12),
        7,
        parseHex(f.color),
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-barW / 2, top, barW, 11),
        const Radius.circular(5),
      ),
      _hpTrackPaint..color = SplatikColors.ink3,
    );
    final hpW = math.max(0.0, (f.hp / f.maxHp) * (barW - 4));
    if (hpW > 0) {
      final ally = f.team != null && myFighter(g).team == f.team;
      final hpColor = f.isPlayer
          ? SplatikColors.mint
          : ally
          ? SplatikColors.ocean
          : SplatikColors.danger;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-barW / 2 + 2, top + 2, hpW, 7),
          const Radius.circular(3),
        ),
        _hpFillPaint..color = hpColor,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-barW / 2, top, barW, 11),
        const Radius.circular(5),
      ),
      _stroke
        ..color = SplatikColors.ink
        ..strokeWidth = 3,
    );

    canvas.restore();
  }
}

void _drawFloorBase(Canvas c, ArenaMap map) {
  c.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..color = map.floor);
  if (map.pattern == FloorPattern.tiles) {
    const tile = 100.0;
    final alt = Paint()..color = map.floorAlt;
    for (var y = 0.0; y < H; y += tile) {
      for (var x = 0.0; x < W; x += tile) {
        if (((x + y) / tile) % 2 == 0) {
          c.drawRect(Rect.fromLTWH(x, y, tile, tile), alt);
        }
      }
    }
  }
}

void _drawArenaFloor(Canvas c, ui.Image img, ArenaMap map, Paint artPaint) {
  final iw = img.width.toDouble();
  final ih = img.height.toDouble();
  final s = math.max(W / iw, H / ih);
  final sw = W / s;
  final sh = H / s;
  c.drawImageRect(
    img,
    Rect.fromLTWH((iw - sw) / 2, (ih - sh) / 2, sw, sh),
    const Rect.fromLTWH(0, 0, W, H),
    artPaint,
  );
  // Soft vignette (approximate radial darkening at edges)
  c.drawRect(
    const Rect.fromLTWH(0, 0, W, H),
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(W / 2, H / 2),
        W * 0.62,
        const [Color(0x0021182E), Color(0x3821182E)],
        const [0.45, 1.0],
      ),
  );
}

void _drawTerrainStatic(Canvas c, ArenaMap map) {
  final layout = terrainLayouts[map.id];
  if (layout == null) return;
  for (final o in map.obstacles) {
    final fill = Paint()..color = _obstacleColor(o.kind, map);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(o.x, o.y, o.w, o.h),
      const Radius.circular(10),
    );
    c.drawRRect(rect, fill);
    c.drawRRect(
      rect,
      Paint()
        ..color = SplatikColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }
  for (final h in layout.hazards) {
    final paint = Paint()
      ..color = h.kind == HazardKind.water
          ? const Color(0x6616A6E8)
          : h.kind == HazardKind.lava
          ? const Color(0x66FF4D5E)
          : const Color(0x66A855F7);
    final pts = h.pts;
    if (pts.length < 4) continue;
    final path = Path()..moveTo(pts[0], pts[1]);
    for (var i = 2; i + 1 < pts.length; i += 2) {
      path.lineTo(pts[i], pts[i + 1]);
    }
    path.close();
    c.drawPath(path, paint);
  }
}

void _drawLiveTerrain(Canvas c, ArenaMap map, double time) {
  final layout = terrainLayouts[map.id];
  if (layout == null) return;
  for (final b in layout.bridges) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(b.x, b.y, b.w, b.h),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF8B6914),
    );
  }
}

void _drawShape(Canvas canvas, CharId id, Offset c, double s, Color color) {
  final p = Paint()..color = color;
  switch (id) {
    case CharId.mango:
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..lineTo(c.dx + s, c.dy + s)
        ..lineTo(c.dx - s, c.dy + s)
        ..close();
      canvas.drawPath(path, p);
    case CharId.tiki:
      canvas.drawCircle(c, s * 0.85, p);
    case CharId.miso:
      canvas.drawRect(
        Rect.fromCenter(center: c, width: s * 1.5, height: s * 1.5),
        p,
      );
    case CharId.ube:
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..lineTo(c.dx + s, c.dy)
        ..lineTo(c.dx, c.dy + s)
        ..lineTo(c.dx - s, c.dy)
        ..close();
      canvas.drawPath(path, p);
  }
}

void _blob(Canvas c, PaintSplat s, Paint paint) {
  final rng = math.Random(s.seed.floor());
  final color = parseHex(s.color, alpha: 0.85);
  paint.color = color;
  c.drawCircle(Offset(s.x, s.y), s.r, paint);
  for (var i = 0; i < 4; i++) {
    final a = rng.nextDouble() * math.pi * 2;
    final d = s.r * (0.4 + rng.nextDouble() * 0.7);
    c.drawCircle(
      Offset(s.x + math.cos(a) * d, s.y + math.sin(a) * d),
      s.r * (0.25 + rng.nextDouble() * 0.35),
      paint,
    );
  }
}

Color _obstacleColor(ObstacleKind kind, ArenaMap map) {
  switch (kind) {
    case ObstacleKind.stall:
      return const Color(0xFFB07A4A);
    case ObstacleKind.crate:
      return const Color(0xFFC8874E);
    case ObstacleKind.barrel:
      return const Color(0xFFA0622D);
    case ObstacleKind.palm:
      return const Color(0xFF2F8A3E);
    case ObstacleKind.planter:
      return const Color(0xFFD9603B);
    case ObstacleKind.bamboo:
      return const Color(0xFF5AA832);
    case ObstacleKind.rock:
      return const Color(0xFF7D7A86);
    case ObstacleKind.lantern:
      return const Color(0xFFFF529C);
    case ObstacleKind.crystal:
      return const Color(0xFFA855F7);
    case ObstacleKind.hut:
      return const Color(0xFFC8874E);
    case ObstacleKind.slide:
      return map.frame.trim;
    case ObstacleKind.umbrella:
      return map.frame.main;
    case ObstacleKind.pool:
      return const Color(0xFF16A6E8);
    case ObstacleKind.fence:
      return const Color(0xFFC8874E);
    case ObstacleKind.fountain:
      return const Color(0xFFE9C9A0);
    case ObstacleKind.stage:
      return const Color(0xFF5B21B6);
  }
}

double _clamp(double v, double lo, double hi) {
  if (hi < lo) return (lo + hi) / 2;
  return v.clamp(lo, hi);
}
