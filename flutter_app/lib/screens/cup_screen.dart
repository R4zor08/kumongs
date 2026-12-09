import 'package:flutter/material.dart';

import '../assets/asset_paths.dart';
import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../state/splatik_session.dart' show CupRound, difficultyById;
import '../ui/ui.dart';

const int _cupRoundsTotal = 3;
const int _winsToTakeCup = 2;

class CupScreen extends StatefulWidget {
  const CupScreen({
    super.key,
    this.onPlayRound,
    this.onSetup,
    this.onNewCup,
    this.onMenu,
  });

  final VoidCallback? onPlayRound;
  final VoidCallback? onSetup;
  final VoidCallback? onNewCup;
  final VoidCallback? onMenu;

  @override
  State<CupScreen> createState() => _CupScreenState();
}

class _CupScreenState extends State<CupScreen> with ScreenMusic {
  @override
  Widget build(BuildContext context) {
    final session = AppServices.instance.session;
    final settings = AppServices.instance.settingsStore.settings;
    final me = charById(session.charId);
    final map = mapById(session.mapId);
    final mode = modeById(session.mode);
    final diff = difficultyById(session.difficulty);
    final rounds = session.cupRounds;
    final scale = DesignScale.of(context);

    final wins = <CharId, int>{};
    for (final r in rounds) {
      for (final w in r.winners) {
        wins[w] = (wins[w] ?? 0) + 1;
      }
    }

    final standings = [...characters]
      ..sort((a, b) {
        final wb = wins[b.id] ?? 0;
        final wa = wins[a.id] ?? 0;
        if (wb != wa) return wb.compareTo(wa);
        if (b.id == me.id) return 1;
        if (a.id == me.id) return -1;
        return 0;
      });

    final champion = _championOf(rounds, wins);
    final next = rounds.length + 1;

    String nameOf(CharId id) =>
        id == me.id ? settings.nickname : charById(id).name;

    final onPoint = characters
        .where((c) => (wins[c.id] ?? 0) == _winsToTakeCup - 1)
        .toList();
    final stakes = next == _cupRoundsTotal
        ? 'THE DECIDER'
        : onPoint.isNotEmpty
        ? 'MATCH POINT · ${onPoint.map((c) => nameOf(c.id)).join(', ')}'
        : "ANYONE'S CUP";

    return TropicalBackground(
      image: AssetPaths.menuBg,
      tint: const Color(0xC721182E),
      child: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: 'SPLATIK CUP',
              subtitle:
                  'Best of $_cupRoundsTotal. First to $_winsToTakeCup round wins lifts the cup.',
              onBack: widget.onMenu,
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 720;
                  final left = champion != null
                      ? _ChampionCard(
                          id: champion,
                          name: nameOf(champion),
                          isMe: champion == me.id,
                          onNewCup: widget.onNewCup,
                          onMenu: widget.onMenu,
                        )
                      : _NextRoundCard(
                          map: map,
                          mode: mode,
                          diff: diff,
                          me: me,
                          round: next,
                          stakes: stakes,
                          onPlayRound: widget.onPlayRound,
                        );

                  final right = Column(
                    children: [
                      _RoundsTrack(
                        rounds: rounds,
                        champion: champion,
                        nameOf: nameOf,
                      ),
                      SizedBox(height: scale.s(12)),
                      Expanded(
                        child: _StandingsPanel(
                          standings: standings,
                          wins: wins,
                          meId: me.id,
                          nameOf: nameOf,
                          champion: champion,
                        ),
                      ),
                      if (champion == null) ...[
                        SizedBox(height: scale.s(8)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (rounds.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ArcadeButton(
                                  tone: ArcadeTone.red,
                                  size: ArcadeButtonSize.sm,
                                  onPressed: widget.onNewCup,
                                  child: const Text('RESET CUP'),
                                ),
                              ),
                            ArcadeButton(
                              tone: ArcadeTone.purple,
                              size: ArcadeButtonSize.sm,
                              onPressed: widget.onSetup,
                              child: const Text('CHANGE RULES'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  );

                  final padding = scale.insets(left: 12, right: 12, bottom: 12);

                  if (wide) {
                    return Padding(
                      padding: padding,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 6, child: left),
                          SizedBox(width: scale.s(16)),
                          Expanded(flex: 5, child: right),
                        ],
                      ),
                    );
                  }

                  return ListView(
                    padding: padding,
                    children: [
                      SizedBox(
                        height: constraints.maxHeight * 0.45,
                        child: left,
                      ),
                      SizedBox(
                        height: constraints.maxHeight * 0.5,
                        child: right,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

CharId? _championOf(List<CupRound> rounds, Map<CharId, int> wins) {
  for (final e in wins.entries) {
    if (e.value >= _winsToTakeCup) return e.key;
  }
  if (rounds.length >= _cupRoundsTotal) {
    CharId? best;
    var bestN = -1;
    for (final e in wins.entries) {
      if (e.value > bestN) {
        bestN = e.value;
        best = e.key;
      }
    }
    return best ?? rounds.last.winners.first;
  }
  return null;
}

class _NextRoundCard extends StatelessWidget {
  const _NextRoundCard({
    required this.map,
    required this.mode,
    required this.diff,
    required this.me,
    required this.round,
    required this.stakes,
    this.onPlayRound,
  });

  final ArenaMap map;
  final ModeInfo mode;
  final DifficultyInfo diff;
  final Character me;
  final int round;
  final String stakes;
  final VoidCallback? onPlayRound;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SplatikColors.ink2,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: SplatikColors.ink, width: 4),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 7)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(map.artAsset, fit: BoxFit.cover),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: SplatikColors.gold,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SplatikColors.ink, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: SplatikColors.ink,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      'ROUND $round OF $_cupRoundsTotal',
                      style: splatikDisplay(
                        fontSize: 13,
                        color: SplatikColors.ink,
                        fontStyle: FontStyle.normal,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    color: const Color(0xCC21182E),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stakes,
                          style: splatikDisplay(
                            fontSize: 14,
                            color: SplatikColors.gold,
                            fontStyle: FontStyle.normal,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Transform(
                          alignment: Alignment.centerLeft,
                          transform: Matrix4.skewX(-0.1),
                          child: StrokeInkText(
                            map.name.toUpperCase(),
                            style: splatikDisplay(
                              fontSize: scale.isShort ? 28 : 40,
                              color: Colors.white,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: SplatikColors.ink, width: 4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 4,
                    children: [
                      _Fact(label: 'MODE', value: mode.name, color: mode.color),
                      _Fact(label: 'BOTS', value: diff.name),
                      _Fact(label: 'YOU PLAY', value: me.name, color: me.color),
                    ],
                  ),
                ),
                ArcadeButton(
                  tone: ArcadeTone.gold,
                  size: ArcadeButtonSize.lg,
                  icon: const IconPlay(size: 22),
                  onPressed: onPlayRound,
                  child: Text('PLAY ROUND $round'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChampionCard extends StatelessWidget {
  const _ChampionCard({
    required this.id,
    required this.name,
    required this.isMe,
    this.onNewCup,
    this.onMenu,
  });

  final CharId id;
  final String name;
  final bool isMe;
  final VoidCallback? onNewCup;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final c = charById(id);
    final scale = DesignScale.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.color,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: SplatikColors.ink, width: 4),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 7)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  c.artAsset,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.56),
                ),
                const Positioned(
                  right: 12,
                  top: 12,
                  child: IconTrophy(size: 72),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    color: const Color(0xC721182E),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMe ? 'YOU TAKE THE CUP' : 'CUP CHAMPION',
                          style: splatikDisplay(
                            fontSize: 14,
                            color: SplatikColors.gold,
                            fontStyle: FontStyle.normal,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Transform(
                          alignment: Alignment.centerLeft,
                          transform: Matrix4.skewX(-0.1),
                          child: StrokeInkText(
                            name.toUpperCase(),
                            style: splatikDisplay(
                              fontSize: scale.isShort ? 32 : 44,
                              color: Colors.white,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: SplatikColors.ink2,
              border: Border(
                top: BorderSide(color: SplatikColors.ink, width: 4),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ArcadeButton(
                  tone: ArcadeTone.purple,
                  onPressed: onMenu,
                  child: const Text('MENU'),
                ),
                const SizedBox(width: 10),
                ArcadeButton(
                  tone: ArcadeTone.gold,
                  size: ArcadeButtonSize.lg,
                  onPressed: onNewCup,
                  child: const Text('NEW CUP'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundsTrack extends StatelessWidget {
  const _RoundsTrack({
    required this.rounds,
    required this.champion,
    required this.nameOf,
  });

  final List<CupRound> rounds;
  final CharId? champion;
  final String Function(CharId id) nameOf;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final progress = rounds.isEmpty
        ? 0.0
        : (rounds.length.clamp(0, _cupRoundsTotal - 1) /
                  (_cupRoundsTotal - 1)) *
              0.668;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SplatikColors.ink2.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 6)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: scale.s(40),
            right: scale.s(40),
            top: scale.s(30),
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: SplatikColors.ink3,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Positioned(
            left: scale.s(40),
            top: scale.s(30),
            width: MediaQuery.sizeOf(context).width * progress * 0.35,
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: SplatikColors.gold,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Row(
            children: List.generate(_cupRoundsTotal, (i) {
              final r = i < rounds.length ? rounds[i] : null;
              final isNext = champion == null && i == rounds.length;
              final w = r != null ? charById(r.winners.first) : null;
              return Expanded(
                child: Column(
                  children: [
                    if (w != null)
                      CharacterFrame(char: w, size: scale.isShort ? 44 : 60)
                    else
                      Container(
                        width: scale.s(scale.isShort ? 44 : 60),
                        height: scale.s(scale.isShort ? 44 : 60),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isNext
                              ? SplatikColors.gold
                              : SplatikColors.ink3,
                          border: Border.all(
                            color: SplatikColors.ink,
                            width: 3,
                            style: isNext
                                ? BorderStyle.solid
                                : BorderStyle.solid,
                          ),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: splatikDisplay(
                            fontSize: 22,
                            color: isNext
                                ? SplatikColors.ink
                                : SplatikColors.cream.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      isNext ? 'UP NEXT' : 'ROUND ${i + 1}',
                      style: splatikDisplay(
                        fontSize: 11,
                        color: isNext
                            ? SplatikColors.gold
                            : SplatikColors.cream.withValues(alpha: 0.6),
                        fontStyle: FontStyle.normal,
                      ),
                    ),
                    if (r != null) ...[
                      Text(
                        r.winners.length > 1
                            ? r.label.replaceAll(' WINS!', '')
                            : nameOf(r.winners.first),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: splatikDisplay(
                          fontSize: 13,
                          color: SplatikColors.cream,
                          fontStyle: FontStyle.normal,
                        ),
                      ),
                      if (!scale.isShort)
                        Text(
                          mapById(r.mapId).name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: splatikBody(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: SplatikColors.cream.withValues(alpha: 0.55),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _StandingsPanel extends StatelessWidget {
  const _StandingsPanel({
    required this.standings,
    required this.wins,
    required this.meId,
    required this.nameOf,
    required this.champion,
  });

  final List<Character> standings;
  final Map<CharId, int> wins;
  final CharId meId;
  final String Function(CharId id) nameOf;
  final CharId? champion;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SplatikColors.ink2.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'STANDINGS',
                style: splatikDisplay(
                  fontSize: 16,
                  color: SplatikColors.cream,
                  fontStyle: FontStyle.normal,
                ),
              ),
              const Spacer(),
              Text(
                '$_winsToTakeCup WINS TAKES IT',
                style: splatikBody(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: SplatikColors.cream.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: standings.length,
              itemBuilder: (context, i) {
                final c = standings[i];
                final n = wins[c.id] ?? 0;
                final lead = n > 0 && i == 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.id == meId ? SplatikColors.ink3 : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        child: Text(
                          '${i + 1}',
                          textAlign: TextAlign.center,
                          style: splatikDisplay(
                            fontSize: 14,
                            color: SplatikColors.cream.withValues(alpha: 0.55),
                            fontStyle: FontStyle.normal,
                          ),
                        ),
                      ),
                      CharacterFrame(char: c, size: 38),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                nameOf(c.id),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: splatikDisplay(
                                  fontSize: 16,
                                  color: c.id == meId
                                      ? SplatikColors.gold
                                      : SplatikColors.cream,
                                  fontStyle: FontStyle.normal,
                                ),
                              ),
                            ),
                            if (lead) const IconCrown(size: 18),
                          ],
                        ),
                      ),
                      if (champion == null && n == _winsToTakeCup - 1)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: SplatikColors.orange,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: SplatikColors.ink,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            'ONE AWAY',
                            style: splatikDisplay(
                              fontSize: 10,
                              color: SplatikColors.ink,
                              fontStyle: FontStyle.normal,
                            ),
                          ),
                        ),
                      Row(
                        children: List.generate(_winsToTakeCup, (k) {
                          final filled = k < n;
                          return Container(
                            width: 24,
                            height: 24,
                            margin: const EdgeInsets.only(left: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled ? c.color : SplatikColors.ink3,
                              border: Border.all(
                                color: SplatikColors.ink,
                                width: 3,
                              ),
                            ),
                            child: filled
                                ? Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: SplatikColors.cream,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                : null,
                          );
                        }),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: splatikBody(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: SplatikColors.cream.withValues(alpha: 0.55),
          ),
        ),
        Text(
          value,
          style: splatikDisplay(
            fontSize: 16,
            color: color ?? SplatikColors.cream,
            fontStyle: FontStyle.normal,
          ),
        ),
      ],
    );
  }
}
