// SPLATIK match simulation: movement, unlimited paint, rolls, lobs, bots and scoring.
// There is no ammo meter: fire rate and the lob cooldown are the only limits on shooting.
import { CHARACTERS, charById, mapById, modeById } from '../../shared/splatik/data'
import type { CharId, MapId, ModeId, Difficulty, MatchResult, ArenaMap } from '../../shared/splatik/data'
import { buildTerrain, moveFeet, blocksPaint, paintLine, walkLine, nearestFree, findPath, feetFit } from '../../shared/splatik/terrain'
import type { Terrain } from '../../shared/splatik/terrain'

export const W = 1600
export const H = 1000
export const RADIUS = 30
const SHOT_SPEED = 920
const SHOT_DMG = 25
const LOB_DMG = 34
/** Share of max health a fighter wins back for each opponent they knock out. */
const KO_HEAL = 0.5
const LOB_RADIUS = 95
const COUNTDOWN = 3.4
/** Seconds a respawning fighter stays put while the respawn animation plays. */
const RESPAWN_ROOT = 0.45

export type Team = 'sun' | 'surf'
export type Phase = 'countdown' | 'play' | 'over'
export type GameEvent = 'shoot' | 'splat' | 'lob' | 'roll' | 'refill' | 'tag' | 'ko' | 'hurt' | 'win'

/** Who drives a fighter: this device, another device over LAN, or the computer. */
export type Control = 'local' | 'remote' | 'bot'

export interface Fighter {
  id: CharId; isPlayer: boolean; ctrl: Control; name: string; color: string; dark: string; light: string
  team?: Team; spawn: number
  x: number; y: number; vx: number; vy: number
  aim: number; walk: number
  hp: number; maxHp: number; paint: number
  alive: boolean; respawnAt: number; eliminated: boolean
  rollUntil: number; rollCdUntil: number; rollDir: number
  fireCdUntil: number; lobCdUntil: number; lastShotAt: number
  refilling: boolean; hitFlashUntil: number; shieldUntil: number
  /** Animation cues: when the last hit, knockout, respawn and lob happened, and whether the trigger is held. */
  hitAt: number; koAt: number; spawnedAt: number; lastLobAt: number; firing: boolean
  speed: number; range: number; fireRate: number
  tags: number; splats: number; shots: number; hits: number; kos: number
  /** Which way the sprite faces: 1 right, -1 left. Turns only when aim clearly crosses over. */
  face: number
  ai: { tx: number; ty: number; target: CharId | null; strafe: number; nextThink: number; aimErr: number; firing: boolean; refill: boolean; stuck: number; path: { x: number; y: number }[] }
}
export interface Shot { id: number; x: number; y: number; vx: number; vy: number; owner: CharId; team?: Team; color: string; dist: number; max: number }
export interface Lob { id: number; x0: number; y0: number; x1: number; y1: number; t: number; dur: number; owner: CharId; team?: Team; color: string }
export interface Particle { x: number; y: number; vx: number; vy: number; life: number; max: number; color: string; size: number }
export interface Floater { x: number; y: number; text: string; color: string; life: number }
export interface PaintSplat { x: number; y: number; r: number; color: string; seed: number }

export interface Input {
  moveX: number; moveY: number
  aim: number | null
  aimDist: number | null
  firing: boolean; roll: boolean; lob: boolean; refill: boolean
}

export interface Game {
  map: ArenaMap; terrain: Terrain; mode: ModeId; difficulty: Difficulty
  fighters: Fighter[]; shots: Shot[]; lobs: Lob[]; particles: Particle[]; floaters: Floater[]
  pendingSplats: PaintSplat[]
  time: number; duration: number; phase: Phase; overAt: number
  target: number; teamScore: { sun: number; surf: number }
  winner: { ids: CharId[]; label: string } | null
  shake: number
  events: GameEvent[]
  lite: boolean
  /** On a LAN host: everything that happened since the last snapshot, for the guests to replay. */
  outbox: Outbox | null
  seq: number
}

export interface NetEvent { id?: CharId; e: GameEvent; victim?: CharId }
export interface Burst { x: number; y: number; color: string; n: number; speed: number }
export interface Outbox { splats: PaintSplat[]; bursts: Burst[]; floaters: Floater[]; events: NetEvent[] }
export interface RosterEntry { charId: CharId; name: string; ctrl: Control }

const SKILL: Record<Difficulty, { aimErr: number; think: number; fire: number; dodge: number; lob: number; speed: number }> = {
  easy: { aimErr: 0.40, think: 0.65, fire: 0.45, dodge: 0, lob: 0.08, speed: 0.78 },
  normal: { aimErr: 0.15, think: 0.36, fire: 0.82, dodge: 0.25, lob: 0.3, speed: 0.93 },
  hard: { aimErr: 0.06, think: 0.2, fire: 1, dodge: 0.7, lob: 0.5, speed: 1 },
  insane: { aimErr: 0.03, think: 0.12, fire: 1.1, dodge: 0.9, lob: 0.65, speed: 1.06 },
}

export function createGame(opts: { charId: CharId; mapId: MapId; mode: ModeId; difficulty: Difficulty; nickname: string; lite?: boolean; roster?: RosterEntry[]; host?: boolean }): Game {
  const map = mapById(opts.mapId)
  const terrain = buildTerrain(map)
  const SPAWNS = terrain.spawns
  const mode = modeById(opts.mode)
  const entries: RosterEntry[] = opts.roster ?? [
    { charId: opts.charId, name: opts.nickname, ctrl: 'local' },
    ...CHARACTERS.filter((c) => c.id !== opts.charId).map((c) => ({ charId: c.id, name: c.name, ctrl: 'bot' as Control })),
  ]
  const fighters: Fighter[] = entries.map((e, i) => {
    const c = charById(e.charId)
    const sp = SPAWNS[i % SPAWNS.length]
    const team: Team | undefined = opts.mode === 'duo-dash' ? (i === 0 || i === 3 ? 'sun' : 'surf') : undefined
    return {
      id: c.id, isPlayer: e.ctrl === 'local', ctrl: e.ctrl, name: e.name, color: c.color, dark: c.dark, light: c.light,
      team, spawn: i,
      x: sp.x, y: sp.y, vx: 0, vy: 0,
      aim: sp.x < W / 2 ? 0 : Math.PI, walk: 0, face: sp.x < W / 2 ? 1 : -1,
      hp: c.stats.health, maxHp: c.stats.health, paint: 100,
      alive: true, respawnAt: 0, eliminated: false,
      rollUntil: 0, rollCdUntil: 0, rollDir: 0,
      fireCdUntil: 0, lobCdUntil: 0, lastShotAt: -9,
      refilling: false, hitFlashUntil: 0, shieldUntil: 0,
      hitAt: -9, koAt: -9, spawnedAt: -99, lastLobAt: -9, firing: false,
      speed: c.stats.speed * (e.ctrl === 'bot' ? SKILL[opts.difficulty].speed : 1), range: c.stats.range, fireRate: c.stats.fireRate,
      tags: 0, splats: 0, shots: 0, hits: 0, kos: 0,
      ai: { tx: sp.x, ty: sp.y, target: null, strafe: i % 2 ? 1 : -1, nextThink: 0, aimErr: 0, firing: false, refill: false, stuck: 0, path: [] },
    }
  })
  return {
    map, terrain, mode: opts.mode, difficulty: opts.difficulty, fighters,
    shots: [], lobs: [], particles: [], floaters: [], pendingSplats: [],
    time: -COUNTDOWN, duration: opts.mode === 'last-splash' ? 120 : 150, phase: 'countdown', overAt: 0,
    target: mode.target, teamScore: { sun: 0, surf: 0 }, winner: null, shake: 0, events: [], lite: !!opts.lite,
    outbox: opts.host ? { splats: [], bursts: [], floaters: [], events: [] } : null, seq: 0,
  }
}

/** The fighter this device plays. */
export const myFighter = (g: Game) => g.fighters.find((f) => f.isPlayer) ?? g.fighters[0]

const IDLE: Input = { moveX: 0, moveY: 0, aim: null, aimDist: null, firing: false, roll: false, lob: false, refill: false }

function emit(g: Game, f: Fighter | null, e: GameEvent, victim?: CharId) {
  if (!f || f.isPlayer) g.events.push(e)
  g.outbox?.events.push({ id: f?.id, e, victim })
}

export const countdownValue = (g: Game) => (g.time < 0 ? Math.ceil(-g.time - 0.4) : -1)
export const timeLeft = (g: Game) => Math.max(0, g.duration - Math.max(0, g.time))
const enemies = (a: Fighter, b: Fighter) => a.id !== b.id && (!a.team || a.team !== b.team)

/* ───────────── Main step ───────────── */
export function step(g: Game, dt: number, input: Input, remote?: Partial<Record<CharId, Input>>) {
  g.time += dt
  g.shake = Math.max(0, g.shake - dt * 30)
  if (g.phase === 'countdown' && g.time >= 0) g.phase = 'play'
  const live = g.phase === 'play'

  for (const f of g.fighters) {
    if (!f.alive) {
      if (!f.eliminated && g.time >= f.respawnAt && live) respawn(g, f)
      continue
    }
    const intent = f.ctrl === 'bot' ? botIntent(g, f) : playerIntent(f, f.ctrl === 'local' ? input : remote?.[f.id] ?? IDLE)
    if (!live) { intent.mx = 0; intent.my = 0; intent.fire = false; intent.lob = false; intent.roll = false }
    // Rooted for the respawn animation, so the fighter materialises in place.
    if (g.time - f.spawnedAt < RESPAWN_ROOT) { intent.mx = 0; intent.my = 0; intent.fire = false; intent.lob = false; intent.roll = false }
    updateFighter(g, f, intent, dt)
  }

  updateShots(g, dt)
  updateLobs(g, dt)
  updateFx(g, dt)
  if (live) checkWin(g)
}

export type Intent = { mx: number; my: number; aim: number; fire: boolean; roll: boolean; lob: boolean; refill: boolean; lobX: number; lobY: number }

export function playerIntent(f: Fighter, i: Input): Intent {
  const aim = i.aim ?? f.aim
  const dist = Math.min(f.range * 0.85, i.aimDist ?? f.range * 0.7)
  return {
    mx: i.moveX, my: i.moveY, aim, fire: i.firing, roll: i.roll, lob: i.lob, refill: i.refill,
    lobX: f.x + Math.cos(aim) * dist, lobY: f.y + Math.sin(aim) * dist,
  }
}

function updateFighter(g: Game, f: Fighter, it: Intent, dt: number) {
  const rolling = moveFighter(g, f, it, dt)
  act(g, f, it, dt, rolling)
}

/** Movement, rolling and facing: everything a LAN guest predicts for itself between snapshots. */
export function moveFighter(g: Game, f: Fighter, it: Intent, dt: number) {
  const t = g.time
  const len = Math.hypot(it.mx, it.my)
  const mx = len > 1 ? it.mx / len : it.mx
  const my = len > 1 ? it.my / len : it.my

  if (it.roll && t >= f.rollCdUntil && t >= f.rollUntil) {
    f.rollUntil = t + 0.26
    f.rollCdUntil = t + 1.1
    f.rollDir = len > 0.1 ? Math.atan2(my, mx) : it.aim
    f.refilling = false
    emit(g, f, 'roll')
  }
  const rolling = t < f.rollUntil
  f.refilling = false
  if (rolling) {
    f.vx = Math.cos(f.rollDir) * f.speed * 2.6
    f.vy = Math.sin(f.rollDir) * f.speed * 2.6
  } else {
    const sp = f.speed
    const k = Math.min(1, dt * 14)
    f.vx += (mx * sp - f.vx) * k
    f.vy += (my * sp - f.vy) * k
  }
  // Feet stay on walkable ground: walls, water, lava, chasms and cover all stop a walk or a roll.
  const px = f.x, py = f.y
  const res = moveFeet(g.terrain, f.x, f.y, f.vx * dt, f.vy * dt)
  f.x = res.x; f.y = res.y
  if (res.hitX && !rolling) f.vx *= 0.3
  if (res.hitY && !rolling) f.vy *= 0.3
  const moved = Math.hypot(f.x - px, f.y - py)
  f.walk += moved
  if (f.ctrl === 'bot') f.ai.stuck = len > 0.3 && moved < f.speed * dt * 0.2 ? f.ai.stuck + dt : 0

  f.aim = it.aim
  f.firing = it.fire && !rolling
  const c = Math.cos(it.aim)
  if (c > 0.2) f.face = 1
  else if (c < -0.2) f.face = -1
  return rolling
}

function act(g: Game, f: Fighter, it: Intent, dt: number, rolling: boolean) {
  const t = g.time
  void dt
  if (it.fire && !rolling && t >= f.fireCdUntil) {
    f.fireCdUntil = t + f.fireRate
    f.lastShotAt = t
    f.shots++
    const a = it.aim + (Math.random() - 0.5) * 0.08
    g.shots.push({
      id: ++g.seq, x: f.x + Math.cos(a) * (RADIUS + 12), y: f.y + Math.sin(a) * (RADIUS + 12),
      vx: Math.cos(a) * SHOT_SPEED, vy: Math.sin(a) * SHOT_SPEED,
      owner: f.id, team: f.team, color: f.color, dist: 0, max: f.range,
    })
    emit(g, f, 'shoot')
  }

  if (it.lob && !rolling && t >= f.lobCdUntil) {
    f.lobCdUntil = t + 2.4
    f.lastShotAt = t
    f.lastLobAt = t
    const tx = clamp(it.lobX, RADIUS, W - RADIUS)
    const ty = clamp(it.lobY, RADIUS, H - RADIUS)
    g.lobs.push({ id: ++g.seq, x0: f.x, y0: f.y, x1: tx, y1: ty, t: 0, dur: 0.62 + Math.hypot(tx - f.x, ty - f.y) / 1800, owner: f.id, team: f.team, color: f.color })
    emit(g, f, 'lob')
  }
}

/* ───────────── Projectiles ───────────── */
export function updateShots(g: Game, dt: number) {
  const keep: Shot[] = []
  for (const s of g.shots) {
    s.x += s.vx * dt
    s.y += s.vy * dt
    s.dist += SHOT_SPEED * dt
    let done = false
    if (s.x < 0 || s.y < 0 || s.x > W || s.y > H || blocksPaint(g.terrain, s.x, s.y)) {
      addSplat(g, s.x - s.vx * dt * 0.5, s.y - s.vy * dt * 0.5, 14, s.color)
      done = true
    } else if (s.dist >= s.max) {
      addSplat(g, s.x, s.y, 18, s.color)
      done = true
    } else {
      for (const f of g.fighters) {
        if (!f.alive || f.id === s.owner || (s.team && f.team === s.team)) continue
        if (Math.hypot(f.x - s.x, f.y - s.y) > RADIUS + 7) continue
        if (g.time < f.rollUntil || g.time < f.shieldUntil) continue
        const owner = g.fighters.find((o) => o.id === s.owner)!
        owner.hits++
        hurt(g, f, owner, SHOT_DMG, s.vx, s.vy)
        addSplat(g, s.x, s.y, 16, s.color)
        done = true
        break
      }
    }
    if (!done) keep.push(s)
  }
  g.shots = keep
}

function updateLobs(g: Game, dt: number) {
  const keep: Lob[] = []
  for (const l of g.lobs) {
    l.t += dt / l.dur
    if (l.t < 1) { keep.push(l); continue }
    addSplat(g, l.x1, l.y1, LOB_RADIUS * 0.75, l.color)
    burst(g, l.x1, l.y1, l.color, g.lite ? 8 : 16, 380)
    emit(g, null, 'splat')
    const owner = g.fighters.find((o) => o.id === l.owner)!
    for (const f of g.fighters) {
      if (!f.alive || f.id === l.owner || (l.team && f.team === l.team)) continue
      if (Math.hypot(f.x - l.x1, f.y - l.y1) > LOB_RADIUS + RADIUS * 0.5) continue
      if (g.time < f.rollUntil || g.time < f.shieldUntil) continue
      hurt(g, f, owner, LOB_DMG, f.x - l.x1, f.y - l.y1)
    }
  }
  g.lobs = keep
}

export function lobPos(l: Lob) {
  const t = Math.min(1, l.t)
  return { x: l.x0 + (l.x1 - l.x0) * t, y: l.y0 + (l.y1 - l.y0) * t, z: Math.sin(t * Math.PI) * (90 + Math.hypot(l.x1 - l.x0, l.y1 - l.y0) * 0.18) }
}

function hurt(g: Game, f: Fighter, by: Fighter, amount: number, dx: number, dy: number) {
  const dmg = g.mode === 'one-pop' ? f.hp : amount
  f.hp -= dmg
  f.hitFlashUntil = g.time + 0.12
  f.hitAt = g.time
  by.splats++
  const d = Math.hypot(dx, dy) || 1
  f.vx += (dx / d) * 140
  f.vy += (dy / d) * 140
  burst(g, f.x, f.y, by.color, g.lite ? 4 : 8, 260)
  if (f.isPlayer) g.shake = Math.max(g.shake, 6)
  emit(g, f, 'hurt')
  if (f.hp > 0) return

  // Knocked out
  f.alive = false
  f.hp = 0
  f.koAt = g.time
  f.rollUntil = 0
  f.kos++
  by.tags++
  if (by.team) g.teamScore[by.team]++
  if (g.mode === 'last-splash') f.eliminated = true
  else f.respawnAt = g.time + 2.2
  addSplat(g, f.x, f.y, 62, by.color)
  burst(g, f.x, f.y, by.color, g.lite ? 10 : 22, 460)
  const fl = { x: by.x, y: by.y - 60, text: g.mode === 'last-splash' ? 'OUT!' : '+1 TAG', color: by.color, life: 1.1 }
  g.floaters.push(fl)
  g.outbox?.floaters.push({ ...fl })
  g.events.push(by.isPlayer ? 'tag' : 'ko')
  g.outbox?.events.push({ id: by.id, e: 'tag', victim: f.id })
  if (by.isPlayer || f.isPlayer) g.shake = 12

  // The splatter who scored the knockout patches up.
  if (by.alive && by.hp < by.maxHp) {
    const gained = Math.min(by.maxHp - by.hp, Math.round(by.maxHp * KO_HEAL))
    by.hp += gained
    const heal = { x: by.x, y: by.y - 22, text: `+${gained} HP`, color: '#42E0B1', life: 1.1 }
    g.floaters.push(heal)
    g.outbox?.floaters.push({ ...heal })
    burst(g, by.x, by.y, '#42E0B1', g.lite ? 4 : 8, 200)
  }
}

function respawn(g: Game, f: Fighter) {
  // Pick the map's spawn point furthest from living enemies.
  const SPAWNS = g.terrain.spawns
  let best = f.spawn, bestD = -1
  SPAWNS.forEach((sp, i) => {
    const d = Math.min(...g.fighters.filter((o) => o.alive && enemies(f, o)).map((o) => Math.hypot(o.x - sp.x, o.y - sp.y)), 99999)
    if (d > bestD) { bestD = d; best = i }
  })
  const sp = SPAWNS[best]
  Object.assign(f, { x: sp.x, y: sp.y, vx: 0, vy: 0, hp: f.maxHp, paint: 100, alive: true, shieldUntil: g.time + 1.5, rollUntil: 0, spawnedAt: g.time })
  f.ai.path = []
  f.ai.nextThink = 0
}

/* ───────────── Win conditions ───────────── */
function checkWin(g: Game) {
  const fs = g.fighters
  let win: Game['winner'] = null
  if (g.mode === 'duo-dash') {
    if (g.teamScore.sun >= g.target) win = teamWin(g, 'sun')
    else if (g.teamScore.surf >= g.target) win = teamWin(g, 'surf')
  } else if (g.mode === 'last-splash') {
    const standing = fs.filter((f) => !f.eliminated)
    if (standing.length <= 1) win = soloWin(standing[0] ?? leader(g))
  } else {
    const top = fs.find((f) => f.tags >= g.target)
    if (top) win = soloWin(top)
  }
  if (!win && g.time >= g.duration) {
    if (g.mode === 'duo-dash') win = teamWin(g, g.teamScore.sun >= g.teamScore.surf ? 'sun' : 'surf')
    else win = soloWin(leader(g))
  }
  if (win) {
    g.winner = win
    g.phase = 'over'
    g.overAt = g.time
    emit(g, null, 'win')
    for (const f of fs) { f.vx = 0; f.vy = 0 }
  }
}

const soloWin = (f: Fighter) => ({ ids: [f.id], label: `${f.ctrl === 'bot' ? f.name : f.name.toUpperCase()} WINS!` })
const teamWin = (g: Game, t: Team) => ({ ids: g.fighters.filter((f) => f.team === t).map((f) => f.id), label: t === 'sun' ? 'TEAM SUN WINS!' : 'TEAM SURF WINS!' })

function leader(g: Game) {
  return [...g.fighters].sort((a, b) =>
    Number(b.alive && !b.eliminated) - Number(a.alive && !a.eliminated) || b.tags - a.tags || b.hp - a.hp || b.splats - a.splats,
  )[0]
}

export function buildResult(g: Game): MatchResult {
  const w = g.winner ?? soloWin(leader(g))
  const player = g.fighters.find((f) => f.isPlayer)!
  const order = [...g.fighters].sort((a, b) => {
    if (g.mode === 'duo-dash' && a.team !== b.team) return w.ids.includes(a.id) ? -1 : 1
    if (g.mode === 'last-splash') return Number(w.ids.includes(b.id)) - Number(w.ids.includes(a.id)) || b.tags - a.tags || a.kos - b.kos
    return Number(w.ids.includes(b.id)) - Number(w.ids.includes(a.id)) || b.tags - a.tags || b.splats - a.splats
  })
  return {
    mode: g.mode, mapId: g.map.id, duration: Math.round(Math.max(0, g.time)),
    winnerIds: w.ids, winnerLabel: w.label, playerWon: w.ids.includes(player.id),
    teams: g.mode === 'duo-dash' ? { ...g.teamScore } : undefined,
    rows: order.map((f, i) => ({ id: f.id, isPlayer: f.isPlayer, tags: f.tags, splats: f.splats, shots: f.shots, hits: f.hits, kos: f.kos, team: f.team, place: i + 1 })),
  }
}

/* ───────────── Bots ───────────── */
function botIntent(g: Game, f: Fighter): Intent {
  const sk = SKILL[g.difficulty]
  const ai = f.ai
  const t = g.time
  if (t >= ai.nextThink) {
    ai.nextThink = t + sk.think * (0.7 + Math.random() * 0.6)
    const foes = g.fighters.filter((o) => o.alive && enemies(f, o))
    foes.sort((a, b) => score(f, a, g) - score(f, b, g))
    const tgt = foes[0]
    ai.target = tgt?.id ?? null
    ai.aimErr = (Math.random() - 0.5) * 2 * sk.aimErr
    if (Math.random() < 0.25 || ai.stuck > 0.4) ai.strafe = -ai.strafe
    const stuck = ai.stuck > 0.4
    ai.refill = false
    if (tgt) {
      const d = Math.hypot(tgt.x - f.x, tgt.y - f.y)
      const pref = f.range * 0.62
      const ang = Math.atan2(tgt.y - f.y, tgt.x - f.x)
      const toward = ai.refill ? -1 : d > pref + 60 ? 1 : d < pref - 90 ? -0.8 : 0
      const side = ang + Math.PI / 2
      ai.tx = f.x + Math.cos(ang) * toward * 160 + Math.cos(side) * ai.strafe * 120
      ai.ty = f.y + Math.sin(ang) * toward * 160 + Math.sin(side) * ai.strafe * 120
      ai.firing = !ai.refill && d < f.range * 0.95 && clearLine(g.map, f.x, f.y, tgt.x, tgt.y, g.terrain) && Math.random() < sk.fire
      // No line of sight: head for the target itself, so the path finds a way around.
      if (!clearLine(g.map, f.x, f.y, tgt.x, tgt.y, g.terrain) && !ai.refill) { ai.tx = tgt.x; ai.ty = tgt.y }
    } else {
      ai.tx = W / 2 + (Math.random() - 0.5) * 800
      ai.ty = H / 2 + (Math.random() - 0.5) * 600
      ai.firing = false
    }
    if (stuck) { ai.tx = f.x + (Math.random() - 0.5) * 500; ai.ty = f.y + (Math.random() - 0.5) * 500; ai.stuck = 0 }
    // Waypoints always land on walkable ground, and the route there follows the nav grid.
    const goal = nearestFree(g.terrain, ai.tx, ai.ty)
    ai.tx = goal.x; ai.ty = goal.y
    ai.path = findPath(g.terrain, f.x, f.y, ai.tx, ai.ty) ?? []
  }

  const tgt = ai.target ? g.fighters.find((o) => o.id === ai.target && o.alive) : undefined
  let aim = f.aim
  let lob = false
  if (tgt) {
    const d = Math.hypot(tgt.x - f.x, tgt.y - f.y)
    const lead = (d / SHOT_SPEED) * (g.difficulty === 'easy' ? 0.2 : g.difficulty === 'insane' ? 1.0 : 0.8)
    aim = Math.atan2(tgt.y + tgt.vy * lead - f.y, tgt.x + tgt.vx * lead - f.x) + ai.aimErr + (Math.random() - 0.5) * 0.04
    if (t >= f.lobCdUntil && d < f.range * 0.85 && !clearLine(g.map, f.x, f.y, tgt.x, tgt.y, g.terrain) && Math.random() < sk.lob * 0.03) lob = true
  }

  // Follow the path: aim for the furthest upcoming waypoint that can be walked to in a straight line.
  const path = ai.path
  while (path.length > 1 && Math.hypot(path[0].x - f.x, path[0].y - f.y) < 22) path.shift()
  let sx = ai.tx, sy = ai.ty
  if (path.length && !walkLine(g.terrain, f.x, f.y, ai.tx, ai.ty)) {
    sx = path[0].x; sy = path[0].y
    for (let i = Math.min(path.length - 1, 7); i > 0; i -= 2) {
      if (walkLine(g.terrain, f.x, f.y, path[i].x, path[i].y)) { sx = path[i].x; sy = path[i].y; break }
    }
  }
  let mx = sx - f.x, my = sy - f.y
  const ml = Math.hypot(mx, my)
  if (ml < 20) { mx = 0; my = 0 } else { mx /= ml; my /= ml }

  // Dodge incoming paint
  let roll = false
  if (sk.dodge > 0 && t >= f.rollCdUntil) {
    for (const s of g.shots) {
      if (s.owner === f.id || (s.team && s.team === f.team)) continue
      const dx = f.x - s.x, dy = f.y - s.y
      const d = Math.hypot(dx, dy)
      if (d < 150 && (dx * s.vx + dy * s.vy) / (d * SHOT_SPEED) > 0.9 && Math.random() < sk.dodge * 0.12) {
        // Dodge to whichever side has ground to land on; never roll into lava or water.
        for (const dir of [ai.strafe, -ai.strafe]) {
          const side = Math.atan2(s.vy, s.vx) + (Math.PI / 2) * dir
          if (feetFit(g.terrain, f.x + Math.cos(side) * 90, f.y + Math.sin(side) * 90)) {
            roll = true; mx = Math.cos(side); my = Math.sin(side)
            break
          }
        }
        break
      }
    }
  }

  return { mx, my, aim, fire: ai.firing, roll, lob, refill: false, lobX: tgt?.x ?? 0, lobY: tgt?.y ?? 0 }
}

function score(f: Fighter, o: Fighter, g: Game) {
  const d = Math.hypot(o.x - f.x, o.y - f.y)
  const seen = clearLine(g.map, f.x, f.y, o.x, o.y, g.terrain) ? 0 : 260
  const weak = (o.hp / o.maxHp) * 120
  return d + seen + weak
}

/* ───────────── Geometry ───────────── */
/** Paint can travel from a to b: nothing tall (walls, foliage, buildings, cover) in between. */
export function clearLine(map: ArenaMap, x0: number, y0: number, x1: number, y1: number, terrain = buildTerrain(map)) {
  return paintLine(terrain, x0, y0, x1, y1)
}

/* ───────────── Effects ───────────── */
function addSplat(g: Game, x: number, y: number, r: number, color: string) {
  const s = { x, y, r, color, seed: Math.random() * 1000 }
  g.pendingSplats.push(s)
  g.outbox?.splats.push(s)
}

export function burst(g: Game, x: number, y: number, color: string, n: number, speed: number) {
  g.outbox?.bursts.push({ x, y, color, n, speed })
  for (let i = 0; i < n; i++) {
    const a = Math.random() * Math.PI * 2
    const s = speed * (0.35 + Math.random() * 0.65)
    g.particles.push({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, life: 0.45 + Math.random() * 0.3, max: 0.75, color, size: 4 + Math.random() * 6 })
  }
}

export function updateFx(g: Game, dt: number) {
  for (const p of g.particles) {
    p.x += p.vx * dt; p.y += p.vy * dt
    p.vx *= 1 - dt * 4; p.vy *= 1 - dt * 4
    p.life -= dt
  }
  g.particles = g.particles.filter((p) => p.life > 0)
  for (const fl of g.floaters) { fl.y -= 40 * dt; fl.life -= dt }
  g.floaters = g.floaters.filter((fl) => fl.life > 0)
}

const clamp = (v: number, a: number, b: number) => Math.max(a, Math.min(b, v))
