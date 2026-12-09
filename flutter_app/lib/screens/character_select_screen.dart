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
        final wide = scale.size.width >= 768;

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
                  child: SingleChildScrollView(
                    padding: scale.insets(
                      left: 12,
                      top: 8,
                      right: 12,
                      bottom: 12,
                    ),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: scale.s(190),
                                child: _Roster(
                                  picked: picked,
                                  sessionChar: session.charId,
                                  vertical: true,
                                  onPick: (id) => setState(() => _picked = id),
                                ),
                              ),
                              Expanded(
                                child: SizedBox(
                                  height: scale.s(480),
                                  child: Center(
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
                              Expanded(
                                child: _CharacterDetails(
                                  char: char,
                                  current: current,
                                  sessionChar: session.charId,
                                  onConfirm: () {
                                    session.selectChar(picked);
                                    if (session.context == PlayContext.host ||
                                        session.context == PlayContext.guest) {
                                      services.room.pickChar(picked);
                                    }
                                    session.go(session.returnTo);
                                  },
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _Roster(
                                picked: picked,
                                sessionChar: session.charId,
                                vertical: false,
                                onPick: (id) => setState(() => _picked = id),
                              ),
                              SizedBox(
                                height: scale.s(280),
                                child: HeroCard(
                                  char: char,
                                  sub: char.stage.toUpperCase(),
                                ),
                              ),
                              _CharacterDetails(
                                char: char,
                                current: current,
                                sessionChar: session.charId,
                                onConfirm: () {
                                  session.selectChar(picked);
                                  if (session.context == PlayContext.host ||
                                      session.context == PlayContext.guest) {
                                    services.room.pickChar(picked);
                                  }
                                  session.go(session.returnTo);
                                },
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

class _Roster extends StatelessWidget {
  const _Roster({
    required this.picked,
    required this.sessionChar,
    required this.vertical,
    required this.onPick,
  });

  final CharId picked;
  final CharId sessionChar;
  final bool vertical;
  final ValueChanged<CharId> onPick;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      for (final c in characters)
        _RosterTile(
          char: c,
          selected: c.id == picked,
          isCurrent: c.id == sessionChar,
          onTap: () => onPick(c.id),
        ),
    ];
    if (vertical) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: tiles,
      );
    }
    return Row(children: tiles.map((t) => Expanded(child: t)).toList());
  }
}

class _RosterTile extends StatelessWidget {
  const _RosterTile({
    required this.char,
    required this.selected,
    required this.isCurrent,
    required this.onTap,
  });

  final Character char;
  final bool selected;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? char.color
            : SplatikColors.ink2.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(6),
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
            child: Row(
              children: [
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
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
                ),
                if (scale.size.width >= 768) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          char.name,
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
              ],
            ),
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
        const SizedBox(height: 8),
        Transform(
          transform: Matrix4.skewX(-0.1),
          alignment: Alignment.centerLeft,
          child: StrokeInkText(
            char.name,
            style: splatikDisplay(
              fontSize: scale.isShort ? 32 : 48,
              color: Colors.white,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          char.trait,
          style: splatikBody(
            fontSize: scale.isShort ? 14 : 16,
            fontWeight: FontWeight.w900,
            color: SplatikColors.cream,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SplatikColors.ink2.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SplatikColors.ink, width: 3),
            boxShadow: const [
              BoxShadow(color: SplatikColors.ink, offset: Offset(0, 6)),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  children: [
                    for (final bar in char.bars)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: _StatRow(char: char, bar: bar),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: scale.isShort ? 96 : 128,
                child: Column(
                  children: [
                    Expanded(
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
        const SizedBox(height: 16),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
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

class _StatRow extends StatefulWidget {
  const _StatRow({required this.char, required this.bar});

  final Character char;
  final StatBar bar;

  @override
  State<_StatRow> createState() => _StatRowState();
}

class _StatRowState extends State<_StatRow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final pct = widget.bar.value / 5;
    return Row(
      children: [
        SizedBox(
          width: scale.isShort ? 72 : 88,
          child: Text(
            widget.bar.label.toUpperCase(),
            style: splatikDisplay(
              fontSize: scale.isShort ? 12 : 14,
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
                      color: widget.char.color,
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
            widget.bar.value == 5 ? 'BEST' : '—',
            textAlign: TextAlign.right,
            style: splatikDisplay(
              fontSize: 10,
              color: widget.bar.value == 5
                  ? SplatikColors.gold
                  : Colors.transparent,
            ),
          ),
        ),
      ],
    );
  }
}
