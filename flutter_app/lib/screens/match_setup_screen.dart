import 'package:flutter/material.dart';

import '../assets/asset_paths.dart';
import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/routing/routes.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../networking/room_types.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../state/splatik_session.dart';
import '../ui/ui.dart';

class MatchSetupScreen extends StatefulWidget {
  const MatchSetupScreen({super.key});

  @override
  State<MatchSetupScreen> createState() => _MatchSetupScreenState();
}

class _MatchSetupScreenState extends State<MatchSetupScreen> with ScreenMusic {
  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    return ListenableBuilder(
      listenable: services.session,
      builder: (context, _) {
        final session = services.session;
        final host = session.context == PlayContext.host;
        final char = charById(session.charId);
        final map = mapById(session.mapId);
        final modeInfo = modeById(session.mode);
        final diff = difficulties.firstWhere((d) => d.id == session.difficulty);
        final startLabel = host
            ? 'TO LOBBY'
            : session.competition == Competition.cup
            ? 'START CUP'
            : 'START MATCH';
        final scale = DesignScale.of(context);
        // Prefer side-by-side on landscape phones so ROOM SETUP is not clipped.
        final wide =
            scale.contentWidth >= 900 ||
            (scale.isLandscape && scale.contentWidth >= 700);

        return TropicalBackground(
          image: AssetPaths.menuBg,
          tint: const Color(0xB821182E),
          particles: false,
          child: SafeArea(
            child: Column(
              children: [
                ScreenHeader(
                  title: host ? 'ROOM SETUP' : 'MATCH SETUP',
                  subtitle: scale.isShort
                      ? null
                      : host
                      ? 'Pick the rules your crew will play by.'
                      : 'You vs three bots. Set the rules, then splat.',
                  onBack: () {
                    if (host && session.returnTo == SplatikRoutes.lobby) {
                      session.go(SplatikRoutes.lobby);
                    } else {
                      session.go(SplatikRoutes.chooseHowToPlay);
                    }
                  },
                ),
                Expanded(
                  child: Padding(
                    padding: scale.insets(
                      left: 12,
                      top: scale.isShort ? 4 : 12,
                      right: 12,
                      bottom: 12,
                    ),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: scale.isShort ? 4 : 5,
                                child: SingleChildScrollView(
                                  child: _MatchupPanel(
                                    char: char,
                                    map: map,
                                    session: session,
                                  ),
                                ),
                              ),
                              SizedBox(width: scale.s(12)),
                              Expanded(
                                flex: scale.isShort ? 6 : 7,
                                child: SingleChildScrollView(
                                  child: _RulesPanel(
                                    session: session,
                                    modeInfo: modeInfo,
                                    host: host,
                                    startLabel: startLabel,
                                    mapName: map.name,
                                    diffName: diff.name,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : SingleChildScrollView(
                            child: Column(
                              children: [
                                _MatchupPanel(
                                  char: char,
                                  map: map,
                                  session: session,
                                ),
                                const SizedBox(height: 16),
                                _RulesPanel(
                                  session: session,
                                  modeInfo: modeInfo,
                                  host: host,
                                  startLabel: startLabel,
                                  mapName: map.name,
                                  diffName: diff.name,
                                ),
                              ],
                            ),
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

class _MatchupPanel extends StatelessWidget {
  const _MatchupPanel({
    required this.char,
    required this.map,
    required this.session,
  });

  final Character char;
  final ArenaMap map;
  final SplatikSession session;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Container(
      height: scale.isShort ? 260 : 320,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: SplatikColors.ink, width: 4),
        boxShadow: [
          BoxShadow(color: map.frame.main, spreadRadius: 3),
          BoxShadow(color: map.frame.trim, spreadRadius: 1),
          const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 7)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.all(9),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(map.artAsset, fit: BoxFit.cover),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(9),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xD921182E)],
                    stops: [0.3, 1],
                  ),
                ),
              ),
            ),
            if (!scale.isShort)
              Positioned(
                left: 16,
                top: 16,
                width: 160,
                child: ArenaPreview(map: map, rotation: -2),
              ),
            Positioned(
              right: 12,
              top: 12,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => session.go(
                    SplatikRoutes.mapSelect,
                    back: SplatikRoutes.matchSetup,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                    decoration: BoxDecoration(
                      color: SplatikColors.ink2.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SplatikColors.ink, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: map.frame.main,
                          offset: const Offset(0, -3),
                        ),
                        const BoxShadow(
                          color: SplatikColors.ink,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'CHANGE MAP',
                          style: splatikDisplay(
                            fontSize: 14,
                            color: SplatikColors.cream,
                          ),
                        ),
                        const IconChevron(size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => session.go(
                      SplatikRoutes.characterSelect,
                      back: SplatikRoutes.matchSetup,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        CharacterFrame(
                          char: char,
                          size: scale.isShort ? 76 : 112,
                        ),
                        Positioned(
                          bottom: -8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: SplatikColors.cream,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: SplatikColors.ink,
                                width: 3,
                              ),
                            ),
                            child: Text(
                              'SWAP',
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StrokeInkText(
                          char.name,
                          style: splatikDisplay(
                            fontSize: scale.isShort ? 24 : 32,
                            color: Colors.white,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        Text(
                          char.species.toUpperCase(),
                          style: splatikBody(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: char.light,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          map.name,
                          style: splatikDisplay(
                            fontSize: scale.isShort ? 16 : 18,
                            color: SplatikColors.gold,
                          ),
                        ),
                        if (!scale.isShort)
                          Text(
                            map.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: splatikBody(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: SplatikColors.cream.withValues(
                                alpha: 0.85,
                              ),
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
    );
  }
}

class _RulesPanel extends StatelessWidget {
  const _RulesPanel({
    required this.session,
    required this.modeInfo,
    required this.host,
    required this.startLabel,
    required this.mapName,
    required this.diffName,
  });

  final SplatikSession session;
  final ModeInfo modeInfo;
  final bool host;
  final String startLabel;
  final String mapName;
  final String diffName;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SetupGroup(
          label: 'Mode',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final gap = 10.0;
                  final cols = constraints.maxWidth >= 640
                      ? 4
                      : constraints.maxWidth >= 420
                      ? 2
                      : 1;
                  final tileW =
                      (constraints.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final m in modes)
                        SizedBox(
                          width: tileW,
                          child: _ModeTile(
                            mode: m,
                            selected: m.id == session.mode,
                            onTap: () => session.setMode(m.id),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${modeInfo.name}: ',
                      style: splatikDisplay(
                        fontSize: 14,
                        color: modeInfo.color,
                      ),
                    ),
                    TextSpan(
                      text: modeInfo.rule,
                      style: splatikBody(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: SplatikColors.cream,
                      ),
                    ),
                    if (session.mode == ModeId.duoDash)
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(width: 8),
                            IconSun(size: 18),
                            IconWave(size: 18),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SetupGroup(
          label: 'Bot skill',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final gap = 10.0;
              final cols = constraints.maxWidth >= 720
                  ? 4
                  : constraints.maxWidth >= 480
                  ? 2
                  : 1;
              final tileW =
                  (constraints.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final d in difficulties)
                    SizedBox(
                      width: tileW,
                      child: _DifficultyTile(
                        info: d,
                        selected: d.id == session.difficulty,
                        onTap: () => session.setDifficulty(d.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (!host) ...[
          const SizedBox(height: 16),
          _SetupGroup(
            label: 'Format',
            child: Row(
              children: [
                Expanded(
                  child: _FormatTile(
                    title: 'SINGLE MATCH',
                    sub: 'One match, one winner',
                    selected: session.competition == Competition.single,
                    onTap: () => session.setCompetition(Competition.single),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FormatTile(
                    title: 'SPLATIK CUP',
                    sub: 'Best of three rounds',
                    icon: const IconTrophy(size: 26),
                    selected: session.competition == Competition.cup,
                    onTap: () => session.setCompetition(Competition.cup),
                  ),
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: scale.s(16)),
        Row(
          children: [
            if (!scale.isShort)
              Expanded(
                child: Text(
                  '${modeInfo.name} · $mapName · $diffName bots',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: splatikBody(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: SplatikColors.cream.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ArcadeButton(
              tone: ArcadeTone.gold,
              size: ArcadeButtonSize.lg,
              onPressed: () => _onStart(session, host),
              child: Text(startLabel),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _onStart(SplatikSession session, bool host) async {
    if (host) {
      final services = AppServices.instance;
      final settings = services.settingsStore.settings;
      await services.room.hostRoom(
        name: settings.nickname,
        charId: session.charId,
        roomRules: RoomRules(
          mapId: session.mapId,
          mode: session.mode,
          difficulty: session.difficulty,
          botsFill: session.botsFill,
        ),
      );
      session.go(SplatikRoutes.lobby);
      return;
    }
    if (session.competition == Competition.cup) {
      if (session.cupChampion != null) {
        session.clearCup();
      }
      session.go(SplatikRoutes.cup);
      return;
    }
    session.playMatch();
  }
}

class _SetupGroup extends StatelessWidget {
  const _SetupGroup({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StrokeInkText(
          label.toUpperCase(),
          style: splatikDisplay(
            fontSize: scale.isShort ? 16 : 20,
            color: SplatikColors.cream,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final ModeInfo mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return SizedBox(
      height: scale.isShort ? 58 : 78,
      child: Material(
        color: selected ? mode.color : const Color(0xFF3D2C55),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SplatikColors.ink, width: 3),
              boxShadow: [
                BoxShadow(
                  color: selected
                      ? Colors.black.withValues(alpha: 0.22)
                      : const Color(0xFF2E2140),
                  offset: const Offset(0, -4),
                ),
                const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
              ],
            ),
            child: Stack(
              children: [
                if (selected)
                  const Positioned(
                    right: -8,
                    top: -12,
                    child: Splat(color: Color(0xFFFFF1D6), size: 36),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    selected
                        ? StrokeInkText(
                            mode.name.toUpperCase(),
                            style: splatikDisplay(
                              fontSize: scale.isShort ? 14 : 18,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            mode.name.toUpperCase(),
                            style: splatikDisplay(
                              fontSize: scale.isShort ? 14 : 18,
                              color: SplatikColors.cream,
                            ),
                          ),
                    Text(
                      mode.shortLabel,
                      style: splatikBody(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: selected
                            ? SplatikColors.ink
                            : SplatikColors.cream.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DifficultyTile extends StatelessWidget {
  const _DifficultyTile({
    required this.info,
    required this.selected,
    required this.onTap,
  });

  final DifficultyInfo info;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Material(
      color: selected ? info.color : const Color(0xFF3D2C55),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? Colors.black.withValues(alpha: 0.22)
                    : const Color(0xFF2E2140),
                offset: const Offset(0, -4),
              ),
              const BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              if (!scale.isShort) ...[
                const IconBot(size: 26),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    selected
                        ? StrokeInkText(
                            info.name.toUpperCase(),
                            style: splatikDisplay(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            info.name.toUpperCase(),
                            style: splatikDisplay(
                              fontSize: 16,
                              color: SplatikColors.cream,
                            ),
                          ),
                    if (!scale.isShort)
                      Text(
                        info.blurb,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: splatikBody(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: selected
                              ? SplatikColors.ink
                              : SplatikColors.cream.withValues(alpha: 0.7),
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

class _FormatTile extends StatelessWidget {
  const _FormatTile({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Material(
      color: selected ? const Color(0xFFFFF1D6) : const Color(0xFF3D2C55),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: const [
              BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              ?icon,
              if (icon != null) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: splatikDisplay(
                        fontSize: 16,
                        color: selected
                            ? SplatikColors.ink
                            : SplatikColors.cream,
                      ),
                    ),
                    if (!scale.isShort)
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: splatikBody(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: selected
                              ? SplatikColors.ink.withValues(alpha: 0.7)
                              : SplatikColors.cream.withValues(alpha: 0.7),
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
