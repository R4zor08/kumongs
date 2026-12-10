import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../assets/asset_paths.dart';
import '../core/build_info.dart';
import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/logging/diagnostic_journal.dart';
import '../core/platform/platform_info.dart';
import '../core/platform/window_service.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../ui/ui.dart';

enum SettingsTab { profile, audio, controls, graphics, access }

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.initialTab = SettingsTab.profile});

  final SettingsTab initialTab;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with ScreenMusic {
  late SettingsTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([services.settingsStore, services.session]),
      builder: (context, _) {
        final store = services.settingsStore;
        final s = store.settings;
        final session = services.session;
        final meta = _tabs.firstWhere((t) => t.id == _tab);
        final scale = DesignScale.of(context);
        final wide = scale.size.width >= 768;

        void patch(SplatikSettings Function(SplatikSettings) fn) =>
            store.update(fn);

        return TropicalBackground(
          image: AssetPaths.menuBg,
          tint: const Color(0xD621182E),
          particles: false,
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              child: Column(
                children: [
                  ScreenHeader(
                    title: 'SETTINGS',
                    subtitle: 'Saved on this device.',
                    onBack: () => session.go(session.returnTo),
                    right: ArcadeButton(
                      tone: ArcadeTone.red,
                      size: ArcadeButtonSize.sm,
                      onPressed: store.reset,
                      child: const Text('RESET ALL'),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: scale.insets(
                        left: 12,
                        top: 12,
                        right: 12,
                        bottom: 12,
                      ),
                      // Web short landscape: keep labels readable — use a
                      // horizontal rail when height is short even if wide.
                      child: wide && !scale.isShort
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(
                                  width: math.max(scale.s(210), 200),
                                  child: _TabRail(
                                    tab: _tab,
                                    onTab: (t) => setState(() => _tab = t),
                                  ),
                                ),
                                SizedBox(width: scale.s(16)),
                                Expanded(
                                  child: _TabPanel(
                                    meta: meta,
                                    child: _tabBody(_tab, s, patch),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                SizedBox(
                                  height: scale.isShort ? 44 : 52,
                                  child: _TabRail(
                                    tab: _tab,
                                    horizontal: true,
                                    onTab: (t) => setState(() => _tab = t),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: _TabPanel(
                                    meta: meta,
                                    child: _tabBody(_tab, s, patch),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tabBody(
    SettingsTab tab,
    SplatikSettings s,
    void Function(SplatikSettings Function(SplatikSettings)) patch,
  ) {
    return switch (tab) {
      SettingsTab.profile => _ProfileTab(s: s, patch: patch),
      SettingsTab.audio => _AudioTab(s: s, patch: patch),
      SettingsTab.controls => _ControlsTab(s: s, patch: patch),
      SettingsTab.graphics => _GraphicsTab(s: s, patch: patch),
      SettingsTab.access => _AccessTab(s: s, patch: patch),
    };
  }
}

class _TabMeta {
  const _TabMeta(this.id, this.label, this.desc, this.tone, this.icon);

  final SettingsTab id;
  final String label;
  final String desc;
  final Color tone;
  final Widget icon;
}

const _tabs = <_TabMeta>[
  _TabMeta(
    SettingsTab.profile,
    'PROFILE',
    'Your name and the splatter you start with.',
    Color(0xFFFFB800),
    IconCrew(size: 20),
  ),
  _TabMeta(
    SettingsTab.audio,
    'AUDIO',
    'Music and sound effect levels.',
    Color(0xFF00BFFF),
    IconSpeaker(size: 20),
  ),
  _TabMeta(
    SettingsTab.controls,
    'CONTROLS',
    'Touch layout and keyboard keys.',
    Color(0xFF42E0B1),
    IconRoll(size: 20),
  ),
  _TabMeta(
    SettingsTab.graphics,
    'GRAPHICS',
    'Sharpness against smoothness and battery.',
    Color(0xFFFF7900),
    IconSun(size: 20),
  ),
  _TabMeta(
    SettingsTab.access,
    'ACCESSIBILITY',
    'Motion, contrast and readability.',
    Color(0xFFFF529C),
    IconHeart(size: 20),
  ),
];

class _TabRail extends StatelessWidget {
  const _TabRail({
    required this.tab,
    required this.onTab,
    this.horizontal = false,
  });

  final SettingsTab tab;
  final ValueChanged<SettingsTab> onTab;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final children = [
      for (final t in _tabs)
        _TabButton(
          meta: t,
          selected: t.id == tab,
          onTap: () => onTab(t.id),
          compact: horizontal,
        ),
    ];
    if (horizontal) {
      return ListView(scrollDirection: Axis.horizontal, children: children);
    }
    return ListView(children: children);
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.meta,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final _TabMeta meta;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final label = Text(
      meta.label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.fade,
      style: splatikDisplay(
        fontSize: scale.isShort ? 13 : 16,
        color: selected ? SplatikColors.ink : SplatikColors.cream,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 8),
      child: Material(
        color: selected ? meta.tone : const Color(0xFF2E2140),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: scale.s(scale.isShort ? 8 : 12),
              vertical: scale.s(scale.isShort ? 6 : 8),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SplatikColors.ink, width: 3),
              boxShadow: const [
                BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
              ],
            ),
            child: Row(
              mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
              children: [
                Container(
                  width: scale.s(scale.isShort ? 24 : 32),
                  height: scale.s(scale.isShort ? 24 : 32),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFFFF1D6)
                        : const Color(0xFF3D2C55),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SplatikColors.ink, width: 2),
                  ),
                  child: Center(child: meta.icon),
                ),
                const SizedBox(width: 10),
                if (compact) label else Expanded(child: label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabPanel extends StatelessWidget {
  const _TabPanel({required this.meta, required this.child});

  final _TabMeta meta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: SplatikColors.ink, width: 3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 32,
                  decoration: BoxDecoration(
                    color: meta.tone,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StrokeInkText(
                        meta.label,
                        style: splatikDisplay(
                          fontSize: 22,
                          color: SplatikColors.cream,
                        ),
                      ),
                      Text(
                        meta.desc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: splatikBody(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: SplatikColors.cream.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.s, required this.patch});

  final SplatikSettings s;
  final void Function(SplatikSettings Function(SplatikSettings)) patch;

  @override
  Widget build(BuildContext context) {
    final fav = charById(s.favoriteChar);
    final scale = DesignScale.of(context);
    final wide = scale.size.width >= 900;

    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PlayerCard(s: s, fav: fav),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 14,
                child: _ProfileFields(s: s, patch: patch),
              ),
            ],
          )
        : Column(
            children: [
              _PlayerCard(s: s, fav: fav),
              const SizedBox(height: 20),
              _ProfileFields(s: s, patch: patch),
            ],
          );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.s, required this.fav});

  final SplatikSettings s;
  final Character fav;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: fav.color,
          border: Border.all(color: SplatikColors.ink, width: 3),
          boxShadow: const [
            BoxShadow(color: SplatikColors.ink, offset: Offset(0, 5)),
          ],
        ),
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.asset(
                fav.artAsset,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.25),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(12),
                color: SplatikColors.ink.withValues(alpha: 0.78),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HOW RIVALS SEE YOU',
                      style: splatikBody(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: SplatikColors.cream.withValues(alpha: 0.7),
                      ),
                    ),
                    StrokeInkText(
                      s.nickname.isEmpty ? 'Splatter' : s.nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: splatikDisplay(
                        fontSize: 28,
                        color: SplatikColors.gold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: fav.light,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: SplatikColors.ink, width: 2),
                      ),
                      child: Text(
                        '${fav.name} · ${fav.species.toUpperCase()}',
                        style: splatikDisplay(
                          fontSize: 12,
                          color: SplatikColors.ink,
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
    );
  }
}

class _ProfileFields extends StatelessWidget {
  const _ProfileFields({required this.s, required this.patch});

  final SplatikSettings s;
  final void Function(SplatikSettings Function(SplatikSettings)) patch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nickname',
          style: splatikDisplay(fontSize: 18, color: SplatikColors.cream),
        ),
        Text(
          'Shown above your splatter and on results.',
          style: splatikBody(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: SplatikColors.cream.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 8),
        _NicknameField(
          nickname: s.nickname,
          onChanged: (v) => patch((x) => x.copyWith(nickname: v)),
          onBlurEmpty: () => patch((x) => x.copyWith(nickname: 'Splatter')),
        ),
        const SizedBox(height: 20),
        Text(
          'Favourite splatter',
          style: splatikDisplay(fontSize: 18, color: SplatikColors.cream),
        ),
        Text(
          'Picked for you when a match starts.',
          style: splatikBody(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: SplatikColors.cream.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: MediaQuery.sizeOf(context).width >= 640 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.75,
          children: [
            for (final c in characters)
              _FavCharTile(
                char: c,
                selected: s.favoriteChar == c.id,
                onTap: () => patch((x) => x.copyWith(favoriteChar: c.id)),
              ),
          ],
        ),
      ],
    );
  }
}

class _FavCharTile extends StatelessWidget {
  const _FavCharTile({
    required this.char,
    required this.selected,
    required this.onTap,
  });

  final Character char;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? char.color : const Color(0xFF3D2C55),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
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
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Opacity(
                      opacity: selected ? 1 : 0.75,
                      child: Image.asset(char.artAsset, fit: BoxFit.cover),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          char.name,
                          style: splatikDisplay(
                            fontSize: 16,
                            color: selected
                                ? SplatikColors.ink
                                : SplatikColors.cream,
                          ),
                        ),
                        Text(
                          char.species,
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
              ),
              if (selected)
                const Positioned(
                  top: 6,
                  right: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: SplatikColors.cream,
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: SplatikColors.ink, width: 2),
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
      ),
    );
  }
}

class _AudioTab extends StatelessWidget {
  const _AudioTab({required this.s, required this.patch});

  final SplatikSettings s;
  final void Function(SplatikSettings Function(SplatikSettings)) patch;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SplatikColors.ink3,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SplatikColors.ink, width: 3),
          ),
          child: Row(
            children: [
              IconSpeaker(size: 34, muted: s.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.muted ? 'Sound is off' : 'Sound is on',
                      style: splatikDisplay(
                        fontSize: 18,
                        color: SplatikColors.cream,
                      ),
                    ),
                    Text(
                      'Mutes music and effects together.',
                      style: splatikBody(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: SplatikColors.cream.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              _SettingsToggle(
                on: !s.muted,
                onChanged: (v) => patch((x) => x.copyWith(muted: !v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SettingsRow(
          label: 'Master volume',
          child: _SettingsSlider(
            value: s.master,
            disabled: s.muted,
            onChanged: (v) => patch((x) => x.copyWith(master: v)),
          ),
        ),
        _SettingsRow(
          label: 'Music',
          child: _SettingsSlider(
            value: s.music,
            disabled: s.muted,
            onChanged: (v) => patch((x) => x.copyWith(music: v)),
          ),
        ),
        _SettingsRow(
          label: 'Effects',
          hint: 'Plays a click as you drag.',
          child: _SettingsSlider(
            value: s.sfx,
            disabled: s.muted,
            onChanged: (v) => patch((x) => x.copyWith(sfx: v)),
          ),
        ),
      ],
    );
  }
}

class _ControlsTab extends StatelessWidget {
  const _ControlsTab({required this.s, required this.patch});

  final SplatikSettings s;
  final void Function(SplatikSettings Function(SplatikSettings)) patch;

  static const _keys = <(String, String)>[
    ('WASD', 'Move'),
    ('MOUSE', 'Aim'),
    ('CLICK', 'Spray paint'),
    ('SPACE', 'Roll'),
    ('Q / R-CLICK', 'Paint lob'),
    ('ESC', 'Pause'),
  ];

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final wide = scale.size.width >= 900;
    final preview = _ControlPreview(s: s);
    final sliders = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TOUCH SCREEN',
          style: splatikDisplay(
            fontSize: 14,
            color: SplatikColors.cream.withValues(alpha: 0.7),
          ),
        ),
        _SettingsRow(
          label: 'Joystick size',
          child: _SettingsSlider(
            value: s.joystickSize,
            min: 0.7,
            max: 1.4,
            onChanged: (v) => patch((x) => x.copyWith(joystickSize: v)),
          ),
        ),
        _SettingsRow(
          label: 'Button size',
          child: _SettingsSlider(
            value: s.buttonSize,
            min: 0.7,
            max: 1.4,
            onChanged: (v) => patch((x) => x.copyWith(buttonSize: v)),
          ),
        ),
        _SettingsRow(
          label: 'Control opacity',
          child: _SettingsSlider(
            value: s.controlOpacity,
            min: 0.3,
            max: 1,
            onChanged: (v) => patch((x) => x.copyWith(controlOpacity: v)),
          ),
        ),
        _SettingsRow(
          label: 'Left-handed',
          hint: 'Aim stick on the left.',
          child: _SettingsToggle(
            on: s.leftHanded,
            onChanged: (v) => patch((x) => x.copyWith(leftHanded: v)),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'KEYBOARD & MOUSE',
          style: splatikDisplay(
            fontSize: 14,
            color: SplatikColors.cream.withValues(alpha: 0.7),
          ),
        ),
        for (final row in _keys) _KeyRow(keys: row.$1, action: row.$2),
      ],
    );

    if (!wide) {
      return Column(children: [sliders, const SizedBox(height: 16), preview]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: sliders),
        const SizedBox(width: 24),
        SizedBox(width: 300, child: preview),
      ],
    );
  }
}

class _ControlPreview extends StatelessWidget {
  const _ControlPreview({required this.s});

  final SplatikSettings s;

  @override
  Widget build(BuildContext context) {
    final stick = 54.0 * s.joystickSize;
    final btn = 24.0 * s.buttonSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PREVIEW',
          style: splatikDisplay(
            fontSize: 14,
            color: SplatikColors.cream.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  AssetPaths.mapArt(MapId.seasideMarket),
                  fit: BoxFit.cover,
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Opacity(
                    opacity: s.controlOpacity,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        textDirection: s.leftHanded
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _MiniStick(
                            size: stick,
                            tone: const Color(0xFF42E0B1),
                          ),
                          Row(
                            children: [
                              Column(
                                children: [
                                  _MiniButton(
                                    size: btn,
                                    tone: const Color(0xFFFF529C),
                                    child: IconLob(size: 14 * s.buttonSize),
                                  ),
                                  const SizedBox(height: 6),
                                  _MiniButton(
                                    size: btn,
                                    tone: const Color(0xFF42E0B1),
                                    child: IconRoll(size: 14 * s.buttonSize),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 6),
                              _MiniStick(
                                size: stick,
                                tone: const Color(0xFFFFB800),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Updates as you change the sliders.',
          style: splatikBody(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: SplatikColors.cream.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class _MiniStick extends StatelessWidget {
  const _MiniStick({required this.size, required this.tone});

  final double size;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xB32E2140),
        border: Border.all(color: SplatikColors.ink, width: 2),
      ),
      child: Center(
        child: Container(
          width: size * 0.44,
          height: size * 0.44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tone,
            border: Border.all(color: SplatikColors.ink, width: 2),
          ),
        ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.size,
    required this.tone,
    required this.child,
  });

  final double size;
  final Color tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tone,
        border: Border.all(color: SplatikColors.ink, width: 2),
      ),
      child: child,
    );
  }
}

class _GraphicsTab extends StatelessWidget {
  const _GraphicsTab({required this.s, required this.patch});

  final SplatikSettings s;
  final void Function(SplatikSettings Function(SplatikSettings)) patch;

  static const _options = <(GraphicsPreset, String, String)>[
    (
      GraphicsPreset.auto,
      'AUTO',
      'Lowers resolution only while your device can’t keep up.',
    ),
    (GraphicsPreset.high, 'HIGH', 'Sharpest arena on high-density screens.'),
    (
      GraphicsPreset.balanced,
      'BALANCED',
      'Slightly softer, steadier frame rate.',
    ),
    (GraphicsPreset.battery, 'BATTERY', 'Lowest resolution, fewer particles.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quality',
          style: splatikDisplay(fontSize: 18, color: SplatikColors.cream),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final o in _options)
              _GraphicsOption(
                preset: o.$1,
                label: o.$2,
                hint: o.$3,
                selected: s.graphics == o.$1,
                onTap: () => patch((x) => x.copyWith(graphics: o.$1)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _SettingsRow(
          label: 'Show FPS',
          hint: 'A frame counter in the corner of the match.',
          child: _SettingsToggle(
            on: s.showFps,
            onChanged: (v) => patch((x) => x.copyWith(showFps: v)),
          ),
        ),
        if (PlatformInfo.isWindows) ...[
          const SizedBox(height: 8),
          ArcadeButton(
            tone: ArcadeTone.blue,
            fullWidth: true,
            onPressed: () => const WindowService().toggleFullscreen(),
            child: const Text('TOGGLE FULLSCREEN (F11)'),
          ),
        ],
      ],
    );
  }
}

class _GraphicsOption extends StatelessWidget {
  const _GraphicsOption({
    required this.preset,
    required this.label,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final GraphicsPreset preset;
  final String label;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Material(
        color: selected ? const Color(0xFFFFB800) : const Color(0xFF3D2C55),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SplatikColors.ink, width: 3),
              boxShadow: const [
                BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: splatikDisplay(
                          fontSize: 16,
                          color: selected
                              ? SplatikColors.ink
                              : SplatikColors.cream,
                        ),
                      ),
                    ),
                    if (preset == GraphicsPreset.auto) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: selected
                              ? SplatikColors.cream
                              : SplatikColors.mint,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: SplatikColors.ink,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          'BEST',
                          style: splatikDisplay(
                            fontSize: 10,
                            color: SplatikColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  hint,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: splatikBody(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? SplatikColors.ink.withValues(alpha: 0.8)
                        : SplatikColors.cream.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccessTab extends StatelessWidget {
  const _AccessTab({required this.s, required this.patch});

  final SplatikSettings s;
  final void Function(SplatikSettings Function(SplatikSettings)) patch;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SettingsRow(
          label: 'Reduce motion',
          hint: 'Stops ambient animation and screen shake.',
          child: _SettingsToggle(
            on: s.reducedMotion,
            onChanged: (v) => patch((x) => x.copyWith(reducedMotion: v)),
          ),
        ),
        _SettingsRow(
          label: 'Shape markers',
          hint: 'A shape beside each name, so players aren\'t told apart by colour alone.',
          child: _SettingsToggle(
            on: s.shapeMarkers,
            onChanged: (v) => patch((x) => x.copyWith(shapeMarkers: v)),
          ),
        ),
        _SettingsRow(
          label: 'High-contrast outlines',
          hint: 'White outlines on splatters in the arena.',
          child: _SettingsToggle(
            on: s.highContrast,
            onChanged: (v) => patch((x) => x.copyWith(highContrast: v)),
          ),
        ),
        _SettingsRow(
          label: 'Larger text',
          hint: 'Bigger type on menus and the match HUD.',
          child: _SettingsToggle(
            on: s.readableText,
            onChanged: (v) => patch((x) => x.copyWith(readableText: v)),
          ),
        ),
        _SettingsRow(
          label: 'Vibration',
          hint: 'Light haptic taps on roll, lob, and tags (where supported).',
          child: _SettingsToggle(
            on: s.haptics,
            onChanged: (v) => patch((x) => x.copyWith(haptics: v)),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Beta $kAppBuildLabel',
          style: splatikDisplay(fontSize: 16, color: SplatikColors.gold),
        ),
        const SizedBox(height: 6),
        Text(
          'Copy a privacy-safe diagnostics dump for bug reports '
          '(no nickname, IP, or room codes).',
          style: splatikBody(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: SplatikColors.cream.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 10),
        ArcadeButton(
          tone: ArcadeTone.blue,
          fullWidth: true,
          onPressed: () async {
            final text = DiagnosticJournal.instance.exportReport(
              graphics: s.graphics.name,
              muted: s.muted,
              reducedMotion: s.reducedMotion,
            );
            await Clipboard.setData(ClipboardData(text: text));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Diagnostics copied — paste into the beta feedback form.',
                  ),
                ),
              );
            }
          },
          child: const Text('COPY DIAGNOSTICS'),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.label, required this.child, this.hint});

  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: splatikDisplay(
                    fontSize: 18,
                    color: SplatikColors.cream,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    style: splatikBody(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: SplatikColors.cream.withValues(alpha: 0.65),
                    ),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({required this.keys, required this.action});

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
                  color: SplatikColors.cream.withValues(alpha: 0.85),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: SplatikColors.cream,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: SplatikColors.ink, width: 2),
                boxShadow: const [
                  BoxShadow(color: SplatikColors.ink, offset: Offset(0, 2)),
                ],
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

class _SettingsToggle extends StatelessWidget {
  const _SettingsToggle({required this.on, required this.onChanged});

  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 68,
        height: 36,
        decoration: BoxDecoration(
          color: on ? const Color(0xFF42E0B1) : const Color(0xFF3D2C55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SplatikColors.ink, width: 3),
          boxShadow: const [
            BoxShadow(color: SplatikColors.ink, offset: Offset(0, 3)),
          ],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 150),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: SplatikColors.cream,
              shape: BoxShape.circle,
              border: Border.all(color: SplatikColors.ink, width: 3),
            ),
          ),
        ),
      ),
    );
  }
}

class _NicknameField extends StatefulWidget {
  const _NicknameField({
    required this.nickname,
    required this.onChanged,
    required this.onBlurEmpty,
  });

  final String nickname;
  final ValueChanged<String> onChanged;
  final VoidCallback onBlurEmpty;

  @override
  State<_NicknameField> createState() => _NicknameFieldState();
}

class _NicknameFieldState extends State<_NicknameField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.nickname);
  }

  @override
  void didUpdateWidget(covariant _NicknameField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.nickname != oldWidget.nickname &&
        widget.nickname != _controller.text) {
      _controller.text = widget.nickname;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Focus(
            onFocusChange: (hasFocus) {
              if (!hasFocus && _controller.text.trim().isEmpty) {
                widget.onBlurEmpty();
              }
            },
            child: TextField(
              controller: _controller,
              maxLength: 14,
              style: splatikDisplay(fontSize: 20, color: SplatikColors.ink),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: SplatikColors.cream,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: SplatikColors.ink,
                    width: 3,
                  ),
                ),
              ),
              onChanged: (v) {
                final cleaned = v.replaceAll(RegExp(r'\s+'), ' ');
                widget.onChanged(cleaned);
              },
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${widget.nickname.length}/14',
          style: splatikDisplay(
            fontSize: 14,
            color: SplatikColors.cream.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class _SettingsSlider extends StatelessWidget {
  const _SettingsSlider({
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.disabled = false,
  });

  final double value;
  final double min;
  final double max;
  final bool disabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final pct = ((value - min) / (max - min) * 100).round();
    return Opacity(
      opacity: disabled ? 0.45 : 1,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 180,
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: ((max - min) / 0.05).round(),
              onChanged: disabled ? null : onChanged,
              activeColor: const Color(0xFF00BFFF),
              inactiveColor: const Color(0xFF3D2C55),
            ),
          ),
          Text(
            '$pct%',
            style: splatikDisplay(fontSize: 14, color: SplatikColors.cream),
          ),
        ],
      ),
    );
  }
}
