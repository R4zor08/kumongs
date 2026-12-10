import 'dart:async';

import 'package:flutter/material.dart';

import '../assets/asset_paths.dart';
import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/routing/routes.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../services/app_services.dart';
import '../state/splatik_session.dart';
import '../ui/ui.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key, this.showHelp = false});

  final bool showHelp;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  late bool _help = widget.showHelp;
  bool _audioReady = false;

  void _ensureAudio() {
    if (_audioReady) return;
    _audioReady = true;
    final audio = AppServices.instance.audio;
    unawaited(audio.unlock());
    audio.startMusic();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _ensureAudio(),
      child: ListenableBuilder(
        listenable: Listenable.merge([
          services.session,
          services.settingsStore,
        ]),
        builder: (context, _) {
          final session = services.session;
          final settings = services.settingsStore.settings;
          final char = charById(session.charId);
          final scale = DesignScale.of(context);
          final short = scale.isShort;
          final wide = scale.size.width >= 768;

          return TropicalBackground(
            image: AssetPaths.menuBg,
            // Web: linear-gradient(rgba(33,24,46,.15), rgba(33,24,46,0) 40%, rgba(33,24,46,.55))
            gradientColors: const [
              Color(0x2621182E),
              Color(0x0021182E),
              Color(0x8C21182E),
            ],
            child: SafeArea(
              child: Stack(
                children: [
                  Column(
                    children: [
                      Padding(
                        padding: scale.insets(
                          left: 12,
                          top: short ? 8 : 12,
                          right: 12,
                        ),
                        child: Row(
                          children: [
                            // Web: compact profile only on narrow non-short screens.
                            if (!wide && !short)
                              _ProfileChip(
                                nickname: settings.nickname,
                                char: char,
                                onTap: () => session.go(
                                  SplatikRoutes.characterSelect,
                                  back: SplatikRoutes.mainMenu,
                                ),
                              ),
                            const Spacer(),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                RoundButton(
                                  label: settings.muted ? 'Unmute' : 'Mute',
                                  onPressed: () =>
                                      services.settingsStore.update(
                                        (s) => s.copyWith(muted: !s.muted),
                                      ),
                                  child: IconSpeaker(
                                    size: 24,
                                    muted: settings.muted,
                                  ),
                                ),
                                SizedBox(width: scale.s(8)),
                                RoundButton(
                                  label: 'Settings',
                                  onPressed: () => session.go(
                                    SplatikRoutes.settings,
                                    back: SplatikRoutes.mainMenu,
                                  ),
                                  child: const IconGear(size: 24),
                                ),
                                SizedBox(width: scale.s(8)),
                                RoundButton(
                                  label: 'How to play',
                                  onPressed: () => setState(() => _help = true),
                                  child: const IconHelp(size: 24),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Transform.translate(
                          // Web: md:-mt-14 / short:-mt-12 pulls logo + PLAY up.
                          offset: Offset(0, wide || short ? -scale.s(short ? 48 : 56) : 0),
                          child: Padding(
                            padding: scale.insets(left: 16, right: 16),
                            child: wide || short
                                ? Row(
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.bottomLeft,
                                          child: _HeroPick(
                                            visible: true,
                                            nickname: settings.nickname,
                                            char: char,
                                            onTap: () => session.go(
                                              SplatikRoutes.characterSelect,
                                              back: SplatikRoutes.mainMenu,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Flexible(
                                        flex: 0,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (!short)
                                              const SplatikLogo(
                                                size: SplatikLogoSize.lg,
                                                tagline: true,
                                              )
                                            else
                                              const SplatikLogo(
                                                size: SplatikLogoSize.md,
                                                tagline: false,
                                              ),
                                            SizedBox(
                                              height: scale.s(short ? 24 : 48),
                                            ),
                                            GlossyPlayButton(
                                              onPressed: () => session.go(
                                                SplatikRoutes.chooseHowToPlay,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Expanded(child: SizedBox()),
                                    ],
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SplatikLogo(
                                        size: SplatikLogoSize.md,
                                        tagline: false,
                                      ),
                                      SizedBox(height: scale.s(32)),
                                      GlossyPlayButton(
                                        onPressed: () => session.go(
                                          SplatikRoutes.chooseHowToPlay,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          8,
                          0,
                          8,
                          short ? 8 : 16,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < _navTiles.length; i++) ...[
                                if (i > 0)
                                  SizedBox(width: short ? 10 : 16),
                                MenuTile(
                                  icon: _navTiles[i].$1,
                                  label: _navTiles[i].$2,
                                  face: _navTiles[i].$3,
                                  rim: _navTiles[i].$4,
                                  onPressed: () =>
                                      _onNav(session, _navTiles[i].$5),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_help)
                    _HelpOverlay(onClose: () => setState(() => _help = false)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _onNav(SplatikSession session, MainMenuNav target) {
    switch (target) {
      case MainMenuNav.characters:
        session.go(SplatikRoutes.characterSelect, back: SplatikRoutes.mainMenu);
      case MainMenuNav.maps:
        session.go(SplatikRoutes.mapSelect, back: SplatikRoutes.mainMenu);
      case MainMenuNav.multiplayer:
        session.go(SplatikRoutes.chooseHowToPlay);
      case MainMenuNav.cup:
        session
          ..setCompetition(Competition.cup)
          ..setContext(PlayContext.solo)
          ..go(SplatikRoutes.cup);
      case MainMenuNav.settings:
        session.go(SplatikRoutes.settings, back: SplatikRoutes.mainMenu);
    }
  }
}

enum MainMenuNav { characters, maps, multiplayer, cup, settings }

final List<(Widget, String, Color, Color, MainMenuNav)> _navTiles = [
  (
    const IconCrew(),
    'CHARACTERS',
    Color(0xFFFFB800),
    Color(0xFFB85A00),
    MainMenuNav.characters,
  ),
  (
    const IconMap(),
    'MAPS',
    Color(0xFF42E0B1),
    Color(0xFF0B7356),
    MainMenuNav.maps,
  ),
  (
    const IconMultiplayer(),
    'MULTIPLAYER',
    Color(0xFF00BFFF),
    Color(0xFF005391),
    MainMenuNav.multiplayer,
  ),
  (
    const IconTrophy(),
    'SPLATIK CUP',
    Color(0xFFFF529C),
    Color(0xFF8E1450),
    MainMenuNav.cup,
  ),
];

class _ProfileChip extends StatelessWidget {
  const _ProfileChip({
    required this.nickname,
    required this.char,
    required this.onTap,
  });

  final String nickname;
  final Character char;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
          decoration: BoxDecoration(
            color: SplatikColors.ink2.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: [
              BoxShadow(color: char.dark, offset: const Offset(0, -4)),
              const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CharacterFrame(char: char, size: 44),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StrokeInkText(
                      nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: splatikDisplay(fontSize: 16, color: Colors.white),
                    ),
                    Text(
                      '${char.name} · ${char.species}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: splatikBody(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: char.light,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPick extends StatelessWidget {
  const _HeroPick({
    required this.visible,
    required this.nickname,
    required this.char,
    required this.onTap,
  });

  final bool visible;
  final String nickname;
  final Character char;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return const SizedBox.shrink();
    }
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    final cardW = short ? 104.0 : (scale.size.width >= 1024 ? 214.0 : 190.0);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: SplatikColors.ink2.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SplatikColors.ink, width: 3),
              boxShadow: [
                BoxShadow(color: char.color, offset: const Offset(0, -3)),
                const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
              ],
            ),
            child: StrokeInkText(
              nickname,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: splatikDisplay(
                fontSize: short ? 12 : 18,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Transform.rotate(
            angle: -3 * 3.14159265 / 180,
            child: SizedBox(
              width: scale.s(cardW),
              child: HeroCard(char: char, sub: char.species.toUpperCase()),
            ),
          ),
          if (!short) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: SplatikColors.cream,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: SplatikColors.ink, width: 2),
                boxShadow: const [
                  BoxShadow(color: SplatikColors.ink, offset: Offset(0, 3)),
                ],
              ),
              child: Text(
                'CHANGE SPLATTER',
                style: splatikDisplay(fontSize: 12, color: SplatikColors.ink),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HelpOverlay extends StatelessWidget {
  const _HelpOverlay({required this.onClose});

  final VoidCallback onClose;

  static const _rows = <(String, String)>[
    ('WASD', 'Move'),
    ('MOUSE', 'Aim'),
    ('CLICK', 'Spray paint'),
    ('SPACE', 'Roll (dodge)'),
    ('Q / R-CLICK', 'Paint lob'),
    ('ESC', 'Pause'),
  ];

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: onClose,
        child: ColoredBox(
          color: SplatikColors.ink.withValues(alpha: 0.7),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 560,
                  maxHeight: 520,
                ),
                child: Panel(
                  tone: PanelTone.gold,
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StrokeInkText(
                          'HOW TO PLAY',
                          style: splatikDisplay(
                            fontSize: 28,
                            color: SplatikColors.gold,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Splat rivals with paint. Your paint never runs out, and each knockout is a tag that also heals you.',
                          style: splatikBody(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: SplatikColors.cream.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 16),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final twoCol = constraints.maxWidth >= 420;
                            if (!twoCol) {
                              return Column(
                                children: [
                                  for (final row in _rows)
                                    _HelpRow(keys: row.$1, action: row.$2),
                                ],
                              );
                            }
                            final mid = (_rows.length / 2).ceil();
                            final left = _rows.sublist(0, mid);
                            final right = _rows.sublist(mid);
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      for (final row in left)
                                        _HelpRow(
                                          keys: row.$1,
                                          action: row.$2,
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    children: [
                                      for (final row in right)
                                        _HelpRow(
                                          keys: row.$1,
                                          action: row.$2,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'On touch screens: left stick moves, right stick aims and sprays. Roll and Lob buttons sit beside the sticks.',
                          style: splatikBody(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: SplatikColors.cream.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ArcadeButton(
                            tone: ArcadeTone.mint,
                            onPressed: onClose,
                            child: const Text('GOT IT!'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.keys, required this.action});

  final String keys;
  final String action;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: SplatikColors.ink3, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                action,
                style: splatikBody(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: SplatikColors.cream.withValues(alpha: 0.8),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: SplatikColors.cream,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: SplatikColors.ink, width: 2),
              ),
              child: Text(
                keys,
                style: splatikDisplay(fontSize: 12, color: SplatikColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
