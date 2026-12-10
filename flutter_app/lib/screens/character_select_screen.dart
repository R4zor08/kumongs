import 'package:flutter/material.dart';

import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../state/splatik_session.dart';
import '../ui/ui.dart';

class CharacterSelectScreen extends StatefulWidget {
  const CharacterSelectScreen({super.key});

  @override
  State<CharacterSelectScreen> createState() => _CharacterSelectScreenState();
}

class _CharacterSelectScreenState extends State<CharacterSelectScreen>
    with ScreenMusic {
  CharId? _picked;

  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    return ListenableBuilder(
      listenable: services.session,
      builder: (context, _) {
        final session = services.session;
        final picked = _picked ?? session.charId;
        final char = charById(picked);
        final current = picked == session.charId;
        final scale = DesignScale.of(context);
        // Web: md 3-col; short landscape keeps 3-col with skinny roster.
        final threeCol = scale.contentWidth >= 768 || scale.isShort;

        void confirm() {
          session.selectChar(picked);
          if (session.context == PlayContext.host ||
              session.context == PlayContext.guest) {
            services.room.pickChar(picked);
          }
          session.go(session.returnTo);
        }

        return TropicalBackground(
          image: char.artAsset,
          tint: char.dark.withValues(alpha: 0.91),
          imageBlur: 8,
          particles: false,
          child: SafeArea(
            child: Column(
              children: [
                ScreenHeader(
                  title: 'CHARACTERS',
                  subtitle:
                      'Each splatter plays differently. Pick your favourite.',
                  onBack: () => session.go(session.returnTo),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      scale.s(12),
                      scale.isShort ? 4 : 8,
                      scale.s(12),
                      scale.s(12),
                    ),
                    child: threeCol
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                // Web: md 190px / short 64px
                                width: scale.isShort ? 64 : 190,
                                child: _Roster(
                                  picked: picked,
                                  sessionChar: session.charId,
                                  compact: scale.isShort,
                                  vertical: true,
                                  onPick: (id) => setState(() => _picked = id),
                                ),
                              ),
                              SizedBox(width: scale.isShort ? 12 : 24),
                              // Web: minmax(0,1fr) hero / minmax(0,0.8fr) short
                              Expanded(
                                flex: scale.isShort ? 80 : 100,
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: scale.isShort
                                          ? scale.contentHeight * 0.78
                                          : 480,
                                      maxWidth: scale.isShort ? 220 : 360,
                                    ),
                                    child: AspectRatio(
                                      aspectRatio: 3 / 4,
                                      child: AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        child: HeroCard(
                                          key: ValueKey(picked),
                                          char: char,
                                          sub: char.stage.toUpperCase(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: scale.isShort ? 12 : 16),
                              // Web: 1.15fr / short 1.2fr
                              Expanded(
                                flex: scale.isShort ? 120 : 115,
                                child: SingleChildScrollView(
                                  child: _CharacterDetails(
                                    char: char,
                                    current: current,
                                    sessionChar: session.charId,
                                    onConfirm: confirm,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : SingleChildScrollView(
                            child: Column(
                              children: [
                                _Roster(
                                  picked: picked,
                                  sessionChar: session.charId,
                                  compact: false,
                                  vertical: false,
                                  onPick: (id) =>
                                      setState(() => _picked = id),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 280,
                                  child: AspectRatio(
                                    aspectRatio: 3 / 4,
                                    child: HeroCard(
                                      char: char,
                                      sub: char.stage.toUpperCase(),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _CharacterDetails(
                                  char: char,
                                  current: current,
                                  sessionChar: session.charId,
                                  onConfirm: confirm,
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

class _Roster extends StatelessWidget {
  const _Roster({
    required this.picked,
    required this.sessionChar,
    required this.vertical,
    required this.compact,
    required this.onPick,
  });

  final CharId picked;
  final CharId sessionChar;
  final bool vertical;
  final bool compact;
  final ValueChanged<CharId> onPick;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      for (final c in characters)
        _RosterTile(
          char: c,
          selected: c.id == picked,
          isCurrent: c.id == sessionChar,
          compact: compact,
          showMeta: vertical && !compact,
          onTap: () => onPick(c.id),
        ),
    ];
    if (vertical) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) SizedBox(height: compact ? 6 : 10),
            Expanded(child: tiles[i]),
          ],
        ],
      );
    }
    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }
}

class _RosterTile extends StatelessWidget {
  const _RosterTile({
    required this.char,
    required this.selected,
    required this.isCurrent,
    required this.compact,
    required this.showMeta,
    required this.onTap,
  });

  final Character char;
  final bool selected;
  final bool isCurrent;
  final bool compact;
  final bool showMeta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? char.color : SplatikColors.ink2.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(compact ? 4 : 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: selected
                ? [
                    BoxShadow(color: char.light, spreadRadius: 3),
                    const BoxShadow(
                      color: SplatikColors.ink,
                      offset: Offset(0, 4),
                    ),
                  ]
                : const [
                    BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
                  ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (showMeta)
                Row(
                  children: [
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Opacity(
                          opacity: selected ? 1 : 0.7,
                          child: Image.asset(
                            char.artAsset,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.3),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            char.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: splatikDisplay(
                              fontSize: 18,
                              color: selected
                                  ? SplatikColors.ink
                                  : SplatikColors.cream,
                            ),
                          ),
                          Text(
                            _specialty(char),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: splatikBody(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: selected
                                  ? SplatikColors.ink.withValues(alpha: 0.75)
                                  : SplatikColors.cream.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Opacity(
                          opacity: selected ? 1 : 0.7,
                          child: Image.asset(
                            char.artAsset,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            alignment: const Alignment(0, -0.3),
                          ),
                        ),
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 4),
                      Text(
                        char.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: splatikDisplay(
                          fontSize: 12,
                          color: selected
                              ? SplatikColors.ink
                              : SplatikColors.cream,
                        ),
                      ),
                    ],
                  ],
                ),
              if (isCurrent)
                Positioned(
                  right: 2,
                  top: 2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: SplatikColors.cream,
                      shape: BoxShape.circle,
                      border: Border.all(color: SplatikColors.ink, width: 2),
                    ),
                    child: const IconCheck(size: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _specialty(Character c) {
  final top = [...c.bars]..sort((a, b) => b.value.compareTo(a.value));
  return switch (top.first.label) {
    'Speed' => 'Fastest mover',
    'Range' => 'Longest range',
    'Fire rate' => 'Fastest sprayer',
    'Toughness' => 'Toughest shell',
    _ => top.first.label,
  };
}

class _CharacterDetails extends StatelessWidget {
  const _CharacterDetails({
    required this.char,
    required this.current,
    required this.sessionChar,
    required this.onConfirm,
  });

  final Character char;
  final bool current;
  final CharId sessionChar;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final short = scale.isShort;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: char.light,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: SplatikColors.ink, width: 2),
          ),
          child: Text(
            char.species.toUpperCase(),
            style: splatikDisplay(fontSize: 12, color: SplatikColors.ink),
          ),
        ),
        SizedBox(height: short ? 4 : 8),
        Transform(
          transform: Matrix4.skewX(-0.1),
          alignment: Alignment.centerLeft,
          child: StrokeInkText(
            char.name,
            style: splatikDisplay(
              fontSize: short ? 28 : 48,
              color: Colors.white,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        SizedBox(height: short ? 4 : 8),
        Text(
          char.trait,
          style: splatikBody(
            fontSize: short ? 13 : 16,
            fontWeight: FontWeight.w900,
            color: SplatikColors.cream,
          ),
        ),
        SizedBox(height: short ? 8 : 16),
        Container(
          padding: EdgeInsets.all(short ? 10 : 16),
          decoration: BoxDecoration(
            color: SplatikColors.ink2.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: const [
              BoxShadow(color: SplatikColors.ink, offset: Offset(0, 6)),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    for (final bar in char.bars)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: short ? 2 : 4,
                        ),
                        child: _StatRow(char: char, bar: bar),
                      ),
                  ],
                ),
              ),
              SizedBox(width: short ? 8 : 12),
              SizedBox(
                width: short ? 84 : 128,
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: char.light,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: SplatikColors.ink,
                            width: 3,
                          ),
                        ),
                        child: SpritePreview(char: char),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      decoration: const BoxDecoration(
                        color: SplatikColors.ink2,
                        border: Border(
                          top: BorderSide(color: SplatikColors.ink, width: 3),
                        ),
                      ),
                      child: Text(
                        'IN THE ARENA',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false,
                        style: splatikDisplay(
                          fontSize: 10,
                          color: SplatikColors.cream,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: short ? 10 : 16),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            ArcadeButton(
              tone: ArcadeTone.gold,
              size: ArcadeButtonSize.lg,
              onPressed: onConfirm,
              child: Text(
                current ? 'KEEP ${char.name}' : 'PLAY AS ${char.name}',
              ),
            ),
            if (!current)
              Text(
                'Replaces ${charById(sessionChar).name}',
                style: splatikBody(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: SplatikColors.cream.withValues(alpha: 0.7),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.char, required this.bar});

  final Character char;
  final StatBar bar;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final pct = bar.value / 5;
    return Row(
      children: [
        SizedBox(
          width: scale.isShort ? 72 : 88,
          child: Text(
            bar.label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: splatikDisplay(
              fontSize: scale.isShort ? 11 : 14,
              color: SplatikColors.cream,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                height: 14,
                decoration: BoxDecoration(
                  color: SplatikColors.ink3,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: SplatikColors.ink, width: 2),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    width: constraints.maxWidth * pct,
                    decoration: BoxDecoration(
                      color: char.color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            bar.value == 5 ? 'BEST' : '—',
            textAlign: TextAlign.right,
            style: splatikDisplay(
              fontSize: 10,
              color: bar.value == 5 ? SplatikColors.gold : Colors.transparent,
            ),
          ),
        ),
      ],
    );
  }
}
