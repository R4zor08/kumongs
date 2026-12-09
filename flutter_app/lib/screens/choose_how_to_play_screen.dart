import 'package:flutter/material.dart';

import '../assets/asset_paths.dart';
import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/routing/routes.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../state/splatik_session.dart';
import '../ui/ui.dart';

class ChooseHowToPlayScreen extends StatefulWidget {
  const ChooseHowToPlayScreen({super.key});

  @override
  State<ChooseHowToPlayScreen> createState() => _ChooseHowToPlayScreenState();
}

class _ChooseHowToPlayScreenState extends State<ChooseHowToPlayScreen>
    with ScreenMusic {
  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    return ListenableBuilder(
      listenable: services.session,
      builder: (context, _) {
        final session = services.session;
        final char = charById(session.charId);
        final map = mapById(session.mapId);
        final mode = modeById(session.mode);
        final tiki = charById(CharId.tiki);
        final scale = DesignScale.of(context);
        final wide = scale.size.width >= 768;

        return TropicalBackground(
          image: AssetPaths.menuBg,
          tint: const Color(0x9E21182E),
          particles: false,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  title: 'CHOOSE HOW TO PLAY',
                  subtitle: 'Jump in against bots, or splat with friends on the same Wi‑Fi.',
                  onBack: () => session.go(SplatikRoutes.mainMenu),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: scale.insets(
                      left: 12,
                      top: 12,
                      right: 12,
                      bottom: 16,
                    ),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 13,
                                child: _SoloSection(
                                  char: char,
                                  map: map,
                                  mode: mode,
                                  onQuickStart: () {
                                    session
                                      ..setContext(PlayContext.solo)
                                      ..setCompetition(Competition.single)
                                      ..playMatch();
                                  },
                                  onSetup: () {
                                    session
                                      ..setContext(PlayContext.solo)
                                      ..go(SplatikRoutes.matchSetup);
                                  },
                                ),
                              ),
                              SizedBox(width: scale.s(16)),
                              Expanded(
                                flex: 10,
                                child: _FriendsColumn(
                                  tiki: tiki,
                                  onHost: () {
                                    session
                                      ..setContext(PlayContext.host)
                                      ..setCompetition(Competition.single)
                                      ..go(SplatikRoutes.matchSetup);
                                  },
                                  onJoin: () => session.go(SplatikRoutes.join),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _SoloSection(
                                char: char,
                                map: map,
                                mode: mode,
                                onQuickStart: () {
                                  session
                                    ..setContext(PlayContext.solo)
                                    ..setCompetition(Competition.single)
                                    ..playMatch();
                                },
                                onSetup: () {
                                  session
                                    ..setContext(PlayContext.solo)
                                    ..go(SplatikRoutes.matchSetup);
                                },
                              ),
                              SizedBox(height: scale.s(16)),
                              _FriendsColumn(
                                tiki: tiki,
                                onHost: () {
                                  session
                                    ..setContext(PlayContext.host)
                                    ..setCompetition(Competition.single)
                                    ..go(SplatikRoutes.matchSetup);
                                },
                                onJoin: () => session.go(SplatikRoutes.join),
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

class _SoloSection extends StatelessWidget {
  const _SoloSection({
    required this.char,
    required this.map,
    required this.mode,
    required this.onQuickStart,
    required this.onSetup,
  });

  final Character char;
  final ArenaMap map;
  final ModeInfo mode;
  final VoidCallback onQuickStart;
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFFF9A1F),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: SplatikColors.ink, width: 4),
        boxShadow: const [
          BoxShadow(color: Color(0xFFB54E00), offset: Offset(0, -7)),
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 7)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: short ? 100 : 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(map.artAsset, fit: BoxFit.cover),
                  ColoredBox(color: const Color(0x33FF7900)),
                  const Positioned(
                    left: -20,
                    bottom: 12,
                    child: Splat(color: Color(0xFFFFB800), size: 112),
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: FractionallySizedBox(
                      heightFactor: 0.94,
                      widthFactor: 0.42,
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: SplatikColors.ink, width: 3),
                            left: BorderSide(
                              color: SplatikColors.ink,
                              width: 3,
                            ),
                            right: BorderSide(
                              color: SplatikColors.ink,
                              width: 3,
                            ),
                          ),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(80),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(77),
                          ),
                          child: Image.asset(
                            char.artAsset,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Chip(bg: mode.color, label: mode.name.toUpperCase()),
                        const SizedBox(height: 6),
                        _Chip(
                          bg: const Color(0xFFFFF1D6),
                          label: map.name.toUpperCase(),
                        ),
                        const SizedBox(height: 6),
                        const _Chip(bg: Color(0xFFFFF1D6), label: 'VS 3 BOTS'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
            child: Transform(
              transform: Matrix4.skewX(-0.1),
              alignment: Alignment.centerLeft,
              child: StrokeInkText(
                'SOLO MATCH',
                style: splatikDisplay(
                  fontSize: short ? 24 : 36,
                  color: Colors.white,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Text(
              'Quick Start drops you in as ${char.name} right now. Setup lets you pick the mode, map and bot difficulty.',
              style: splatikBody(
                fontSize: short ? 12 : 14,
                fontWeight: FontWeight.w900,
                color: SplatikColors.ink,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Row(
              children: [
                Expanded(
                  flex: 14,
                  child: ArcadeButton(
                    tone: ArcadeTone.gold,
                    size: ArcadeButtonSize.lg,
                    fullWidth: true,
                    onPressed: onQuickStart,
                    child: const Text('QUICK START'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ArcadeButton(
                    tone: ArcadeTone.purple,
                    size: ArcadeButtonSize.lg,
                    fullWidth: true,
                    onPressed: onSetup,
                    child: const Text('SETUP'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendsColumn extends StatelessWidget {
  const _FriendsColumn({
    required this.tiki,
    required this.onHost,
    required this.onJoin,
  });

  final Character tiki;
  final VoidCallback onHost;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: scale.s(scale.isShort ? 28 : 36),
              height: scale.s(scale.isShort ? 28 : 36),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SplatikColors.cream,
                border: Border.all(color: SplatikColors.ink, width: 3),
                boxShadow: const [
                  BoxShadow(color: SplatikColors.ink, offset: Offset(0, 3)),
                ],
              ),
              child: const Center(child: IconMultiplayer(size: 22)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Transform(
                    transform: Matrix4.skewX(-0.1),
                    alignment: Alignment.centerLeft,
                    child: StrokeInkText(
                      'WITH FRIENDS',
                      style: splatikDisplay(
                        fontSize: scale.isShort ? 18 : 24,
                        color: Colors.white,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  if (!scale.isShort)
                    Text(
                      'Same Wi‑Fi or phone hotspot · up to 4 players',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: splatikBody(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: SplatikColors.cream.withValues(alpha: 0.85),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: scale.s(12)),
        _LanCard(
          color: const Color(0xFF42E0B1),
          rim: const Color(0xFF0B7356),
          title: 'HOST A ROOM',
          desc: 'Get a code and QR to share. Empty slots fill with bots.',
          action: ArcadeButton(
            tone: ArcadeTone.mint,
            fullWidth: true,
            onPressed: onHost,
            child: const Text('CREATE ROOM'),
          ),
          art: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF1BB88A)),
              CustomPaint(painter: _DotGridPainter()),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          for (final c in characters.take(2))
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: CharacterFrame(char: c, size: 48),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          for (final c in characters.skip(2).take(2))
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: CharacterFrame(char: c, size: 48),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: scale.s(12)),
        _LanCard(
          color: const Color(0xFF00BFFF),
          rim: const Color(0xFF005391),
          title: 'JOIN A ROOM',
          desc: 'Type the 5-letter code from the host, or scan their QR.',
          action: ArcadeButton(
            tone: ArcadeTone.blue,
            fullWidth: true,
            onPressed: onJoin,
            child: const Text('ENTER CODE'),
          ),
          art: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                tiki.artAsset,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.25),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: ColoredBox(
                  color: SplatikColors.ink.withValues(alpha: 0.8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        5,
                        (_) => Container(
                          width: 14,
                          height: 16,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: SplatikColors.cream,
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: Text(
                            '?',
                            style: splatikDisplay(
                              fontSize: 10,
                              color: SplatikColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LanCard extends StatelessWidget {
  const _LanCard({
    required this.color,
    required this.rim,
    required this.title,
    required this.desc,
    required this.action,
    required this.art,
  });

  final Color color;
  final Color rim;
  final String title;
  final String desc;
  final Widget action;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplatikColors.ink, width: 4),
        boxShadow: [
          BoxShadow(color: rim, offset: const Offset(0, -6)),
          const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 6)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: scale.s(scale.isShort ? 96 : 140),
            height: scale.s(scale.isShort ? 96 : 140),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: SplatikColors.ink, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: art,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform(
                  transform: Matrix4.skewX(-0.1),
                  alignment: Alignment.centerLeft,
                  child: StrokeInkText(
                    title,
                    style: splatikDisplay(
                      fontSize: scale.isShort ? 18 : 26,
                      color: Colors.white,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                if (!scale.isShort)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      desc,
                      style: splatikBody(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: SplatikColors.ink,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                action,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.bg, required this.label});

  final Color bg;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 3)),
        ],
      ),
      child: Text(
        label,
        style: splatikDisplay(fontSize: 12, color: SplatikColors.ink),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0B7356);
    const step = 16.0;
    for (var x = 0.0; x < size.width; x += step) {
      for (var y = 0.0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
