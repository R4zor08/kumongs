import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../assets/asset_paths.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../data/sheets.dart';
import '../services/app_services.dart';
import '../ui/ui.dart';

/// Phase 2 validation surface: original design tokens + bundled assets offline.
class DesignGalleryScreen extends StatelessWidget {
  const DesignGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final assets = AppServices.instance.assets;
    return TropicalBackground(
      image: AssetPaths.menuBg,
      tint: const Color(0xA621182E),
      particles: true,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'DESIGN SYSTEM',
              subtitle:
                  'Assets ${assets.cachedCount} cached · missing ${assets.missing.length}',
              onBack: () => context.pop(),
              right: ArcadeButton(
                tone: ArcadeTone.blue,
                size: ArcadeButtonSize.sm,
                onPressed: () => context.pop(),
                child: const Text('DONE'),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const Center(child: SplatikLogo(size: SplatikLogoSize.lg)),
                  const SizedBox(height: 20),
                  const _SectionTitle('Buttons'),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final tone in ArcadeTone.values)
                        ArcadeButton(
                          tone: tone,
                          onPressed: () {},
                          child: Text(tone.name.toUpperCase()),
                        ),
                      RoundButton(
                        label: 'Mute',
                        onPressed: () {},
                        child: const IconSpeaker(size: 22),
                      ),
                      const GlossyPlayButton(),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _SectionTitle('Nav'),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: const [
                      CircleNavButton(
                        label: 'CREW',
                        icon: IconCrew(size: 36),
                      ),
                      CircleNavButton(
                        label: 'MAPS',
                        icon: IconMap(size: 36),
                        accent: SplatikColors.mint,
                      ),
                      CircleNavButton(
                        label: 'PARTY',
                        icon: IconMultiplayer(size: 36),
                        accent: SplatikColors.pink,
                      ),
                      CircleNavButton(
                        label: 'CUP',
                        icon: IconTrophy(size: 36),
                        accent: SplatikColors.gold,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _SectionTitle('Characters'),
                  SizedBox(
                    height: 220,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final c in characters)
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: SizedBox(
                              width: 140,
                              child: HeroCard(char: c, sub: c.species),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final c in characters)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: CharacterFrame(char: c, size: 72),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _SectionTitle('Maps (preview art)'),
                  SizedBox(
                    height: 110,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final m in maps)
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                m.artAsset,
                                width: 160,
                                height: 100,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: 160,
                                  height: 100,
                                  color: SplatikColors.danger,
                                  alignment: Alignment.center,
                                  child: Text(
                                    'MISSING\n${m.id.wire}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _SectionTitle('Sprite sheets (idle frame 0)'),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final id in CharId.values)
                        _SheetFramePreview(charId: id),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StrokeInkText(
                            'Typography',
                            style: splatikDisplay(
                              fontSize: 28,
                              color: SplatikColors.gold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Body · Nunito ExtraBold — Splash. Roll. Rule.',
                            style: splatikBody(fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Catalog images: ${AssetPaths.allImages.length} · '
                            'sheet frames mango idle: '
                            '${sheetsFor(CharId.mango).anims[AnimName.idle]!.length}',
                            style: splatikBody(
                              fontSize: 12,
                              color: SplatikColors.cream.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: StrokeInkText(
        text,
        style: splatikDisplay(fontSize: 22, color: SplatikColors.cream),
      ),
    );
  }
}

class _SheetFramePreview extends StatelessWidget {
  const _SheetFramePreview({required this.charId});
  final CharId charId;

  @override
  Widget build(BuildContext context) {
    final sheet = sheetsFor(charId);
    final frame = sheet.anims[AnimName.idle]!.first;
    final source = sheet.sources[frame.source];
    return Column(
      children: [
        Container(
          width: 120,
          height: 96,
          decoration: BoxDecoration(
            color: SplatikColors.ink3,
            border: Border.all(color: SplatikColors.ink, width: 3),
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            source.assetPath,
            fit: BoxFit.cover,
            alignment: Alignment.topLeft,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: SplatikColors.danger,
              child: Center(child: Text('!')),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${charId.name.toUpperCase()} · ${frame.w}×${frame.h} @${frame.x},${frame.y}',
          style: splatikDisplay(fontSize: 11, color: SplatikColors.gold),
        ),
      ],
    );
  }
}

