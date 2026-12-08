// SPLATIK LAN sync. The host runs the one true match and streams snapshots; guests send their
// controls, predict their own movement so it feels instant, and glide everyone else toward
// where the host says they are.
import type { CharId } from '../../shared/splatik/data'
import { moveFighter, playerIntent, updateFx, burst } from './engine'
import type { Game, Input, Fighter, Outbox, NetEvent, Phase, PaintSplat, Floater, Burst, Shot, Lob } from './engine'

/** Snapshots per second from the host. */
export const SNAP_HZ = 30

/* ───────────── Wire format ───────────── */

const F_KEYS = [
  'x', 'y', 'vx', 'vy', 'aim', 'face', 'hp', 'paint', 'respawnAt', 'rollUntil', 'rollCdUntil', 'rollDir', 'fireCdUntil', 'lobCdUntil',
  'lastShotAt', 'hitFlashUntil', 'shieldUntil', 'hitAt', 'koAt', 'spawnedAt', 'lastLobAt', 'tags', 'splats', 'shots', 'hits', 'kos',
] as const
type FKey = (typeof F_KEYS)[number]
/** Fields a guest predicts for its own fighter and so never takes straight from a snapshot. */
const OWN_PREDICTED = new Set<FKey>(['x', 'y', 'vx', 'vy', 'aim', 'face', 'rollUntil', 'rollDir'])

export interface Snapshot {
  k: 's'
  t: number; ph: Phase; ov: number
  ts: { sun: number; surf: number }
  w: Game['winner']
  /** Per fighter: numeric fields in F_KEYS order, then flags [alive, eliminated, refilling, firing]. */
  f: [number[], number][]
  sh: [number, number, number, number, number, number, number, number][]
  lb: [number, number, number, number, number, number, number, number][]
  fx: Outbox
}

export interface InputMsg {
  k: 'i'
  mx: number; my: number; aim: number | null; ad: number | null
  fire: boolean; refill: boolean
  /** Counters, so a tap of roll or lob is never lost between packets. */
  roll: number; lob: number
}

const r1 = (v: number) => Math.round(v * 10) / 10
const r3 = (v: number) => Math.round(v * 1000) / 1000

/* ───────────── Host ───────────── */

export function makeSnapshot(g: Game): Snapshot {
  const idx = (id: CharId) => g.fighters.findIndex((f) => f.id === id)
  const fx = g.outbox ?? { splats: [], bursts: [], floaters: [], events: [] }
  const snap: Snapshot = {
    k: 's', t: r3(g.time), ph: g.phase, ov: r3(g.overAt), ts: { ...g.teamScore }, w: g.winner,
    f: g.fighters.map((f) => [
      F_KEYS.map((k) => (k === 'aim' || k === 'rollDir' ? r3(f[k]) : k === 'x' || k === 'y' || k === 'vx' || k === 'vy' || k === 'paint' ? r1(f[k]) : f[k])),
      (f.alive ? 1 : 0) | (f.eliminated ? 2 : 0) | (f.refilling ? 4 : 0) | (f.firing ? 8 : 0),
    ]),
    sh: g.shots.map((s) => [s.id, r1(s.x), r1(s.y), r1(s.vx), r1(s.vy), idx(s.owner), r1(s.dist), s.max]),
    lb: g.lobs.map((l) => [l.id, r1(l.x0), r1(l.y0), r1(l.x1), r1(l.y1), r3(l.t), r3(l.dur), idx(l.owner)]),
    fx: { splats: fx.splats.map(roundSplat), bursts: fx.bursts, floaters: fx.floaters, events: fx.events },
  }
  if (g.outbox) g.outbox = { splats: [], bursts: [], floaters: [], events: [] }
  return snap
}

const roundSplat = (s: PaintSplat): PaintSplat => ({ ...s, x: r1(s.x), y: r1(s.y), seed: r3(s.seed) })

/** Turns a guest's packet into engine input, firing roll and lob once per new tap. */
export class RemoteInputs {
  inputs: Partial<Record<CharId, Input>> = {}
  private seen: Partial<Record<CharId, { roll: number; lob: number }>> = {}

  receive(id: CharId, m: InputMsg) {
    const seen = (this.seen[id] ??= { roll: m.roll, lob: m.lob })
    const prev = this.inputs[id]
    this.inputs[id] = {
      moveX: clampUnit(m.mx), moveY: clampUnit(m.my), aim: m.aim, aimDist: m.ad,
      firing: !!m.fire, refill: !!m.refill,
      roll: (prev?.roll ?? false) || m.roll > seen.roll,
      lob: (prev?.lob ?? false) || m.lob > seen.lob,
    }
    seen.roll = Math.max(seen.roll, m.roll)
    seen.lob = Math.max(seen.lob, m.lob)
  }
  /** After a step has used them, one-shot actions are spent. */
  consumed() {
    for (const i of Object.values(this.inputs)) if (i) { i.roll = false; i.lob = false }
  }
  drop(id: CharId) { delete this.inputs[id] }
}

const clampUnit = (v: number) => Math.max(-1, Math.min(1, Number(v) || 0))

/* ───────────── Guest ───────────── */

interface Target { x: number; y: number; vx: number; vy: number }

export class GuestSync {
  private targets: Target[] = []
  private recvAt = 0
  private hostTime = 0
  started = false
  /** Round trip to the host in seconds, from the room's ping. */
  rtt = 0.03
  private seq = { roll: 0, lob: 0 }

  constructor(private g: Game) {}

  /** Packs this frame's controls for the host. */
  input(i: Input, rolled: boolean, lobbed: boolean): InputMsg {
    if (rolled) this.seq.roll++
    if (lobbed) this.seq.lob++
    return { k: 'i', mx: r3(i.moveX), my: r3(i.moveY), aim: i.aim == null ? null : r3(i.aim), ad: i.aimDist == null ? null : r1(i.aimDist), fire: i.firing, refill: i.refill, roll: this.seq.roll, lob: this.seq.lob }
  }

  apply(s: Snapshot, onEvent: (e: NetEvent) => void) {
    const g = this.g
    this.started = true
    this.recvAt = performance.now()
    this.hostTime = s.t
    // Keep our clock close to the host's without jumping when it is already close.
    const lead = this.rtt / 2
    if (Math.abs(g.time - (s.t + lead)) > 0.25) g.time = s.t + lead
    g.phase = s.ph
    g.overAt = s.ov
    g.teamScore = s.ts
    g.winner = s.w

    s.f.forEach(([vals, flags], i) => {
      const f = g.fighters[i]
      if (!f) return
      const wasAlive = f.alive
      F_KEYS.forEach((k, j) => {
        if (f.isPlayer && OWN_PREDICTED.has(k)) return
        if (k === 'x' || k === 'y' || k === 'vx' || k === 'vy') return
        ;(f as unknown as Record<string, number>)[k] = vals[j]
      })
      f.alive = !!(flags & 1)
      f.eliminated = !!(flags & 2)
      f.refilling = !!(flags & 4)
      if (!f.isPlayer) f.firing = !!(flags & 8)
      const tgt = { x: vals[0], y: vals[1], vx: vals[2], vy: vals[3] }
      this.targets[i] = tgt
      // Respawns and big corrections land at once; everything else glides.
      if (f.alive !== wasAlive || (!f.isPlayer && Math.hypot(f.x - tgt.x, f.y - tgt.y) > 160)) {
        f.x = tgt.x; f.y = tgt.y; f.vx = tgt.vx; f.vy = tgt.vy
      }
      if (!f.isPlayer) { f.aim = vals[4]; f.face = vals[5]; f.rollUntil = vals[9]; f.rollDir = vals[11] }
    })

    // Shots and lobs keep flying locally; snapshots add new ones and retire finished ones.
    const age = lead
    const byIdx = (n: number) => g.fighters[n] ?? g.fighters[0]
    const shots = new Map(g.shots.map((x) => [x.id, x]))
    g.shots = s.sh.map(([id, x, y, vx, vy, o, dist, max]): Shot => {
      const have = shots.get(id)
      if (have) return have
      const f = byIdx(o)
      return { id, x: x + vx * age, y: y + vy * age, vx, vy, owner: f.id, team: f.team, color: f.color, dist, max }
    })
    const lobs = new Map(g.lobs.map((x) => [x.id, x]))
    g.lobs = s.lb.map(([id, x0, y0, x1, y1, t, dur, o]): Lob => {
      const have = lobs.get(id)
      if (have) return have
      const f = byIdx(o)
      return { id, x0, y0, x1, y1, t, dur, owner: f.id, team: f.team, color: f.color }
    })

    for (const sp of s.fx.splats) g.pendingSplats.push(sp)
    for (const b of s.fx.bursts as Burst[]) if (!g.lite || b.n <= 10) burst(g, b.x, b.y, b.color, g.lite ? Math.ceil(b.n / 2) : b.n, b.speed)
    for (const fl of s.fx.floaters as Floater[]) g.floaters.push({ ...fl })
    for (const e of s.fx.events) onEvent(e)
  }

  /** One guest frame: predict our own fighter, glide the others, fly the paint. */
  frame(dt: number, me: Fighter, input: Input) {
    const g = this.g
    g.time += dt
    g.shake = Math.max(0, g.shake - dt * 30)
    if (g.phase === 'countdown' && g.time >= 0) g.phase = 'play'
    const age = Math.min(0.15, (performance.now() - this.recvAt) / 1000 + this.rtt / 2)

    g.fighters.forEach((f, i) => {
      const tgt = this.targets[i]
      if (f === me) {
        if (!f.alive) return
        const it = playerIntent(f, input)
        const rooted = g.phase !== 'play' || g.time - f.spawnedAt < 0.45
        if (rooted) { it.mx = 0; it.my = 0; it.roll = false }
        moveFighter(g, f, it, dt)
        if (tgt) {
          // Where the host has us, carried forward by the time its word took to arrive.
          const ex = tgt.x + tgt.vx * age, ey = tgt.y + tgt.vy * age
          const err = Math.hypot(ex - f.x, ey - f.y)
          if (err > 140) { f.x = ex; f.y = ey }
          else if (err > 10) { const k = Math.min(1, dt * 5); f.x += (ex - f.x) * k; f.y += (ey - f.y) * k }
        }
        return
      }
      if (!tgt) return
      const ex = tgt.x + tgt.vx * age, ey = tgt.y + tgt.vy * age
      const k = Math.min(1, dt * 18)
      const px = f.x, py = f.y
      f.x += (ex - f.x) * k
      f.y += (ey - f.y) * k
      // Velocity drives the run cycle and facing; keep it close to the host's.
      f.vx += (tgt.vx - f.vx) * k
      f.vy += (tgt.vy - f.vy) * k
      f.walk += Math.hypot(f.x - px, f.y - py)
    })

    for (const s of g.shots) { s.x += s.vx * dt; s.y += s.vy * dt; s.dist += Math.hypot(s.vx, s.vy) * dt }
    g.shots = g.shots.filter((s) => s.dist < s.max + 40)
    for (const l of g.lobs) l.t = Math.min(1, l.t + dt / l.dur)
    updateFx(g, dt)
  }

  /** Seconds since the host last spoke. */
  silence() { return this.started ? (performance.now() - this.recvAt) / 1000 : 0 }
  get hostClock() { return this.hostTime }
}

