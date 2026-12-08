import 'dart:math' as math;

import 'dart:ui' show PointerDeviceKind;

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/errors/user_messages.dart';
import '../core/logging/app_logger.dart';
import '../core/logging/diagnostic_journal.dart';
import '../core/platform/platform_info.dart';
import '../core/platform/window_service.dart';
import '../data/game_content.dart';
import '../networking/netsync.dart';
import '../networking/room_session.dart';
import '../networking/room_types.dart';
import '../services/audio_service.dart';
import '../state/splatik_session.dart';
import 'audio/match_sfx.dart';
import 'engine/engine.dart';
import 'input/match_controls.dart';
import 'perf/perf.dart';
import 'render/arena_renderer.dart';
import 'terrain/terrain.dart';

/// Flame host: fixed-timestep simulation + HD sprite / map render.
class SplatikGame extends FlameGame {
  SplatikGame({
    required this.charId,
    required this.mapId,
    required this.mode,
    required this.difficulty,
    required this.nickname,
    this.playContext = PlayContext.solo,
    this.room,
    this.matchStart,
    this.settings = defaultSettings,
    this.onHud,
    this.onMatchEnd,
    this.onLanLost,
    this.onTogglePause,
    this.audio,
  });

  final CharId charId;
  final MapId mapId;
  final ModeId mode;
  final Difficulty difficulty;
  final String nickname;
  final PlayContext playContext;
  final RoomSession? room;
  final MatchStart? matchStart;
  SplatikSettings settings;
  final void Function(MatchHudSnapshot hud)? onHud;
  final void Function(MatchResult result)? onMatchEnd;
  final VoidCallback? onLanLost;
  final VoidCallback? onTogglePause;
  final AudioService? audio;

  late GameState state;
  late ArenaRenderer renderer;
  final FixedTimestep clock = FixedTimestep();
  final MatchControls controls = MatchControls();
  final Camera2D arenaCam = Camera2D();
  final AutoGraphicsController _autoGfx = AutoGraphicsController();
  final PerfSampler frameSampler = PerfSampler();
  GraphicsQuality quality = GraphicsQuality.high;

  bool matchPaused = false;
  bool _finished = false;
  bool _disposed = false;
  bool _suspended = false;
  bool _lanLostFired = false;

  /// Non-PII message when match boot/warm fails (Phase 23).
  String? loadError;

  double _fps = 0;
  int _frames = 0;
  double _fpsWindow = 0;
  double _hudAt = 0;
  final Stopwatch _frameSw = Stopwatch();
  int _lastCountdownAnnounced = -999;
  double _displayScale = 1.0;

  RemoteInputs? _remote;
  GuestSync? _guest;
  VoidCallback? _offGame;
  VoidCallback? _offPeerDrop;
  final Map<String, CharId> _byPeer = {};
  double _snapAt = 0;
  double _sentAt = 0;
  bool _rolled = false;
  bool _lobbed = false;
  Snapshot? _pendingGuestSnap;
  Size _viewSize = Size.zero;
  final Stopwatch _monoSw = Stopwatch()..start();

  double get fps => _fps;
  GameState get game => state;
  bool get isLan =>
      playContext == PlayContext.host || playContext == PlayContext.guest;
  bool get isRendererReady {
    if (_disposed) return false;
    try {
      return renderer.isReady;
    } catch (_) {
      return false;
    }
  }

  @override
  Color backgroundColor() => mapById(mapId).edge;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    try {
      loadError = null;
      await _boot();
    } catch (e, st) {
      loadError = UserMessages.matchLoadFailed;
      DiagnosticJournal.instance.crumb('match_load_failed');
      appLog.e('Match boot failed', e, st);
      try {
        _tearDownLan();
        controls.releaseAllHeld();
      } catch (_) {}
    }
  }

  List<RosterEntry> _rosterFromMatch(MatchStart match) {
    final mePeer = playContext == PlayContext.host ? 'host' : (room?.me ?? '');
    final roster = match.roster
        .map(
          (pl) => RosterEntry(
            charId: pl.charId,
            name: pl.name,
            ctrl: pl.peer == mePeer ? Control.local : Control.remote,
          ),
        )
        .toList();
    if (match.botsFill || match.mode == ModeId.duoDash) {
      for (final c in characters) {
        if (roster.length >= 4) break;
        if (!roster.any((e) => e.charId == c.id)) {
          roster.add(
            RosterEntry(charId: c.id, name: c.name, ctrl: Control.bot),
          );
        }
      }
    }
    return roster;
  }

  void _applyQuality(GraphicsQuality q) {
    quality = q;
    clock.maxSteps = q.maxCatchUpSteps;
    state
      ..lite = q.lite
      ..maxParticles = q.maxParticles
      ..maxFloaters = q.maxFloaters;
  }

  Iterable<CharId> _rosterCharIds(List<RosterEntry>? roster) {
    if (roster != null && roster.isNotEmpty) {
      return roster.map((e) => e.charId).toSet();
    }
    // Solo: warm only fighters that exist in the match, not every sheet.
    return state.fighters.map((f) => f.id).toSet();
  }

  Future<void> _boot() async {
    _tearDownLan();
    // Keep terrain cache across rematches of the same map (cleared on dispose).
    final match = matchStart;
    final roster = match != null ? _rosterFromMatch(match) : null;
    final bootMap = match?.mapId ?? mapId;
    final bootMode = match?.mode ?? mode;
    final bootDiff = match?.difficulty ?? difficulty;
    final initialQ = GraphicsQuality.resolve(settings.graphics);
    _autoGfx
      ..enabled = settings.graphics == GraphicsPreset.auto
      ..reset(initialQ);
    state = createGame(
      CreateGameOptions(
        charId: charId,
        mapId: bootMap,
        mode: bootMode,
        difficulty: bootDiff,
        nickname: nickname,
        host: playContext == PlayContext.host,
        roster: roster,
        lite: initialQ.lite,
      ),
    );
    _applyQuality(initialQ);
    if (match != null) {
      _byPeer
        ..clear()
        ..addEntries(match.roster.map((pl) => MapEntry(pl.peer, pl.charId)));
    }
    if (isLan && room != null) {
      _remote = playContext == PlayContext.host ? RemoteInputs() : null;
      _guest = playContext == PlayContext.guest ? GuestSync(state) : null;
      _offGame = room!.onGame(_onLanGame);
      if (playContext == PlayContext.host) {
        _offPeerDrop = room!.onPeerDropped(_onHostPeerDropped);
      }
    }
    renderer = ArenaRenderer(state.map)..bindPools(state.pools);
    await renderer.warm(chars: _rosterCharIds(roster));
    final me = myFighter(state);
    arenaCam
      ..x = me.x
      ..y = me.y;
    clock.reset();
    controls.clear();
    frameSampler.clear();
    _finished = false;
    matchPaused = false;
    _suspended = false;
    _snapAt = 0;
    _sentAt = 0;
    _rolled = false;
    _lobbed = false;
    _lastCountdownAnnounced = -999;
    _displayScale = GraphicsQuality.resolve(settings.graphics).renderScale;
  }

  void _onLanGame(Object? payload, String from) {
    if (payload is InputMsg && playContext == PlayContext.host) {
      final id = _byPeer[from];
      if (id != null) {
        _remote?.receive(id, payload);
      }
    } else if (payload is Snapshot && _guest != null) {
      // Coalesce to one apply per rendered frame; merge FX so paint is not lost.
      _pendingGuestSnap = mergeSnapshotFx(payload, _pendingGuestSnap);
    }
  }

  void _onHostPeerDropped(String peer) {
    final id = _byPeer.remove(peer);
    if (id == null) return;
    _remote?.drop(id);
    for (final f in state.fighters) {
      if (f.id == id && f.ctrl == Control.remote) {
        // Hand the slot to a bot so stuck remote input cannot linger.
        f.ctrl = Control.bot;
        f.firing = false;
      }
    }
  }

  void _guestEvent(NetEvent e) {
    final me = myFighter(state);
    if (e.e == GameEvent.splat || e.e == GameEvent.win) {
      playGameEvents(audio, [e.e]);
      return;
    }
    if (e.e == GameEvent.tag) {
      if (e.id == me.id) {
        playGameEvents(audio, [GameEvent.tag]);
        state.shake = 12;
      } else {
        playGameEvents(audio, [GameEvent.ko]);
        if (e.victim == me.id) state.shake = 12;
      }
      return;
    }
    if (e.id != me.id) return;
    if (e.e == GameEvent.roll) return;
    if (e.e == GameEvent.hurt) state.shake = math.max(state.shake, 6);
    playGameEvents(audio, [e.e]);
  }

  void _tearDownLan() {
    _offGame?.call();
    _offGame = null;
    _offPeerDrop?.call();
    _offPeerDrop = null;
    _remote = null;
    _guest = null;
    _pendingGuestSnap = null;
    _byPeer.clear();
  }

  double _monoMs() => _monoSw.elapsedMicroseconds / 1000.0;

  /// Fresh match without recreating the FlameGame widget tree.
  Future<void> restart() async {
    try {
      // Recycle paint into the outgoing pool before abandoning GameState (Phase 15).
      if (!_disposed) {
        renderer.recycleBakedInto(state.pools);
        renderer.trimLabelCache();
      }
      renderer.dispose();
      loadError = null;
      await _boot();
    } catch (e, st) {
      loadError = UserMessages.matchLoadFailed;
      DiagnosticJournal.instance.crumb('match_restart_failed');
      appLog.e('Match restart failed', e, st);
      try {
        _tearDownLan();
        controls.releaseAllHeld();
      } catch (_) {}
    }
  }

  /// Trim transient caches under memory pressure (keeps atlases warm).
  void trimTransientCaches() {
    if (_disposed) return;
    renderer.trimLabelCache();
  }

  void setPaused(bool value) {
    matchPaused = value;
  }

  void applySettings(SplatikSettings next) {
    settings = next;
    _autoGfx.enabled = next.graphics == GraphicsPreset.auto;
    if (!_autoGfx.enabled) {
      _applyQuality(GraphicsQuality.resolve(next.graphics));
    }
  }

  /// App suspension / background.
  ///
  /// Solo: freeze simulation (`_suspended`).
  /// LAN (`keepLanAlive`): release inputs but keep sim/net ticking so peers
  /// do not trip silence disconnects while shade/Alt-Tab is up (Phase 17).
  void onAppSuspended({bool keepLanAlive = false}) {
    onFocusLost();
    clock.reset();
    if (keepLanAlive && isLan) {
      _suspended = false;
    } else {
      _suspended = true;
    }
  }

  void onAppResumed() {
    _suspended = false;
    clock.reset();
    // Avoid false LAN drop after brief background.
    _guest?.noteActivity();
  }

  /// OS memory pressure — trim caches and step graphics down one tier.
  void onMemoryPressure() {
    trimTransientCaches();
    if (_autoGfx.enabled) {
      _applyQuality(_autoGfx.forceDown());
    } else if (quality.rank > 0) {
      _applyQuality(GraphicsQuality.byRank(quality.rank - 1));
    } else {
      _applyQuality(GraphicsQuality.battery);
    }
  }

  bool get isSuspended => _suspended;

  /// Keyboard routing from the Flutter focus wrapper.
  KeyEventResult handleKeyEvent(KeyEvent event) {
    if (_disposed) return KeyEventResult.ignored;
    if (event is KeyDownEvent) {
      final k = event.logicalKey;
      if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyP) {
        onTogglePause?.call();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.f11 && PlatformInfo.isWindows) {
        // Fire-and-forget; WindowService no-ops off Windows.
        // ignore: unawaited_futures
        const WindowService().toggleFullscreen();
        return KeyEventResult.handled;
      }
    }
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      controls.onKeyDown(event);
      return KeyEventResult.handled;
    }
    if (event is KeyUpEvent) {
      controls.onKeyUp(event);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void onPointerHover(Offset local) => controls.setMouse(local, active: true);

  void onArenaPointerDown({
    required Offset local,
    required int pointerId,
    required PointerDeviceKind kind,
    required int buttons,
  }) {
    if (kind != PointerDeviceKind.mouse) {
      controls.preferTouchUi = true;
      return;
    }
    controls.setMouse(local, active: true);
    if (matchPaused) return;
    // Primary = spray, secondary = lob edge (web parity).
    if (buttons & 0x01 != 0) controls.pressFire(pointerId);
    if (buttons & 0x02 != 0) controls.pressLobEdge();
  }

  void onArenaPointerMove({
    required Offset local,
    required PointerDeviceKind kind,
  }) {
    if (kind != PointerDeviceKind.mouse) return;
    controls.setMouse(local, active: true);
  }

  void onArenaPointerUp({
    required int pointerId,
    required PointerDeviceKind kind,
    required int buttons,
  }) {
    if (kind != PointerDeviceKind.mouse) return;
    controls.releaseFire(pointerId);
    // If no buttons remain, keep aim from last hover position.
  }

  void onPointerExit() {
    controls.firePointers.clear();
    controls.setMouse(null, active: false);
  }

  void onFocusLost() => controls.releaseAllHeld();

  @override
  void update(double dt) {
    super.update(dt);
    if (_disposed) return;

    _frameSw
      ..reset()
      ..start();

    // After suspension, ignore a large hitch so we do not burst catch-up steps.
    final capped = _suspended ? 0.0 : math.min(0.05, dt);
    if (_suspended) {
      _frameSw.stop();
      return;
    }

    _frames += 1;
    _fpsWindow += capped;
    if (_fpsWindow >= 0.5) {
      _fps = _frames / _fpsWindow;
      _frames = 0;
      _fpsWindow = 0;
      if (_autoGfx.enabled) {
        _applyQuality(_autoGfx.tick(fps: _fps, dt: 0.5));
      }
    }

    if (!isLoaded || !hasLayout) {
      _frameSw.stop();
      return;
    }
    _viewSize = Size(size.x, size.y);
    final view = _viewSize;
    if (view.width <= 0 || view.height <= 0) {
      _frameSw.stop();
      return;
    }
    final base = math.min(view.width / 1300, view.height / 820);
    final zoom = math.min(
      1.1,
      math.max(base, (math.min(view.width, view.height) / 720) * 0.8),
    );
    // Soft-lerp renderScale so Auto graphics does not pop framing mid-match.
    final targetScale = quality.renderScale;
    _displayScale +=
        (targetScale - _displayScale) * math.min(1.0, capped * 5.0);
    arenaCam.zoom = zoom * _displayScale;

    final me = myFighter(state);
    // Solo pause freezes sim; LAN pause is local-only (match continues).
    final simLive = !matchPaused || isLan;
    if (simLive) {
      final input = controls.sample(
        cam: arenaCam,
        view: view,
        playerX: me.x,
        playerY: me.y,
        live: !matchPaused,
      );
      // Edges (roll/lob) apply on the first fixed substep only so hitch catch-up
      // does not replay one-shots; held fire/move/aim continue every substep.
      final held = Input(
        moveX: input.moveX,
        moveY: input.moveY,
        aim: input.aim,
        aimDist: input.aimDist,
        firing: input.firing,
        roll: false,
        lob: false,
        refill: input.refill,
      );
      final now = _monoMs();

      if (_guest != null && room != null) {
        if (!_lanLostFired && _guest!.silence() > 6) {
          _lanLostFired = true;
          onLanLost?.call();
        }
        final pending = _pendingGuestSnap;
        if (pending != null) {
          _pendingGuestSnap = null;
          _guest!.rtt = math.max(0.005, (room?.ping ?? 30) / 1000);
          _guest!.apply(pending, _guestEvent);
        }
        final live = !matchPaused;
        var local = input;
        if (!live) {
          local = Input(
            moveX: 0,
            moveY: 0,
            aim: input.aim,
            aimDist: input.aimDist,
            firing: false,
            roll: false,
            lob: false,
            refill: false,
          );
        }
        if (input.roll) _rolled = true;
        if (input.lob) _lobbed = true;
        var guestFirst = true;
        clock.advance(capped, (fixedDt) {
          final stepIn = guestFirst
              ? local
              : Input(
                  moveX: local.moveX,
                  moveY: local.moveY,
                  aim: local.aim,
                  aimDist: local.aimDist,
                  firing: local.firing,
                  roll: false,
                  lob: false,
                  refill: local.refill,
                );
          guestFirst = false;
          _guest!.frame(fixedDt, me, stepIn);
        });
        if (now - _sentAt > 1000 / 40 || _rolled || _lobbed) {
          room!.sendGame(
            _guest!.input(
              local,
              rolled: _rolled && live,
              lobbed: _lobbed && live,
            ),
          );
          _sentAt = now;
          _rolled = false;
          _lobbed = false;
        }
        playGameEvents(audio, state.events);
        state.events.clear();
      } else {
        var first = true;
        clock.advance(capped, (fixedDt) {
          step(state, fixedDt, first ? input : held, _remote?.inputs);
          first = false;
        });
        _remote?.consumed();
        if (playContext == PlayContext.host && room != null) {
          if (now - _snapAt >= 1000 / snapHz) {
            _snapAt = now;
            room!.sendGame(makeSnapshot(state));
          }
        }
        playGameEvents(audio, state.events);
        state.events.clear();
      }

      if (state.phase == Phase.over &&
          !_finished &&
          state.time - state.overAt > 1.8) {
        _finished = true;
        if (playContext == PlayContext.host && room != null) {
          room!.sendGame(makeSnapshot(state));
        }
        onMatchEnd?.call(buildResult(state));
      }
    }

    Fighter focus = me;
    if (!me.alive) {
      for (final f in state.fighters) {
        if (f.alive) {
          focus = f;
          break;
        }
      }
    }
    arenaCam.follow(
      focus,
      view.width,
      view.height,
      capped,
      reducedMotion: settings.reducedMotion,
    );

    _tickCountdownSfx();

    _hudAt += capped;
    if (_hudAt >= 0.1) {
      _hudAt = 0;
      onHud?.call(MatchHudSnapshot.from(state, fps: _fps));
    }

    _frameSw.stop();
    frameSampler.recordStopwatch(_frameSw);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_disposed) return;
    final view = _viewSize.width > 0 ? _viewSize : Size(size.x, size.y);
    if (settings.reducedMotion) state.shake = 0;
    final q = quality;
    renderer.draw(
      canvas,
      state,
      arenaCam,
      view,
      opts: DrawOpts(
        shapeMarkers: settings.shapeMarkers,
        highContrast: settings.highContrast,
        aimLine: controls.mouseAim || controls.touchAiming,
        reducedMotion: settings.reducedMotion,
        filterQuality: q.filterQuality,
        usePaintSaveLayer: q.usePaintSaveLayer,
        detailedFloaters: q.detailedFloaters,
        cullEntities: q.cullEntities,
      ),
      alpha: clock.alpha,
    );

    // Countdown / win announce is a Flutter overlay (Phase 16 motion + a11y).
  }

  void _tickCountdownSfx() {
    final cd = countdownValue(state);
    final go = state.phase == Phase.countdown && state.time >= -0.4 && cd <= 0;
    if (cd > 0 && cd != _lastCountdownAnnounced) {
      _lastCountdownAnnounced = cd;
      audio?.countdown();
    } else if (go && _lastCountdownAnnounced != 0) {
      _lastCountdownAnnounced = 0;
      audio?.countdown(go: true);
    } else if (state.phase == Phase.play && _lastCountdownAnnounced != -1) {
      _lastCountdownAnnounced = -1;
    }
  }

  @override
  void onRemove() {
    _disposeResources();
    super.onRemove();
  }

  void _disposeResources() {
    if (_disposed) return;
    _disposed = true;
    _tearDownLan();
    controls.clear();
    // Return paint to pools before dropping the GameState reference.
    try {
      renderer.recycleBakedInto(state.pools);
    } catch (_) {
      // state may not be initialized if load failed early.
    }
    renderer.dispose();
    clearTerrainCache();
    // Atlases are cached globally; keep them warm across rematches.
  }
}

/// Lightweight HUD mirror so Flutter widgets refresh without reading Flame every build.
class MatchHudSnapshot {
  const MatchHudSnapshot({
    required this.phase,
    required this.timeLeftSec,
    required this.countdown,
    required this.fps,
    required this.playerHp,
    required this.playerMaxHp,
    required this.rollReady,
    required this.lobReady,
    required this.tagsByChar,
    required this.aliveByChar,
    required this.eliminatedByChar,
    required this.teamSun,
    required this.teamSurf,
    required this.winnerLabel,
    required this.mode,
    required this.modeTarget,
    required this.mapId,
    required this.playerAlive,
    required this.playerEliminated,
    required this.respawnIn,
    required this.playerWon,
    required this.showGo,
  });

  final Phase phase;
  final double timeLeftSec;
  final int countdown;
  final double fps;
  final double playerHp;
  final double playerMaxHp;
  final bool rollReady;
  final bool lobReady;
  final Map<CharId, int> tagsByChar;
  final Map<CharId, bool> aliveByChar;
  final Map<CharId, bool> eliminatedByChar;
  final int teamSun;
  final int teamSurf;
  final String? winnerLabel;
  final ModeId mode;
  final int modeTarget;
  final MapId mapId;
  final bool playerAlive;
  final bool playerEliminated;
  final double respawnIn;
  final bool playerWon;
  final bool showGo;

  factory MatchHudSnapshot.from(GameState g, {required double fps}) {
    final me = myFighter(g);
    final t = g.time;
    final cd = countdownValue(g);
    return MatchHudSnapshot(
      phase: g.phase,
      timeLeftSec: timeLeft(g),
      countdown: cd,
      fps: fps,
      playerHp: me.hp,
      playerMaxHp: me.maxHp,
      rollReady: t >= me.rollCdUntil && t >= me.rollUntil,
      lobReady: t >= me.lobCdUntil,
      tagsByChar: {for (final f in g.fighters) f.id: f.tags},
      aliveByChar: {for (final f in g.fighters) f.id: f.alive},
      eliminatedByChar: {for (final f in g.fighters) f.id: f.eliminated},
      teamSun: g.teamScore.sun,
      teamSurf: g.teamScore.surf,
      winnerLabel: g.winner?.label,
      mode: g.mode,
      modeTarget: g.target,
      mapId: g.map.id,
      playerAlive: me.alive,
      playerEliminated: me.eliminated,
      respawnIn: me.alive ? 0 : math.max(0, me.respawnAt - t),
      playerWon: g.winner?.ids.contains(me.id) ?? false,
      showGo: g.phase == Phase.countdown && t >= -0.4 && cd <= 0,
    );
  }

  String get timerLabel {
    final t = timeLeftSec.ceil().clamp(0, 9999);
    final m = t ~/ 60;
    final s = t % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// Equality for Flutter chrome (quantized) — skips no-op HUD rebuilds.
  bool visuallyEquals(MatchHudSnapshot o) {
    if (identical(this, o)) return true;
    if (phase != o.phase ||
        countdown != o.countdown ||
        timerLabel != o.timerLabel ||
        fps.round() != o.fps.round() ||
        rollReady != o.rollReady ||
        lobReady != o.lobReady ||
        teamSun != o.teamSun ||
        teamSurf != o.teamSurf ||
        winnerLabel != o.winnerLabel ||
        mode != o.mode ||
        modeTarget != o.modeTarget ||
        mapId != o.mapId ||
        playerAlive != o.playerAlive ||
        playerEliminated != o.playerEliminated ||
        playerWon != o.playerWon ||
        showGo != o.showGo) {
      return false;
    }
    if (_hearts(playerHp, playerMaxHp) != _hearts(o.playerHp, o.playerMaxHp)) {
      return false;
    }
    if (!playerAlive && respawnIn.ceil() != o.respawnIn.ceil()) {
      return false;
    }
    if (tagsByChar.length != o.tagsByChar.length) return false;
    for (final e in tagsByChar.entries) {
      if (o.tagsByChar[e.key] != e.value) return false;
      if (aliveByChar[e.key] != o.aliveByChar[e.key]) return false;
      if (eliminatedByChar[e.key] != o.eliminatedByChar[e.key]) return false;
    }
    return true;
  }

  static int _hearts(double hp, double maxHp) {
    if (maxHp <= 0) return 0;
    final slots = (maxHp / 25).round().clamp(1, 8);
    var n = 0;
    for (var i = 0; i < slots; i++) {
      if (hp > i * 25) n++;
    }
    return n;
  }
}

/// Publishes HUD snapshots only when [MatchHudSnapshot.visuallyEquals] fails.
class MatchHudNotifier extends ValueNotifier<MatchHudSnapshot?> {
  MatchHudNotifier() : super(null);

  void publish(MatchHudSnapshot next) {
    final prev = value;
    if (prev != null && prev.visuallyEquals(next)) return;
    value = next;
  }
}
