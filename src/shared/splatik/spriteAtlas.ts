// SPLATIK gameplay sprites: per-character atlases cut from the HD animation sheets,
// plus the animation state machine that picks a sequence from what the fighter is doing.
//
// Each character gets its own atlas canvas. Every frame is cleaned (the sheet's haze, grid lines
// and anything not attached to the character are made transparent) and packed into a cell of one
// size, with its ground point at the same spot in every cell, so the feet never jump between frames.
import type { CharId } from './data'
import { SHEETS } from './sheets'
import type { AnimName, FrameRect } from './sheets'

export type { AnimName } from './sheets'

/** Sequences that have a facing-away version on the back-view sheet. */
export type BackAnim = 'idle' | 'run'
/** A sequence in the atlas: the front three-quarter view, or the back view where one exists. */
export type AnimKey = AnimName | `back:${BackAnim}`

export interface Atlas {
  canvas: HTMLCanvasElement
  cellW: number
  cellH: number
  /** Ground point inside every cell. */
  ax: number
  ay: number
  cols: number
  anims: Record<AnimKey, { start: number; count: number }>
  /** False when the sheet could not be read back (cross-origin), and frames are drawn uncleaned. */
  cleaned: boolean
}

/** How each sequence plays: frames per second, and whether it loops or holds its last frame. */
export const ANIM_SPEC: Record<AnimName, { fps: number; loop: boolean }> = {
  idle: { fps: 7, loop: true },
  run: { fps: 15, loop: true },
  aim: { fps: 22, loop: false },
  spray: { fps: 26, loop: false },
  roll: { fps: 21, loop: false },
  lob: { fps: 17, loop: false },
  refill: { fps: 10, loop: true },
  hit: { fps: 16, loop: false },
  ko: { fps: 10, loop: false },
  respawn: { fps: 11, loop: false },
  victory: { fps: 10, loop: true },
  defeat: { fps: 8, loop: false },
}

const PAD = 6
const built: Partial<Record<CharId, Atlas>> = {}
const loading: Partial<Record<CharId, Promise<Atlas>>> = {}

/** The atlas if it is ready; starts building it otherwise. */
export function getAtlas(id: CharId): Atlas | undefined {
  if (!built[id]) void loadAtlas(id)
  return built[id]
}

export function loadAtlas(id: CharId): Promise<Atlas> {
  if (built[id]) return Promise.resolve(built[id]!)
  if (!loading[id]) {
    const sheet = SHEETS[id]
    // Only fetch the sources this character's frames actually use.
    const used = new Set<number>()
    for (const list of [...Object.values(sheet.anims), sheet.back.idle, sheet.back.run]) for (const f of list) used.add(f[0])
    loading[id] = Promise.all(sheet.sources.map((s, k) => (used.has(k) ? loadImage(s.url) : Promise.resolve(null))))
      .then((imgs) => {
        const atlas = buildAtlas(id, imgs)
        built[id] = atlas
        return atlas
      })
      .catch((e) => { loading[id] = undefined; throw new Error(`Sprite sheet for ${id} failed to load: ${e?.message ?? e}`) })
  }
  return loading[id]!
}

function loadImage(url: string): Promise<HTMLImageElement> {
  return new Promise((resolve, reject) => {
    const img = new Image()
    img.crossOrigin = 'anonymous'
    img.decoding = 'async'
    img.onload = () => resolve(img)
    img.onerror = () => reject(new Error(url))
    img.src = url
  })
}

function buildAtlas(id: CharId, imgs: (HTMLImageElement | null)[]): Atlas {
  const sheet = SHEETS[id]
  const scaleOf = (src: number) => sheet.sources[src]?.scale ?? 1
  const groups: [AnimKey, FrameRect[]][] = [
    ...(Object.keys(sheet.anims) as AnimName[]).map((a) => [a, sheet.anims[a]] as [AnimKey, FrameRect[]]),
    ['back:idle', sheet.back.idle],
    ['back:run', sheet.back.run],
  ]
  const all = groups.flatMap(([, list]) => list)

  // One cell size for the whole character, measured at the front sheet's scale, with the ground point aligned.
  let left = 0, right = 0, up = 0, down = 0
  for (const [src, , , w, h, x, y] of all) {
    const s = scaleOf(src)
    left = Math.max(left, x * s); right = Math.max(right, (w - x) * s)
    up = Math.max(up, y * s); down = Math.max(down, (h - y) * s)
  }
  const ax = Math.ceil(left + PAD), ay = Math.ceil(up + PAD)
  const cellW = Math.ceil(ax + right + PAD), cellH = Math.ceil(ay + down + PAD)
  const cols = 10
  const rows = Math.ceil(all.length / cols)

  const canvas = document.createElement('canvas')
  canvas.width = cols * cellW
  canvas.height = rows * cellH
  const ctx = canvas.getContext('2d')!
  ctx.imageSmoothingEnabled = true
  ctx.imageSmoothingQuality = 'high'

  // Read every sheet back once so each frame can be cleaned.
  let cleaned = true
  const data = imgs.map((img) => {
    if (!img) return null
    const c = document.createElement('canvas')
    c.width = img.naturalWidth; c.height = img.naturalHeight
    const cx = c.getContext('2d', { willReadFrequently: true })!
    cx.drawImage(img, 0, 0)
    try { return cx.getImageData(0, 0, c.width, c.height) } catch { cleaned = false; return null }
  })
  // A scratch canvas to scale a cleaned frame into its cell.
  const tmp = document.createElement('canvas')
  const tctx = tmp.getContext('2d')!

  const anims = {} as Atlas['anims']
  let i = 0
  for (const [key, list] of groups) {
    anims[key] = { start: i, count: list.length }
    for (const [src, x, y, w, h, fx, fy] of list) {
      const s = scaleOf(src)
      const dx = (i % cols) * cellW + ax - fx * s
      const dy = Math.floor(i / cols) * cellH + ay - fy * s
      const d = data[src]
      const img = imgs[src]
      if (d) {
        if (s === 1) ctx.putImageData(cleanFrame(d, x, y, w, h), Math.round(dx), Math.round(dy))
        else {
          tmp.width = w; tmp.height = h
          tctx.putImageData(cleanFrame(d, x, y, w, h), 0, 0)
          ctx.drawImage(tmp, 0, 0, w, h, dx, dy, w * s, h * s)
        }
      } else if (img) ctx.drawImage(img, x, y, w, h, dx, dy, w * s, h * s)
      i++
    }
  }
  return { canvas, cellW, cellH, ax, ay, cols, anims, cleaned }
}

/**
 * Cuts one frame out of the sheet with a transparent background: keeps the character and the
 * effects drawn into its frame, drops the sheet's haze, grid lines and anything touching the edge.
 */
function cleanFrame(sheet: ImageData, x0: number, y0: number, w: number, h: number): ImageData {
  const out = new ImageData(w, h)
  const s = sheet.data, o = out.data, sw = sheet.width
  const solid = new Uint8Array(w * h)
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const k = ((y0 + y) * sw + x0 + x) * 4
    const r = s[k], g = s[k + 1], b = s[k + 2], a = s[k + 3]
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b)
    solid[y * w + x] = a >= 120 && (mx - mn > 40 || mx < 150) ? 1 : 0
  }
  // Background = everything not solid that the frame's border can reach.
  const bg = new Uint8Array(w * h)
  const stack: number[] = []
  const seed = (i: number) => { if (!solid[i] && !bg[i]) { bg[i] = 1; stack.push(i) } }
  for (let x = 0; x < w; x++) { seed(x); seed((h - 1) * w + x) }
  for (let y = 0; y < h; y++) { seed(y * w); seed(y * w + w - 1) }
  while (stack.length) {
    const i = stack.pop()!
    const x = i % w, y = (i / w) | 0
    if (x > 0) seed(i - 1)
    if (x < w - 1) seed(i + 1)
    if (y > 0) seed(i - w)
    if (y < h - 1) seed(i + w)
  }
  // Drop solid islands that touch the frame edge: fragments of the neighbouring frame.
  const seen = new Uint8Array(w * h)
  for (let i = 0; i < w * h; i++) {
    if (!solid[i] || seen[i]) continue
    const comp: number[] = [i]; seen[i] = 1
    let touches = false
    for (let n = 0; n < comp.length; n++) {
      const c = comp[n], x = c % w, y = (c / w) | 0
      if (x === 0 || y === 0 || x === w - 1 || y === h - 1) touches = true
      for (const d of [-1, 1, -w, w]) {
        const j = c + d
        if (j < 0 || j >= w * h || seen[j] || !solid[j]) continue
        if ((d === -1 && x === 0) || (d === 1 && x === w - 1)) continue
        seen[j] = 1; comp.push(j)
      }
    }
    if (touches && comp.length < 400) for (const c of comp) bg[c] = 1
  }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x
    const k = ((y0 + y) * sw + x0 + x) * 4
    const r = s[k], g = s[k + 1], b = s[k + 2], a = s[k + 3]
    let keep = !bg[i]
    // Keep a one-pixel ring of anti-aliased outline around the character.
    if (!keep && a > 40) {
      const near = (x > 0 && !bg[i - 1]) || (x < w - 1 && !bg[i + 1]) || (y > 0 && !bg[i - w]) || (y < h - 1 && !bg[i + w])
      const mx = Math.max(r, g, b)
      keep = near && mx < 200
    }
    if (!keep) continue
    // Haze caught between limbs: pale, unsaturated and see-through.
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b)
    if (a < 200 && mx - mn < 40 && mx >= 150) continue
    o[i * 4] = r; o[i * 4 + 1] = g; o[i * 4 + 2] = b; o[i * 4 + 3] = a
  }
  return out
}

/* ───────────── Animation state machine ───────────── */

/** What the fighter is doing this frame, read from gameplay. */
export interface AnimInput {
  t: number
  alive: boolean
  koAt: number
  spawnedAt: number
  /** Speed as a fraction of the fighter's top speed. */
  moving: number
  rollStart: number
  rollUntil: number
  hitAt: number
  lastShotAt: number
  lastLobAt: number
  firing: boolean
  refilling: boolean
  /** Set once the match is over. */
  outcome: 'victory' | 'defeat' | null
  /** The direction the fighter is facing, in radians, screen space (0 = right, π/2 = toward the camera). */
  dir: number
}

/** One of eight facings, from which the sheet view and horizontal flip are chosen. */
export type Facing = 'S' | 'SE' | 'E' | 'NE' | 'N' | 'NW' | 'W' | 'SW'

export interface AnimTrack {
  state: AnimName
  /** The atlas sequence actually drawn: the state in the view that fits the facing. */
  key: AnimKey
  since: number
  /** Elapsed playback time inside the current sequence. */
  clock: number
  lastT: number
  /** The frame shown just before the last switch, faded out over a short blend. */
  prev: { key: AnimKey; frame: number; at: number; flip: number } | null
  frame: number
  facing: Facing
  /** 1 draws the sheet as cut (facing right), -1 mirrors it. Kept through straight-up and straight-down facings. */
  flip: number
}

const ROLL_RECOVER = 0.12
const FACINGS: Facing[] = ['E', 'SE', 'S', 'SW', 'W', 'NW', 'N', 'NE']

export function newTrack(t: number, flip = 1): AnimTrack {
  return { state: 'idle', key: 'idle', since: t, clock: 0, lastT: t, prev: null, frame: 0, facing: flip < 0 ? 'W' : 'E', flip }
}

/**
 * Snaps a direction to one of eight facings, with a little hysteresis so a direction
 * sitting on a boundary does not flicker between two of them.
 */
export function facingOf(dir: number, current: Facing): Facing {
  const sector = Math.PI / 4
  const a = ((dir % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2)
  const cur = FACINGS.indexOf(current)
  let diff = Math.abs(a - cur * sector)
  diff = Math.min(diff, Math.PI * 2 - diff)
  if (diff < sector * 0.62) return current
  return FACINGS[Math.round(a / sector) % 8]
}

/** Which sheet view and mirror draw a facing. The sheets are cut facing right. */
function viewFor(facing: Facing, flip: number): { back: boolean; flip: number } {
  switch (facing) {
    case 'E': case 'SE': return { back: false, flip: 1 }
    case 'W': case 'SW': return { back: false, flip: -1 }
    case 'NE': return { back: true, flip: 1 }
    case 'NW': return { back: true, flip: -1 }
    case 'N': return { back: true, flip }
    default: return { back: false, flip } // S: toward the camera, keep the last side
  }
}

const hasBack = (a: AnimName): a is BackAnim => a === 'idle' || a === 'run'

/** Picks the sequence for this frame. Higher rules win. */
export function pickAnim(i: AnimInput): AnimName {
  const t = i.t
  if (i.outcome) return i.outcome
  if (!i.alive) return 'ko'
  if (t - i.spawnedAt < 0.55) return 'respawn'
  if (t >= i.rollStart && t < i.rollUntil + ROLL_RECOVER) return 'roll'
  if (t - i.hitAt < 0.28) return 'hit'
  if (t - i.lastLobAt < 0.36) return 'lob'
  if (t - i.lastShotAt < 0.22 && i.lastShotAt !== i.lastLobAt) return 'spray'
  if (i.refilling) return 'refill'
  if (i.moving > 0.22) return 'run'
  if (i.firing || t - i.lastShotAt < 0.7) return 'aim'
  return 'idle'
}

/** Advances a fighter's track and returns the frame to draw. */
export function advance(track: AnimTrack, atlas: Atlas, i: AnimInput): { anim: AnimKey; frame: number } {
  const next = pickAnim(i)
  const dt = Math.max(0, Math.min(0.1, i.t - track.lastT))
  track.lastT = i.t

  // Facing: knocked-out, respawning and end-of-match poses hold the side they had.
  const holdFacing = next === 'ko' || next === 'respawn' || next === 'victory' || next === 'defeat'
  if (!holdFacing) track.facing = facingOf(i.dir, track.facing)
  const view = viewFor(track.facing, track.flip)
  const key: AnimKey = view.back && hasBack(next) ? `back:${next}` : next
  // Whatever changes — the action, the view or the side — cross-fades out of the frame last shown.
  if (key !== track.key || view.flip !== track.flip) track.prev = { key: track.key, frame: track.frame, at: i.t, flip: track.flip }
  track.flip = view.flip
  track.key = key

  // Re-trigger one-shot sequences when a new shot, lob or hit lands mid-sequence.
  const retrigger =
    (next === 'spray' && track.state === 'spray' && i.lastShotAt > track.since) ||
    (next === 'hit' && track.state === 'hit' && i.hitAt > track.since)
  if (next !== track.state || retrigger) {
    track.state = next
    track.since = i.t
    // Rolls play prep, curl, spin and recovery across the whole roll, keyed to when it started.
    track.clock = next === 'roll' ? Math.max(0, i.t - i.rollStart) : next === 'ko' ? Math.max(0, i.t - i.koAt) : 0
  } else {
    // Running cadence follows speed so feet never slide.
    track.clock += dt * (next === 'run' ? 0.55 + 0.45 * Math.min(1, i.moving) : 1)
  }
  const { count } = atlas.anims[key]
  const spec = ANIM_SPEC[next]
  let frame: number
  if (next === 'roll') {
    const total = i.rollUntil - i.rollStart + ROLL_RECOVER
    frame = Math.min(count - 1, Math.floor((track.clock / total) * count))
  } else {
    const n = Math.floor(track.clock * spec.fps)
    frame = spec.loop ? n % count : Math.min(count - 1, n)
  }
  track.frame = frame
  return { anim: key, frame }
}

export interface DrawOpts {
  /** 1 as cut (facing right), -1 mirrored. */
  face: number
  scale?: number
  alpha?: number
  /** A white flash for the instant a hit lands. */
  flash?: number
  outline?: string
}

/** Draws one atlas frame with its ground point at the current origin, facing left or right. */
export function drawFrame(c: CanvasRenderingContext2D, atlas: Atlas, anim: AnimKey, frame: number, o: DrawOpts) {
  const idx = atlas.anims[anim].start + frame
  const sx = (idx % atlas.cols) * atlas.cellW
  const sy = Math.floor(idx / atlas.cols) * atlas.cellH
  const s = o.scale ?? 1
  c.save()
  c.scale(o.face < 0 ? -s : s, s)
  c.globalAlpha *= o.alpha ?? 1
  c.imageSmoothingEnabled = true
  c.imageSmoothingQuality = 'high'
  if (o.outline) {
    // High-contrast mode: a light rim around the silhouette.
    c.save()
    c.filter = `drop-shadow(0 0 2px ${o.outline}) drop-shadow(0 0 1px ${o.outline})`
    c.drawImage(atlas.canvas, sx, sy, atlas.cellW, atlas.cellH, -atlas.ax, -atlas.ay, atlas.cellW, atlas.cellH)
    c.restore()
  } else {
    c.drawImage(atlas.canvas, sx, sy, atlas.cellW, atlas.cellH, -atlas.ax, -atlas.ay, atlas.cellW, atlas.cellH)
  }
  if (o.flash && o.flash > 0) {
    c.save()
    c.globalAlpha *= o.flash
    c.filter = 'brightness(3) saturate(0)'
    c.drawImage(atlas.canvas, sx, sy, atlas.cellW, atlas.cellH, -atlas.ax, -atlas.ay, atlas.cellW, atlas.cellH)
    c.restore()
  }
  c.restore()
}

/** Draws a fighter's current frame, blending out of the previous sequence over 90ms. */
export function drawTrack(c: CanvasRenderingContext2D, atlas: Atlas, track: AnimTrack, t: number, o: Omit<DrawOpts, 'face'>) {
  const BLEND = 0.09
  const p = track.prev
  const now = { ...o, face: track.flip }
  if (p && t - p.at < BLEND) {
    const k = (t - p.at) / BLEND
    drawFrame(c, atlas, track.key, track.frame, now)
    drawFrame(c, atlas, p.key, Math.min(p.frame, atlas.anims[p.key].count - 1), { ...o, face: p.flip, alpha: (o.alpha ?? 1) * (1 - k) })
    return
  }
  drawFrame(c, atlas, track.key, track.frame, now)
}

/** Frames each character actually has, per sequence, for the record. */
export function frameCounts(id: CharId): Record<AnimName, number> {
  const a = SHEETS[id].anims
  return Object.fromEntries(Object.entries(a).map(([k, v]) => [k, v.length])) as Record<AnimName, number>
}
