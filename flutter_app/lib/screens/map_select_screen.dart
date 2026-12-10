import 'package:flutter/material.dart';

import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../data/terrain_rules.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../ui/ui.dart';

class MapSelectScreen extends StatefulWidget {
  const MapSelectScreen({super.key});

  @override
  State<MapSelectScreen> createState() => _MapSelectScreenState();
}

class _MapSelectScreenState extends State<MapSelectScreen> with ScreenMusic {
  MapId? _picked;

  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    return ListenableBuilder(
      listenable: services.session,
      builder: (context, _) {
        final session = services.session;
        final picked = _picked ?? session.mapId;
        final map = mapById(picked);
        final scale = DesignScale.of(context);
        // Keep featured + grid side-by-side on short landscape phones.
        final wide =
            scale.contentWidth >= 768 ||
            (scale.isLandscape && scale.contentWidth >= 640);

        return TropicalBackground(
          image: map.artAsset,
          tint: const Color(0xD121182E),
          particles: false,
          child: SafeArea(
            child: Column(
              children: [
                ScreenHeader(
                  title: 'MAPS',
                  subtitle: 'Ten arenas across the islands. What you see is where you play.',
                  onBack: () => session.go(session.returnTo),
                ),
                Expanded(
                  child: Padding(
                    padding: scale.insets(
                      left: 12,
                      top: 8,
                      right: 12,
                      bottom: 12,
                    ),
                    child: wide
                        ? Row(
                            children: [
                              Expanded(flex: 7, child: _FeaturedMap(map: map)),
                              SizedBox(width: scale.s(16)),
                              Expanded(
                                flex: 5,
                                child: _MapGrid(
                                  picked: picked,
                                  onPick: (id) => setState(() => _picked = id),
                                  onConfirm: () {
                                    session.setMap(picked);
                                    session.go(session.returnTo);
                                  },
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              SizedBox(
                                height: scale.s(220),
                                child: _FeaturedMap(map: map),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _MapGrid(
                                  picked: picked,
                                  onPick: (id) => setState(() => _picked = id),
                                  onConfirm: () {
                                    session.setMap(picked);
                                    session.go(session.returnTo);
                                  },
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FeaturedMap extends StatelessWidget {
  const _FeaturedMap({required this.map});

  final ArenaMap map;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: map.frame.main,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: SplatikColors.ink, width: 4),
        boxShadow: [
          BoxShadow(color: map.frame.trim, spreadRadius: 2),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            offset: const Offset(0, -6),
          ),
          const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 7)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(map.artAsset, fit: BoxFit.cover, gaplessPlayback: true),
            Positioned(
              right: 12,
              top: 12,
              width: scale.size.width * 0.2,
              child: Transform.rotate(
                angle: 2 * 3.14159265 / 180,
                child: Column(
                  children: [
                    ArenaPreview(map: map),
                    Transform.translate(
                      offset: const Offset(0, -12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: SplatikColors.cream,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: SplatikColors.ink,
                            width: 3,
                          ),
                        ),
                        child: Text(
                          'ARENA LAYOUT',
                          style: splatikDisplay(
                            fontSize: 11,
                            color: SplatikColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xF021182E)],
                    stops: [0, 0.55],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Transform(
                      transform: Matrix4.skewX(-0.1),
                      alignment: Alignment.centerLeft,
                      child: StrokeInkText(
                        map.name.toUpperCase(),
                        style: splatikDisplay(
                          fontSize: scale.isShort ? 24 : 36,
                          color: Colors.white,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      map.description,
                      maxLines: scale.isShort ? 1 : 3,
                      overflow: TextOverflow.ellipsis,
                      style: splatikBody(
                        fontSize: scale.isShort ? 12 : 14,
                        fontWeight: FontWeight.w800,
                        color: SplatikColors.cream,
                      ),
                    ),
                    if (!scale.isShort) ...[
                      const SizedBox(height: 4),
                      Text(
                        terrainRule(map.id),
                        style: splatikBody(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: map.frame.trim,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final l in map.landmarks)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: map.frame.trim,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: SplatikColors.ink,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              l,
                              style: splatikDisplay(
                                fontSize: 11,
                                color: SplatikColors.ink,
                              ),
                            ),
                          ),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: SplatikColors.ink,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final c in map.palette)
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: ColoredBox(color: c),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapGrid extends StatelessWidget {
  const _MapGrid({
    required this.picked,
    required this.onPick,
    required this.onConfirm,
  });

  final MapId picked;
  final ValueChanged<MapId> onPick;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(6),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 1024 ? 3 : 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: maps.length,
            itemBuilder: (context, index) {
              final m = maps[index];
              final on = m.id == picked;
              return Material(
                color: m.frame.main,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () => onPick(m.id),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SplatikColors.ink, width: 3),
                      boxShadow: on
                          ? [
                              BoxShadow(color: m.frame.trim, spreadRadius: 1),
                              const BoxShadow(
                                color: Color(0xFFFFF1D6),
                                spreadRadius: 3,
                              ),
                              BoxShadow(color: m.frame.main, spreadRadius: 2),
                              const BoxShadow(
                                color: SplatikColors.ink,
                                offset: Offset(0, 5),
                              ),
                            ]
                          : [
                              BoxShadow(color: m.frame.trim, spreadRadius: 1),
                              const BoxShadow(
                                color: SplatikColors.ink,
                                offset: Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: ColorFiltered(
                                  colorFilter: on
                                      ? const ColorFilter.mode(
                                          Colors.transparent,
                                          BlendMode.multiply,
                                        )
                                      : const ColorFilter.matrix([
                                          0.75,
                                          0,
                                          0,
                                          0,
                                          0,
                                          0,
                                          0.75,
                                          0,
                                          0,
                                          0,
                                          0,
                                          0,
                                          0.7,
                                          0,
                                          0,
                                          0,
                                          0,
                                          0,
                                          1,
                                          0,
                                        ]),
                                  child: Image.asset(
                                    m.artAsset,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              if (on)
                                const Positioned(
                                  right: 4,
                                  top: 4,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: SplatikColors.cream,
                                      shape: BoxShape.circle,
                                      border: Border.fromBorderSide(
                                        BorderSide(
                                          color: SplatikColors.ink,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.all(2),
                                      child: IconCheck(size: 16),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(4),
                          child: StrokeInkText(
                            m.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: splatikDisplay(
                              fontSize: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        ArcadeButton(
          tone: ArcadeTone.gold,
          size: ArcadeButtonSize.lg,
          fullWidth: true,
          onPressed: onConfirm,
          child: const Text('PLAY HERE'),
        ),
      ],
    );
  }
}
