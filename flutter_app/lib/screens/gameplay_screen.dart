import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, PointerDeviceKind;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'package:window_manager/window_manager.dart';

import '../controls/controls.dart';
import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/errors/user_messages.dart';
import '../core/platform/display_config.dart';
import '../core/platform/platform_info.dart';
import '../core/routing/routes.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../data/settings_store.dart';
import '../game/engine/engine.dart' show Phase;
import '../game/splatik_game.dart';
import '../game/terrain/terrain.dart';
import '../networking/lan_guest_bridge.dart';
import '../networking/room_types.dart';
import '../services/app_services.dart';
import '../state/splatik_session.dart';
import '../ui/ui.dart';

/// Live match shell: Flame engine + HUD chrome from the web game.
class GameplayScreen extends StatefulWidget {
  const GameplayScreen({
    super.key,
    this.onLeave,
    this.initialPaused = false,
    this.roundLabel,
  });

  final VoidCallback? onLeave;
  final bool initialPaused;
  final String? roundLabel;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with WidgetsBindingObserver, WindowListener {
  late bool _paused = widget.initialPaused;
  late SplatikGame _game;
  final MatchHudNotifier _hudN = MatchHudNotifier();
  final FocusNode _focus = FocusNode();
  bool _touchMode = false;
  bool _lanExitQueued = false;
  Timer? _readyPoll;
  SettingsStore? _settingsStore;
  int _touchResetToken = 0;

  SplatikSession get _session => AppServices.instance.session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (PlatformInfo.isWindows) {
      windowManager.addListener(this);
    }
    // Menu music should not bleed into the match.
    AppServices.instance.audio.stopMusic();
    _game = _createGame();
    _focus.addListener(_onFocusChange);
    _settingsStore = AppServices.instance.settingsStore;
    _settingsStore!.addListener(_onSettings);
    final session = _session;
    // Warm match textures off the critical path before Flame finishes loading.
    unawaited(AppServices.instance.assets.preloadMatch(session.mapId));
    if (session.context == PlayContext.host ||
        session.context == PlayContext.guest) {
      AppServices.instance.room.addListener(_onLanRoom);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
    _startRendererReadyPoll();
  }

  void _startRendererReadyPoll() {
    _readyPoll?.cancel();
    if (_game.isRendererReady) return;
    _readyPoll = Timer.periodic(const Duration(milliseconds: 40), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_game.loadError != null || _game.isRendererReady) {
        t.cancel();
        _readyPoll = null;
        setState(() {});
      }
    });
  }

  void _onSettings() {
    if (!mounted) return;
    _game.applySettings(AppServices.instance.settingsStore.settings);
  }

  void _onLanRoom() {
    if (!mounted || _lanExitQueued) return;
    final session = _session;
    final room = AppServices.instance.room;
    if (session.context != PlayContext.guest) return;

    if (guestLostHost(room) || guestShouldReturnToLobby(room)) {
      _lanExitQueued = true;
      session.setResult(null);
      if (guestLostHost(room) && room.status != NetStatus.open) {
        unawaited(
          AppServices.leaveLanFully(
            route: SplatikRoutes.chooseHowToPlay,
            reason: UserMessages.hostLeft,
          ),
        );
      } else {
        // Soft lobby return — keep a clear reason without PII.
        if (room.error.trim().isEmpty) {
          room.error = UserMessages.connectionLost;
        }
        session.go(SplatikRoutes.lobby);
      }
    }
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) {
      _game.onFocusLost();
    }
  }

  bool get _lanMatch {
    final c = _session.context;
    return c == PlayContext.host || c == PlayContext.guest;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _game.onAppSuspended(keepLanAlive: _lanMatch);
        AppServices.instance.audio.pauseAll();
        if (mounted) setState(() => _touchResetToken++);
      case AppLifecycleState.resumed:
        unawaited(reapplyImmersiveDisplay());
        _game.onAppResumed();
        AppServices.instance.audio.resumeAll();
        if (mounted) {
          setState(() => _touchResetToken++);
          _focus.requestFocus();
        }
      case AppLifecycleState.detached:
        _game.onFocusLost();
    }
  }

  @override
  void didHaveMemoryPressure() {
    clearTerrainCache();
    _game.onMemoryPressure();
  }

  @override
  void didChangeMetrics() {
    // Window resize / fullscreen / DPI — clear stuck spray.
    _game.controls.firePointers.clear();
  }

  @override
  void onWindowBlur() => _game.onFocusLost();

  @override
  void onWindowMinimize() {
    _game.onAppSuspended(keepLanAlive: _lanMatch);
    AppServices.instance.audio.pauseAll();
  }

  @override
  void onWindowRestore() {
    _game.onAppResumed();
    AppServices.instance.audio.resumeAll();
    if (mounted) _focus.requestFocus();
  }

  @override
  void onWindowLeaveFullScreen() {
    _game.controls.firePointers.clear();
  }

  @override
  void onWindowResize() {
    _game.controls.firePointers.clear();
  }

  @override
  void onWindowResized() {
    _game.controls.firePointers.clear();
  }

  SplatikGame _createGame() {
    final session = _session;
    final settings = AppServices.instance.settingsStore.settings;
    final room = AppServices.instance.room;
    final lan =
        session.context == PlayContext.host ||
        session.context == PlayContext.guest;
    return SplatikGame(
      charId: session.charId,
      mapId: session.mapId,
      mode: session.mode,
      difficulty: session.difficulty,
      nickname: settings.nickname,
      playContext: session.context,
      room: lan ? room : null,
      matchStart: lan ? room.match : null,
      settings: settings,
      audio: AppServices.instance.audio,
      onHud: (h) {
        if (!mounted) return;
        _hudN.publish(h);
      },
      onMatchEnd: _finishMatch,
      onLanLost: () {
        if (!mounted || _lanExitQueued) return;
        _lanExitQueued = true;
        _session.setResult(null);
        unawaited(
          AppServices.leaveLanFully(
            route: SplatikRoutes.chooseHowToPlay,
            reason: UserMessages.connectionLost,
          ),
        );
      },
      onTogglePause: () {
        if (!mounted) return;
        setState(() {
          _paused = !_paused;
          _game.setPaused(_paused);
        });
      },
    )..setPaused(_paused);
  }

  void _finishMatch(MatchResult result) {
    final session = _session;
    session.setResult(result);
    if (session.competition == Competition.cup) {
      session.roundLabel = widget.roundLabel ?? session.roundLabel;
      session.advanceCupFromResult(result);
    }
    session.go(SplatikRoutes.results);
  }

  void _setPaused(bool value) {
    if (value) _game.onFocusLost();
    setState(() {
      _paused = value;
      _game.setPaused(value);
    });
  }

  Future<void> _restart() async {
    setState(() => _paused = false);
    _hudN.value = null;
    await _game.restart();
    _game.setPaused(false);
    if (mounted) setState(() {});
    _focus.requestFocus();
  }

  @override
  void dispose() {
    _readyPoll?.cancel();
    _readyPoll = null;
    try {
      _game.controls.releaseAllHeld();
      _game.onFocusLost();
    } catch (_) {}
    if (PlatformInfo.isWindows) {
      windowManager.removeListener(this);
    }
    WidgetsBinding.instance.removeObserver(this);
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _hudN.dispose();
    _settingsStore?.removeListener(_onSettings);
    AppServices.instance.room.removeListener(_onLanRoom);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final mode = session.mode;
    final charId = session.charId;
    final net = session.context;
    final modeInfo = modeById(mode);
    final player = charById(charId);
    final roundLabel = widget.roundLabel ?? session.roundLabel;
    final settings = AppServices.instance.settingsStore.settings;
    final room = AppServices.instance.room;

    return Scaffold(
      backgroundColor: SplatikColors.ink,
      // Edge-to-edge arena; HUD/touch respect cutouts via viewPadding (Phase 17).
      body: LayoutBuilder(
        builder: (context, constraints) {
          final scale = DesignScale.of(context);
          final pad = MediaQuery.viewPaddingOf(context);
          final showTouch =
              _touchMode || scale.isShort || _game.controls.preferTouchUi;
          return Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: (node, event) => _game.handleKeyEvent(event),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerHover: (e) {
                      if (e.kind == PointerDeviceKind.mouse) {
                        _game.onPointerHover(e.localPosition);
                      }
                    },
                    onPointerDown: (e) {
                      _focus.requestFocus();
                      if (e.kind != PointerDeviceKind.mouse) {
                        if (!_touchMode) {
                          setState(() => _touchMode = true);
                        }
                        _game.controls.preferTouchUi = true;
                        return;
                      }
                      _game.onArenaPointerDown(
                        local: e.localPosition,
                        pointerId: e.pointer,
                        kind: e.kind,
                        buttons: e.buttons,
                      );
                    },
                    onPointerMove: (e) => _game.onArenaPointerMove(
                      local: e.localPosition,
                      kind: e.kind,
                    ),
                    onPointerUp: (e) => _game.onArenaPointerUp(
                      pointerId: e.pointer,
                      kind: e.kind,
                      buttons: e.buttons,
                    ),
                    onPointerCancel: (e) => _game.onArenaPointerUp(
                      pointerId: e.pointer,
                      kind: e.kind,
                      buttons: 0,
                    ),
                    child: MouseRegion(
                      onExit: (_) => _game.onPointerExit(),
                      child: GameWidget(game: _game),
                    ),
                  ),
                ),

                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: pad.left,
                      right: pad.right,
                      top: pad.top,
                      bottom: pad.bottom,
                    ),
                    child: ValueListenableBuilder<MatchHudSnapshot?>(
                      valueListenable: _hudN,
                      builder: (context, hud, _) {
                        final timerText = hud?.timerLabel ?? '0:00';
                        final fpsText = hud != null
                            ? '${hud.fps.round()} FPS'
                            : '— FPS';
                        final hp = hud?.playerHp ?? player.stats.health;
                        final maxHp = hud?.playerMaxHp ?? player.stats.health;
                        final slots = heartSlotsFor(maxHp);
                        final bigText = settings.readableText;
                        final timerSize = bigText ? 24.0 : 20.0;
                        final modeChip = _modeChipLabel(
                          mode,
                          hud?.modeTarget ?? modeInfo.target,
                        );
                        // Keep HP strip below pause + timer + fighter row.
                        final touchHpTop = scale.s(scale.isShort ? 92 : 110);
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_game.loadError != null)
                              ColoredBox(
                                color: const Color(0xEE21182E),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 420,
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.all(scale.s(20)),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _game.loadError!,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: SplatikColors.cream,
                                              fontWeight: FontWeight.w800,
                                              fontSize: scale.s(18),
                                            ),
                                          ),
                                          SizedBox(height: scale.s(16)),
                                          FilledButton(
                                            onPressed: () {
                                              _game.controls.releaseAllHeld();
                                              widget.onLeave?.call();
                                              _session.endMatchToMenu();
                                            },
                                            child: const Text('Back to menu'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else if (!_game.isRendererReady)
                              const ColoredBox(
                                color: Color(0xCC21182E),
                                child: Center(
                                  child: SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                      color: SplatikColors.gold,
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              left: scale.s(8),
                              right: scale.s(8),
                              top: scale.s(8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RoundButton(
                                    label: 'Pause',
                                    size: 44,
                                    onPressed: () => _setPaused(true),
                                    child: const IconPause(size: 22),
                                  ),
                                  SizedBox(width: scale.s(8)),
                                  if (net != PlayContext.solo)
                                    ListenableBuilder(
                                      listenable: room,
                                      builder: (context, _) {
                                        final code = room.code;
                                        final ping =
                                            net == PlayContext.guest &&
                                                room.ping > 0
                                            ? ' · ${room.ping}MS'
                                            : '';
                                        return _HudChip(
                                          label:
                                              'LAN · ${code.isNotEmpty ? code : '····'}'
                                              '$ping',
                                        );
                                      },
                                    ),
                                  if (roundLabel.isNotEmpty) ...[
                                    SizedBox(width: scale.s(8)),
                                    _HudChip(label: roundLabel, gold: true),
                                  ],
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            _TimerChip(
                                              time: timerText,
                                              fontSize: timerSize,
                                            ),
                                            SizedBox(width: scale.s(8)),
                                            if (!scale.isShort)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: modeInfo.color,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: SplatikColors.ink,
                                                    width: 3,
                                                  ),
                                                ),
                                                child: Text(
                                                  modeChip,
                                                  style: splatikDisplay(
                                                    fontSize: bigText ? 13 : 11,
                                                    color: SplatikColors.ink,
                                                    fontStyle: FontStyle.normal,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        SizedBox(height: scale.s(6)),
                                        if (mode == ModeId.duoDash)
                                          _DuoDashHud(
                                            scale: scale,
                                            sun: hud?.teamSun ?? 0,
                                            surf: hud?.teamSurf ?? 0,
                                            readable: bigText,
                                          )
                                        else
                                          _FighterStrip(
                                            charId: charId,
                                            scale: scale,
                                            tags: hud?.tagsByChar ?? const {},
                                            alive: hud?.aliveByChar ?? const {},
                                            eliminated:
                                                hud?.eliminatedByChar ??
                                                const {},
                                            mode: mode,
                                          ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: scale.s(scale.isShort ? 88 : 140),
                                    child: Align(
                                      alignment: Alignment.topRight,
                                      child: settings.showFps
                                          ? _HudChip(label: fpsText)
                                          : const SizedBox.shrink(),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Desktop health + key hints (hidden in touch mode — hearts live on TouchControls).
                            if (!showTouch)
                              Positioned(
                                left: scale.s(12),
                                bottom: scale.s(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Panel(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CharacterFrame(
                                            char: player,
                                            size: 52,
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'HEALTH',
                                                style: splatikDisplay(
                                                  fontSize: 11,
                                                  color: SplatikColors.cream
                                                      .withValues(alpha: 0.7),
                                                  fontStyle: FontStyle.normal,
                                                  letterSpacing: 1,
                                                ),
                                              ),
                                              Row(
                                                children: List.generate(slots, (
                                                  i,
                                                ) {
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 2,
                                                        ),
                                                    child: IconHeart(
                                                      size: bigText ? 26 : 22,
                                                      empty: heartSlotEmpty(
                                                        hp,
                                                        i,
                                                      ),
                                                    ),
                                                  );
                                                }),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!scale.isShort) ...[
                                      SizedBox(width: scale.s(10)),
                                      _KeyHint(
                                        keyLabel: 'SPACE',
                                        action: 'ROLL',
                                        ready: hud?.rollReady ?? true,
                                      ),
                                      SizedBox(width: scale.s(6)),
                                      _KeyHint(
                                        keyLabel: 'Q',
                                        action: 'LOB',
                                        ready: hud?.lobReady ?? true,
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                            if (showTouch && !_paused)
                              Positioned.fill(
                                child: TouchControls(
                                  key: ValueKey('touch-$_touchResetToken'),
                                  controls: _game.controls,
                                  hp: hp,
                                  maxHp: maxHp,
                                  rollReady: hud?.rollReady ?? true,
                                  lobReady: hud?.lobReady ?? true,
                                  size:
                                      settings.joystickSize *
                                      (scale.isShort ? 0.92 : 1),
                                  buttonSize: settings.buttonSize,
                                  opacity: settings.controlOpacity,
                                  leftHanded: settings.leftHanded,
                                  hpTop: touchHpTop,
                                  heartScale: bigText ? 1.2 : 1,
                                ),
                              ),

                            if (hud != null)
                              _MatchAnnounce(
                                hud: hud,
                                reducedMotion:
                                    settings.reducedMotion ||
                                    MediaQuery.disableAnimationsOf(context),
                                readable: bigText,
                              ),

                            // Web: map postcard during countdown.
                            if (hud != null && hud.countdown > 0)
                              _MapTitleCard(
                                mapId: hud.mapId,
                                scale: scale,
                                reducedMotion:
                                    settings.reducedMotion ||
                                    MediaQuery.disableAnimationsOf(context),
                              ),

                            // Web: knockdown / spectate copy while waiting to respawn.
                            if (hud != null &&
                                hud.phase == Phase.play &&
                                !hud.playerAlive)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: scale.size.height * 0.28,
                                child: IgnorePointer(
                                  child: _KnockdownCopy(
                                    eliminated: hud.playerEliminated,
                                    respawnIn: hud.respawnIn,
                                    reducedMotion:
                                        settings.reducedMotion ||
                                        MediaQuery.disableAnimationsOf(context),
                                    readable: bigText,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                if (_paused)
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: pad.left,
                        right: pad.right,
                        top: pad.top,
                        bottom: pad.bottom,
                      ),
                      child: _PauseOverlay(
                        modeInfo: modeInfo,
                        net: net,
                        onResume: () => _setPaused(false),
                        onRestart: net == PlayContext.solo ? _restart : null,
                        onLeave: () {
                          _setPaused(false);
                          widget.onLeave?.call();
                        },
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _modeChipLabel(ModeId mode, int target) {
    switch (mode) {
      case ModeId.lastSplash:
        return 'LAST ONE STANDING';
      case ModeId.duoDash:
        return 'FIRST TO $target';
      case ModeId.tagRush:
      case ModeId.onePop:
        return 'FIRST TO $target';
    }
  }
}

/// Web map postcard shown during countdown (`gRU3…frame` bottom 14%).
class _MapTitleCard extends StatelessWidget {
  const _MapTitleCard({
    required this.mapId,
    required this.scale,
    this.reducedMotion = false,
  });

  final MapId mapId;
  final DesignScale scale;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final map = mapById(mapId);
    final card = Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
      decoration: BoxDecoration(
        color: map.frame.main,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 5)),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: map.frame.trim, width: 3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              map.artAsset,
              width: scale.s(72),
              height: scale.s(52),
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
          SizedBox(width: scale.s(10)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              StrokeInkText(
                map.name.toUpperCase(),
                style: splatikDisplay(
                  fontSize: scale.isShort ? 16 : 22,
                  color: Colors.white,
                  fontStyle: FontStyle.italic,
                ),
              ),
              StrokeInkText(
                map.landmarks.join(' · '),
                style: splatikDisplay(fontSize: 11, color: SplatikColors.cream),
              ),
            ],
          ),
        ],
      ),
    );
    final motion = reducedMotion
        ? card
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 220),
            curve: const Cubic(0.23, 1, 0.32, 1),
            builder: (context, t, child) {
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * 12),
                  child: child,
                ),
              );
            },
            child: card,
          );
    return Positioned(
      left: 0,
      right: 0,
      bottom: scale.size.height * 0.14,
      child: IgnorePointer(child: Center(child: motion)),
    );
  }
}

class _KeyHint extends StatelessWidget {
  const _KeyHint({
    required this.keyLabel,
    required this.action,
    required this.ready,
  });

  final String keyLabel;
  final String action;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: ready ? 1 : 0.45,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: SplatikColors.ink2.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: SplatikColors.ink, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              keyLabel,
              style: splatikDisplay(
                fontSize: 11,
                color: SplatikColors.gold,
                fontStyle: FontStyle.normal,
              ),
            ),
            Text(
              action,
              style: splatikDisplay(
                fontSize: 10,
                color: SplatikColors.cream,
                fontStyle: FontStyle.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.modeInfo,
    required this.net,
    required this.onResume,
    required this.onLeave,
    this.onRestart,
  });

  final ModeInfo modeInfo;
  final PlayContext net;
  final VoidCallback onResume;
  final VoidCallback onLeave;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    final isNet = net != PlayContext.solo;
    return ColoredBox(
      color: SplatikColors.ink.withValues(alpha: 0.75),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Panel(
              tone: PanelTone.gold,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StrokeInkText(
                    'PAUSED',
                    textAlign: TextAlign.center,
                    style: splatikDisplay(
                      fontSize: 40,
                      color: SplatikColors.gold,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isNet
                        ? 'The match keeps going for everyone else.'
                        : '${modeInfo.name} · ${modeInfo.rule}',
                    textAlign: TextAlign.center,
                    style: splatikBody(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: SplatikColors.cream.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ArcadeButton(
                    tone: ArcadeTone.gold,
                    size: ArcadeButtonSize.lg,
                    fullWidth: true,
                    onPressed: onResume,
                    child: const Text('RESUME'),
                  ),
                  const SizedBox(height: 10),
                  if (isNet)
                    ArcadeButton(
                      tone: ArcadeTone.red,
                      fullWidth: true,
                      onPressed: onLeave,
                      child: Text(
                        net == PlayContext.host
                            ? 'END FOR EVERYONE'
                            : 'LEAVE ROOM',
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: ArcadeButton(
                            tone: ArcadeTone.blue,
                            fullWidth: true,
                            onPressed: onRestart,
                            child: const Text('RESTART'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ArcadeButton(
                            tone: ArcadeTone.red,
                            fullWidth: true,
                            onPressed: onLeave,
                            child: const Text('LEAVE'),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Text(
                    'WASD move · Mouse aim · Click spray · Space roll · Q lob',
                    textAlign: TextAlign.center,
                    style: splatikBody(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: SplatikColors.cream.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FighterStrip extends StatelessWidget {
  const _FighterStrip({
    required this.charId,
    required this.scale,
    required this.tags,
    required this.alive,
    required this.eliminated,
    required this.mode,
  });

  final CharId charId;
  final DesignScale scale;
  final Map<CharId, int> tags;
  final Map<CharId, bool> alive;
  final Map<CharId, bool> eliminated;
  final ModeId mode;

  @override
  Widget build(BuildContext context) {
    var lead = 0;
    for (final v in tags.values) {
      if (v > lead) lead = v;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: characters.map((c) {
        final isPlayer = c.id == charId;
        final out = eliminated[c.id] == true;
        final dead = alive[c.id] == false;
        final tag = tags[c.id] ?? 0;
        final leader = !out && lead > 0 && tag == lead;
        return Padding(
          padding: EdgeInsets.only(right: scale.s(6)),
          child: Opacity(
            opacity: out || dead ? 0.45 : 1,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(scale.s(10)),
                    border: isPlayer
                        ? Border.all(color: SplatikColors.gold, width: 3)
                        : leader
                        ? Border.all(color: SplatikColors.cream, width: 2)
                        : null,
                  ),
                  child: CharacterFrame(char: c, size: 40),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -6,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: SplatikColors.cream,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: SplatikColors.ink, width: 2),
                      ),
                      child: Text(
                        mode == ModeId.lastSplash && out ? 'OUT' : '$tag',
                        style: splatikDisplay(
                          fontSize: 11,
                          color: SplatikColors.ink,
                          fontStyle: FontStyle.normal,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _DuoDashHud extends StatelessWidget {
  const _DuoDashHud({
    required this.scale,
    required this.sun,
    required this.surf,
    this.readable = false,
  });

  final DesignScale scale;
  final int sun;
  final int surf;
  final bool readable;

  @override
  Widget build(BuildContext context) {
    final size = readable ? 32.0 : 28.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: SplatikColors.ink2.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IconSun(size: 26),
          StrokeInkText(
            '$sun',
            style: splatikDisplay(fontSize: size, color: SplatikColors.gold),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'vs',
              style: splatikBody(
                fontSize: 14,
                color: SplatikColors.cream.withValues(alpha: 0.6),
              ),
            ),
          ),
          StrokeInkText(
            '$surf',
            style: splatikDisplay(fontSize: size, color: SplatikColors.ocean),
          ),
          const IconWave(size: 26),
        ],
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({required this.time, this.fontSize = 20});

  final String time;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: SplatikColors.ink2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 3)),
        ],
      ),
      child: Text(
        time,
        style: splatikDisplay(
          fontSize: fontSize,
          color: SplatikColors.cream,
        ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}

/// Countdown / SPLAT! / win announce with short scale+fade (web Announce).
class _MatchAnnounce extends StatelessWidget {
  const _MatchAnnounce({
    required this.hud,
    required this.reducedMotion,
    required this.readable,
  });

  final MatchHudSnapshot hud;
  final bool reducedMotion;
  final bool readable;

  @override
  Widget build(BuildContext context) {
    String? title;
    String? subtitle;
    Color color = SplatikColors.gold;
    var size = readable ? 104.0 : 96.0;
    if (hud.countdown > 0) {
      title = '${hud.countdown}';
    } else if (hud.showGo) {
      title = 'SPLAT!';
    } else if (hud.phase == Phase.over && hud.winnerLabel != null) {
      title = hud.winnerLabel;
      size = readable ? 52.0 : 48.0;
      if (hud.playerWon) {
        color = SplatikColors.gold;
        subtitle = 'SPLAT-TACULAR!';
      } else {
        color = SplatikColors.pink;
        subtitle = 'SO CLOSE!';
      }
    }
    if (title == null) return const SizedBox.shrink();

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StrokeInkText(
          title,
          textAlign: TextAlign.center,
          style: splatikDisplay(
            fontSize: size,
            color: color,
            fontStyle: FontStyle.italic,
          ),
        ),
        if (subtitle != null)
          StrokeInkText(
            subtitle,
            textAlign: TextAlign.center,
            style: splatikDisplay(
              fontSize: readable ? 22 : 18,
              color: SplatikColors.cream,
            ),
          ),
      ],
    );

    final child = reducedMotion
        ? body
        : TweenAnimationBuilder<double>(
            key: ValueKey(title),
            tween: Tween(begin: 0.82, end: 1),
            duration: const Duration(milliseconds: 220),
            curve: const Cubic(0.23, 1, 0.32, 1),
            builder: (context, t, c) => Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.scale(scale: t, child: c),
            ),
            child: body,
          );

    return Positioned.fill(
      child: IgnorePointer(
        child: Align(alignment: const Alignment(0, -0.12), child: child),
      ),
    );
  }
}

class _KnockdownCopy extends StatelessWidget {
  const _KnockdownCopy({
    required this.eliminated,
    required this.respawnIn,
    required this.reducedMotion,
    required this.readable,
  });

  final bool eliminated;
  final double respawnIn;
  final bool reducedMotion;
  final bool readable;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        StrokeInkText(
          'SPLATTED!',
          textAlign: TextAlign.center,
          style: splatikDisplay(
            fontSize: readable ? 40 : 36,
            color: SplatikColors.pink,
            fontStyle: FontStyle.italic,
          ),
        ),
        StrokeInkText(
          eliminated
              ? 'Spectating the last splatters…'
              : 'Back in ${math.max(1, respawnIn.ceil())}',
          textAlign: TextAlign.center,
          style: splatikDisplay(
            fontSize: readable ? 20 : 18,
            color: SplatikColors.cream,
          ),
        ),
      ],
    );
    if (reducedMotion) return body;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: const Cubic(0.23, 1, 0.32, 1),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 10),
          child: child,
        ),
      ),
      child: body,
    );
  }
}

class _HudChip extends StatelessWidget {
  const _HudChip({required this.label, this.gold = false});

  final String label;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: gold ? SplatikColors.gold : SplatikColors.ink2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 3)),
        ],
      ),
      child: Text(
        label,
        style: splatikDisplay(
          fontSize: 11,
          color: gold ? SplatikColors.ink : SplatikColors.cream,
          fontStyle: FontStyle.normal,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
