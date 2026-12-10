import 'package:flutter/material.dart';

import '../assets/asset_paths.dart';
import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../services/app_services.dart';
import '../state/splatik_session.dart';
import '../ui/ui.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    this.result,
    this.inCup,
    this.hasLobby,
    this.onRematch,
    this.onLobby,
    this.onMenu,
    this.onCup,
  });

  final MatchResult? result;
  final bool? inCup;
  final bool? hasLobby;
  final VoidCallback? onRematch;
  final VoidCallback? onLobby;
  final VoidCallback? onMenu;
  final VoidCallback? onCup;

  @override
  Widget build(BuildContext context) {
    final session = AppServices.instance.session;
    final settings = AppServices.instance.settingsStore.settings;
    final raw = result ?? session.result;
    final cup = inCup ?? session.competition == Competition.cup;
    final lobby =
        hasLobby ??
        (session.context == PlayContext.host ||
            session.context == PlayContext.guest);

    if (raw == null) {
      return _DeferredResults(
        inCup: cup,
        hasLobby: lobby,
        onLobby: onLobby,
        onMenu: onMenu,
        onCup: onCup,
        onRematch: onRematch,
      );
    }

    final winner = charById(raw.winnerIds.first);
    final map = mapById(raw.mapId);
    final mode = modeById(raw.mode);
    final team = raw.teams;
    final scale = DesignScale.of(context);

    String nameOf(CharId id, bool isPlayer) =>
        isPlayer ? settings.nickname : charById(id).name;

    String fmtDuration(double s) {
      final m = s.floor() ~/ 60;
      final sec = (s % 60).floor();
      return '$m:${sec.toString().padLeft(2, '0')}';
    }

    return TropicalBackground(
      image: map.artAsset,
      // Web: linear-gradient(100deg, ${winner.dark}F0, rgba(33,24,46,.9) 55%)
      gradientColors: [
        winner.dark.withValues(alpha: 0.94),
        const Color(0xE621182E),
      ],
      gradientBegin: const Alignment(-0.8, -0.4),
      gradientEnd: const Alignment(0.8, 0.6),
      particles: false,
      child: SafeArea(
        child: _ResultsWinSfx(
          playerWon: raw.playerWon,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 720;
              final padding = scale.insets(
                left: 12,
                top: 12,
                right: 12,
                bottom: 12,
              );

              final winnerSection = Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(child: Splat(color: winner.color, size: 180)),
                      const IconCrown(size: 64),
                      HeroCard(
                        char: winner,
                        sub: raw.playerWon ? 'CHAMPION' : 'WINNER',
                      ),
                      if (team != null && raw.winnerIds.length > 1)
                        Positioned(
                          right: -24,
                          bottom: -8,
                          child: CharacterFrame(
                            char: charById(raw.winnerIds[1]),
                            size: 84,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: scale.s(12)),
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.skewX(-0.1),
                    child: StrokeInkText(
                      raw.playerWon ? 'VICTORY!' : raw.winnerLabel,
                      textAlign: TextAlign.center,
                      style: splatikDisplay(
                        fontSize: scale.isShort ? 34 : 48,
                        color: raw.playerWon
                            ? SplatikColors.gold
                            : SplatikColors.cream,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  StrokeInkText(
                    raw.playerWon
                        ? raw.winnerLabel
                        : 'Shake it off and splat again.',
                    textAlign: TextAlign.center,
                    style: splatikDisplay(
                      fontSize: 18,
                      color: SplatikColors.cream,
                      fontStyle: FontStyle.normal,
                    ),
                  ),
                ],
              );

              final standingsSection = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: mode.color,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: SplatikColors.ink,
                            width: 3,
                          ),
                        ),
                        child: Text(
                          mode.name.toUpperCase(),
                          style: splatikDisplay(
                            fontSize: 14,
                            color: SplatikColors.ink,
                            fontStyle: FontStyle.normal,
                          ),
                        ),
                      ),
                      Text(
                        '${map.name} · ${fmtDuration(raw.duration)}',
                        style: splatikBody(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: SplatikColors.cream.withValues(alpha: 0.85),
                        ),
                      ),
                      if (team != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: SplatikColors.ink2,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: SplatikColors.ink,
                              width: 3,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const IconSun(size: 20),
                              Text(
                                '${team.sun}',
                                style: splatikDisplay(
                                  fontSize: 20,
                                  color: SplatikColors.gold,
                                ),
                              ),
                              Text(
                                ' – ',
                                style: splatikBody(
                                  fontSize: 12,
                                  color: SplatikColors.cream.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              Text(
                                '${team.surf}',
                                style: splatikDisplay(
                                  fontSize: 20,
                                  color: SplatikColors.ocean,
                                ),
                              ),
                              const IconWave(size: 20),
                            ],
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: scale.s(12)),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: SplatikColors.ink2.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: SplatikColors.ink, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: SplatikColors.ink,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'PLAYER',
                                    style: splatikDisplay(
                                      fontSize: 11,
                                      color: SplatikColors.cream.withValues(
                                        alpha: 0.65,
                                      ),
                                      fontStyle: FontStyle.normal,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                                Text(
                                  'TAGS',
                                  style: splatikDisplay(
                                    fontSize: 11,
                                    color: SplatikColors.cream.withValues(
                                      alpha: 0.65,
                                    ),
                                    fontStyle: FontStyle.normal,
                                  ),
                                ),
                                const SizedBox(width: 48),
                                Text(
                                  'SPLATTED',
                                  style: splatikDisplay(
                                    fontSize: 11,
                                    color: SplatikColors.cream.withValues(
                                      alpha: 0.65,
                                    ),
                                    fontStyle: FontStyle.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...raw.rows.map((r) {
                            final c = charById(r.id);
                            final acc = r.shots > 0
                                ? ((r.hits / r.shots) * 100).round()
                                : 0;
                            return Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: SplatikColors.ink,
                                    width: 3,
                                  ),
                                ),
                                color: r.isPlayer
                                    ? SplatikColors.gold.withValues(alpha: 0.14)
                                    : null,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 28,
                                    child: Text(
                                      '${r.place}',
                                      textAlign: TextAlign.center,
                                      style: splatikDisplay(
                                        fontSize: 18,
                                        color: r.place == 1
                                            ? SplatikColors.gold
                                            : SplatikColors.cream.withValues(
                                                alpha: 0.7,
                                              ),
                                      ),
                                    ),
                                  ),
                                  CharacterFrame(char: c, size: 40),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nameOf(r.id, r.isPlayer),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: splatikDisplay(
                                            fontSize: 16,
                                            color: r.isPlayer
                                                ? SplatikColors.gold
                                                : SplatikColors.cream,
                                            fontStyle: FontStyle.normal,
                                          ),
                                        ),
                                        Text(
                                          r.team == Team.sun
                                              ? 'SUN'
                                              : r.team == Team.surf
                                              ? 'SURF'
                                              : r.isPlayer
                                              ? 'You'
                                              : 'Bot',
                                          style: splatikBody(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                            color: SplatikColors.cream
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${r.tags}',
                                    style: splatikDisplay(
                                      fontSize: 22,
                                      color: SplatikColors.cream,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 48,
                                    child: Text(
                                      '$acc%',
                                      textAlign: TextAlign.right,
                                      style: splatikDisplay(
                                        fontSize: 16,
                                        color: SplatikColors.cream.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 32,
                                    child: Text(
                                      '${r.kos}',
                                      textAlign: TextAlign.right,
                                      style: splatikDisplay(
                                        fontSize: 16,
                                        color: SplatikColors.cream.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: scale.s(8)),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ArcadeButton(
                        tone: ArcadeTone.purple,
                        onPressed: onMenu,
                        child: const Text('MENU'),
                      ),
                      if (cup)
                        ArcadeButton(
                          tone: ArcadeTone.gold,
                          size: ArcadeButtonSize.lg,
                          icon: const IconTrophy(size: 26),
                          onPressed: onCup,
                          child: const Text('CUP STANDINGS'),
                        )
                      else ...[
                        ArcadeButton(
                          tone: ArcadeTone.blue,
                          onPressed: onLobby,
                          child: Text(lobby ? 'LOBBY' : 'CHANGE SETUP'),
                        ),
                        ArcadeButton(
                          tone: ArcadeTone.gold,
                          size: ArcadeButtonSize.lg,
                          onPressed: onRematch,
                          child: const Text('REMATCH'),
                        ),
                      ],
                    ],
                  ),
                ],
              );

              if (wide) {
                return Padding(
                  padding: padding,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 5, child: winnerSection),
                      SizedBox(width: scale.s(24)),
                      Expanded(flex: 7, child: standingsSection),
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                padding: padding,
                child: Column(
                  children: [
                    SizedBox(
                      height: constraints.maxHeight * 0.42,
                      child: winnerSection,
                    ),
                    SizedBox(
                      height: constraints.maxHeight * 0.48,
                      child: standingsSection,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Plays web `sfx.win()` once when the local player won.
class _ResultsWinSfx extends StatefulWidget {
  const _ResultsWinSfx({required this.playerWon, required this.child});

  final bool playerWon;
  final Widget child;

  @override
  State<_ResultsWinSfx> createState() => _ResultsWinSfxState();
}

class _ResultsWinSfxState extends State<_ResultsWinSfx> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final audio = AppServices.instance.audio;
      // Gameplay stops BGM; restore menu loop on results.
      audio.startMusic();
      if (widget.playerWon) {
        audio.win();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _DeferredResults extends StatelessWidget {
  const _DeferredResults({
    required this.inCup,
    required this.hasLobby,
    this.onRematch,
    this.onLobby,
    this.onMenu,
    this.onCup,
  });

  final bool inCup;
  final bool hasLobby;
  final VoidCallback? onRematch;
  final VoidCallback? onLobby;
  final VoidCallback? onMenu;
  final VoidCallback? onCup;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return TropicalBackground(
      image: AssetPaths.menuBg,
      tint: const Color(0xC721182E),
      particles: false,
      child: SafeArea(
        child: Padding(
          padding: scale.insets(left: 24, top: 24, right: 24, bottom: 24),
          child: Column(
            children: [
              ScreenHeader(
                title: 'MATCH RESULTS',
                subtitle: 'Scores appear after a real match finishes.',
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Panel(
                      tone: PanelTone.gold,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const IconTrophy(size: 56),
                          const SizedBox(height: 16),
                          StrokeInkText(
                            'NO RESULT YET',
                            textAlign: TextAlign.center,
                            style: splatikDisplay(
                              fontSize: 32,
                              color: SplatikColors.gold,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Finish a match to see rankings, tags, and rematch options here.',
                            textAlign: TextAlign.center,
                            style: splatikBody(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: SplatikColors.cream.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  ArcadeButton(
                    tone: ArcadeTone.purple,
                    onPressed: onMenu,
                    child: const Text('MENU'),
                  ),
                  if (inCup)
                    ArcadeButton(
                      tone: ArcadeTone.gold,
                      size: ArcadeButtonSize.lg,
                      icon: const IconTrophy(size: 26),
                      onPressed: onCup,
                      child: const Text('CUP STANDINGS'),
                    )
                  else ...[
                    ArcadeButton(
                      tone: ArcadeTone.blue,
                      onPressed: onLobby,
                      child: Text(hasLobby ? 'LOBBY' : 'CHANGE SETUP'),
                    ),
                    ArcadeButton(
                      tone: ArcadeTone.gold,
                      size: ArcadeButtonSize.lg,
                      onPressed: onRematch,
                      child: const Text('REMATCH'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
