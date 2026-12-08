import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/sheets.dart';
import '../game/sprites/sprite_atlas.dart';
import '../services/app_services.dart';

/// HD arena sprite cycle matching web `SpritePreview.tsx`.
class SpritePreview extends StatefulWidget {
  const SpritePreview({super.key, required this.char});

  final Character char;

  @override
  State<SpritePreview> createState() => _SpritePreviewState();
}

class _SpritePreviewState extends State<SpritePreview>
    with SingleTickerProviderStateMixin {
  static const _loop = <(AnimName, double)>[
    (AnimName.idle, 1.2),
    (AnimName.run, 1.4),
    (AnimName.aim, 0.4),
    (AnimName.spray, 0.6),
    (AnimName.roll, 0.5),
    (AnimName.lob, 0.6),
    (AnimName.victory, 1.4),
  ];

  late final Ticker _ticker;
  Duration _elapsed = Duration.zero;
  SpriteAtlas? _atlas;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      if (!mounted) return;
      setState(() => _elapsed = d);
    })..start();
    _load();
  }

  Future<void> _load() async {
    final atlas = await loadSpriteAtlas(widget.char.id);
    if (!mounted) return;
    setState(() {
      _atlas = atlas;
      _loading = false;
    });
  }

  @override
  void didUpdateWidget(covariant SpritePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.char.id != widget.char.id) {
      setState(() {
        _atlas = null;
        _loading = true;
        _elapsed = Duration.zero;
      });
      _load();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.instance.settingsStore.settings;
    final still = settings.reducedMotion;
    final atlas = _atlas;

    if (_loading || atlas == null) {
      return Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: Image.asset(
              widget.char.artAsset,
              fit: BoxFit.contain,
              alignment: const Alignment(0, 0.2),
            ),
          ),
          const _GroundBar(),
        ],
      );
    }

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _PreviewPainter(
              atlas: atlas,
              elapsedSec: still ? 0 : _elapsed.inMilliseconds / 1000.0,
              loop: _loop,
              still: still,
            ),
          ),
        ),
        const _GroundBar(),
      ],
    );
  }
}

class _GroundBar extends StatelessWidget {
  const _GroundBar();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 12,
      right: 12,
      bottom: 6,
      child: Container(
        height: 5,
        decoration: BoxDecoration(
          color: SplatikColors.ink.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter({
    required this.atlas,
    required this.elapsedSec,
    required this.loop,
    required this.still,
  });

  final SpriteAtlas atlas;
  final double elapsedSec;
  final List<(AnimName, double)> loop;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final total = loop.fold<double>(0, (s, e) => s + e.$2);
    var k = still ? 0.0 : elapsedSec % total;
    var step = loop.first;
    for (final l in loop) {
      if (k < l.$2) {
        step = l;
        break;
      }
      k -= l.$2;
    }
    final range = atlas.anims[step.$1.name];
    if (range == null) return;
    final spec = animSpec[step.$1]!;
    final count = range.count;
    final n = step.$1 == AnimName.roll
        ? ((k / step.$2) * count).floor()
        : (k * spec.fps).floor();
    final frame = spec.loop ? n % count : math.min(count - 1, n);
    final scale = math.min(
      size.width / (atlas.cellW * 0.85),
      size.height / (atlas.anchorY + 12),
    );
    canvas.save();
    canvas.translate(size.width / 2 - 6 * scale, size.height - 8);
    drawAtlasFrame(
      canvas,
      atlas,
      step.$1.name,
      frame,
      DrawFrameOpts(face: 1, scale: scale),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter oldDelegate) {
    return oldDelegate.elapsedSec != elapsedSec ||
        oldDelegate.atlas != atlas ||
        oldDelegate.still != still;
  }
}
