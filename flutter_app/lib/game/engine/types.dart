/// SPLATIK match simulation types.
/// Port of `engine.ts` — no Flutter UI.
library;

// ignore_for_file: constant_identifier_names

import '../../data/ids.dart';
import '../../data/models.dart';
import '../terrain/terrain_types.dart';

/// Arena width / height / fighter radius (mirrors `engine.ts` exports).
const double W = 1600;
const double H = 1000;
const double RADIUS = 30;

const double SHOT_SPEED = 920;
const double SHOT_DMG = 25;
const double LOB_DMG = 34;
const double KO_HEAL = 0.5;
const double LOB_RADIUS = 95;
const double COUNTDOWN = 3.4;
const double RESPAWN_ROOT = 0.45;

/// Max A* [findPath] calls per simulation [step] across all bots.
const int pathFindBudgetPerStep = 2;

enum Phase { countdown, play, over }

enum GameEvent { shoot, splat, lob, roll, refill, tag, ko, hurt, win }

enum Control { local, remote, bot }

class PathPoint {
  PathPoint(this.x, this.y);

  double x;
  double y;
}

class FighterAi {
  FighterAi({
    required this.tx,
    required this.ty,
    this.target,
    required this.strafe,
    required this.nextThink,
    required this.aimErr,
    required this.firing,
    required this.refill,
    required this.stuck,
    this.needRepath = false,
    List<PathPoint>? path,
  }) : path = path ?? [];

  double tx;
  double ty;
  CharId? target;
  double strafe;
  double nextThink;
  double aimErr;
  bool firing;
  bool refill;
  double stuck;
  bool needRepath;
  List<PathPoint> path;
}

class Fighter {
  Fighter({
    required this.id,
    required this.isPlayer,
    required this.ctrl,
    required this.name,
    required this.color,
    required this.dark,
    required this.light,
    this.team,
    required this.spawn,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.aim,
    required this.walk,
    required this.hp,
    required this.maxHp,
    required this.paint,
    required this.alive,
    required this.respawnAt,
    required this.eliminated,
    required this.rollUntil,
    required this.rollCdUntil,
    required this.rollDir,
    required this.fireCdUntil,
    required this.lobCdUntil,
    required this.lastShotAt,
    required this.refilling,
    required this.hitFlashUntil,
    required this.shieldUntil,
    required this.hitAt,
    required this.koAt,
    required this.spawnedAt,
    required this.lastLobAt,
    required this.firing,
    required this.speed,
    required this.range,
    required this.fireRate,
    required this.tags,
    required this.splats,
    required this.shots,
    required this.hits,
    required this.kos,
    required this.face,
    required this.ai,
  });

  final CharId id;
  final bool isPlayer;

  /// Mutable so mid-match LAN disconnect can hand the slot to a bot.
  Control ctrl;
  final String name;
  final String color;
  final String dark;
  final String light;
  final Team? team;
  final int spawn;
  double x;
  double y;
  double vx;
  double vy;
  double aim;
  double walk;
  double hp;
  final double maxHp;
  double paint;
  bool alive;
  double respawnAt;
  bool eliminated;
  double rollUntil;
  double rollCdUntil;
  double rollDir;
  double fireCdUntil;
  double lobCdUntil;
  double lastShotAt;
  bool refilling;
  double hitFlashUntil;
  double shieldUntil;
  double hitAt;
  double koAt;
  double spawnedAt;
  double lastLobAt;
  bool firing;
  final double speed;
  final double range;
  final double fireRate;
  int tags;
  int splats;
  int shots;
  int hits;
  int kos;
  int face;
  FighterAi ai;
}

class Shot {
  int id = 0;
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  CharId owner = CharId.mango;
  Team? team;
  String color = '';
  double dist = 0;
  double max = 0;
}

class Lob {
  int id = 0;
  double x0 = 0;
  double y0 = 0;
  double x1 = 0;
  double y1 = 0;
  double t = 0;
  double dur = 0;
  CharId owner = CharId.mango;
  Team? team;
  String color = '';
}

class Particle {
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double life = 0;
  double max = 0;
  String color = '';
  double size = 0;
}

class Floater {
  double x = 0;
  double y = 0;
  String text = '';
  String color = '';
  double life = 0;
}

class PaintSplat {
  double x = 0;
  double y = 0;
  double r = 0;
  String color = '';
  double seed = 0;
}

class Input {
  const Input({
    required this.moveX,
    required this.moveY,
    this.aim,
    this.aimDist,
    required this.firing,
    required this.roll,
    required this.lob,
    required this.refill,
  });

  static const idle = Input(
    moveX: 0,
    moveY: 0,
    aim: null,
    aimDist: null,
    firing: false,
    roll: false,
    lob: false,
    refill: false,
  );

  final double moveX;
  final double moveY;
  final double? aim;
  final double? aimDist;
  final bool firing;
  final bool roll;
  final bool lob;
  final bool refill;
}

class Intent {
  const Intent({
    required this.mx,
    required this.my,
    required this.aim,
    required this.fire,
    required this.roll,
    required this.lob,
    required this.refill,
    required this.lobX,
    required this.lobY,
  });

  final double mx;
  final double my;
  final double aim;
  final bool fire;
  final bool roll;
  final bool lob;
  final bool refill;
  final double lobX;
  final double lobY;
}

class WinnerInfo {
  const WinnerInfo({required this.ids, required this.label});

  final List<CharId> ids;
  final String label;
}

class NetEvent {
  NetEvent({this.id, required this.e, this.victim});

  CharId? id;
  GameEvent e;
  CharId? victim;
}

class Burst {
  Burst({
    required this.x,
    required this.y,
    required this.color,
    required this.n,
    required this.speed,
  });

  final double x;
  final double y;
  final String color;
  final int n;
  final double speed;
}

class Outbox {
  Outbox() : splats = [], bursts = [], floaters = [], events = [];

  final List<PaintSplat> splats;
  final List<Burst> bursts;
  final List<Floater> floaters;
  final List<NetEvent> events;
}

class RosterEntry {
  const RosterEntry({
    required this.charId,
    required this.name,
    required this.ctrl,
  });

  final CharId charId;
  final String name;
  final Control ctrl;
}

class SkillParams {
  const SkillParams({
    required this.aimErr,
    required this.think,
    required this.fire,
    required this.dodge,
    required this.lob,
    required this.speed,
  });

  final double aimErr;
  final double think;
  final double fire;
  final double dodge;
  final double lob;
  final double speed;
}

const Map<Difficulty, SkillParams> skillByDifficulty = {
  Difficulty.easy: SkillParams(
    aimErr: 0.40,
    think: 0.65,
    fire: 0.45,
    dodge: 0,
    lob: 0.08,
    speed: 0.78,
  ),
  Difficulty.normal: SkillParams(
    aimErr: 0.15,
    think: 0.36,
    fire: 0.82,
    dodge: 0.25,
    lob: 0.3,
    speed: 0.93,
  ),
  Difficulty.hard: SkillParams(
    aimErr: 0.06,
    think: 0.2,
    fire: 1,
    dodge: 0.7,
    lob: 0.5,
    speed: 1,
  ),
  Difficulty.insane: SkillParams(
    aimErr: 0.03,
    think: 0.12,
    fire: 1.1,
    dodge: 0.9,
    lob: 0.65,
    speed: 1.06,
  ),
};

class GameState {
  GameState({
    required this.map,
    required this.terrain,
    required this.mode,
    required this.difficulty,
    required this.fighters,
    required this.shots,
    required this.lobs,
    required this.particles,
    required this.floaters,
    required this.pendingSplats,
    required this.time,
    required this.duration,
    required this.phase,
    required this.overAt,
    required this.target,
    required this.teamScore,
    this.winner,
    required this.shake,
    required this.events,
    required this.lite,
    this.maxParticles = 96,
    this.maxFloaters = 24,
    this.outbox,
    required this.seq,
    required this.random,
    required this.pools,
    this.pathBudget = pathFindBudgetPerStep,
  });

  final ArenaMap map;
  final Terrain terrain;
  final ModeId mode;
  final Difficulty difficulty;
  final List<Fighter> fighters;
  List<Shot> shots;
  List<Lob> lobs;
  List<Particle> particles;
  List<Floater> floaters;
  List<PaintSplat> pendingSplats;
  double time;
  final double duration;
  Phase phase;
  double overAt;
  final int target;
  TeamScore teamScore;
  WinnerInfo? winner;
  double shake;
  List<GameEvent> events;

  /// Visual FX budget only (fewer particles); never changes combat rules.
  bool lite;

  /// Soft cap enforced in [updateFx] from the active graphics profile.
  int maxParticles;
  int maxFloaters;
  Outbox? outbox;
  int seq;
  final RandomSource random;
  final EngineObjectPools pools;

  /// Remaining [findPath] budget for the current [step]; reset each tick.
  int pathBudget;
}

/// Injectable RNG (defaults to [Random] from dart:math in [createGame]).
abstract class RandomSource {
  double nextDouble();
}

/// Object pool facade (implemented by [EnginePools] in `pools.dart`).
abstract class EngineObjectPools {
  Shot takeShot();
  void recycleShot(Shot s);
  Lob takeLob();
  void recycleLob(Lob l);
  Particle takeParticle();
  void recycleParticle(Particle p);
  Floater takeFloater();
  void recycleFloater(Floater f);
  PaintSplat takePaintSplat();
  void recyclePaintSplat(PaintSplat s);
}
