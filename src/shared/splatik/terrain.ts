// SPLATIK terrain: each arena's walkable ground, restricted terrain, bridges and spawns,
// plus the collision mask and navigation grid the match is played on.
// Gameplay never reads the painted floor: walkability comes only from this geometry.
import type { ArenaMap, MapId } from './data'

export const ARENA_W = 1600
export const ARENA_H = 1000

/**
 * Restricted terrain. "Low" kinds (water, lava, chasm, terrace) stop feet but let paint fly over;
 * "tall" kinds (foliage, wall, building) stop feet and paint.
 */
export type HazardKind = 'water' | 'lava' | 'chasm' | 'terrace' | 'foliage' | 'wall' | 'building'
export type BridgeKind = 'planks' | 'stone' | 'steps'

export interface Hazard { kind: HazardKind; pts: number[] }
/** A walkable rect laid over low terrain: a bridge, dock, pier, stepping path. */
export interface Bridge { kind: BridgeKind; x: number; y: number; w: number; h: number; vertical?: boolean }
/** Purely visual floor zones, e.g. a dance floor. Always walkable. */
export interface Decal { kind: 'dance' | 'path' | 'mosaic'; x: number; y: number; w: number; h: number }

export interface TerrainLayout {
  hazards: Hazard[]
  bridges: Bridge[]
  decals: Decal[]
  spawns: { x: number; y: number }[]
  /** What the map card says about how it plays. */
  rule: string
}

export const TALL: Record<HazardKind, boolean> = {
  water: false, lava: false, chasm: false, terrace: false, foliage: true, wall: true, building: true,
}

const R = (x: number, y: number, w: number, h: number) => [x, y, x + w, y, x + w, y + h, x, y + h]

export const TERRAIN: Record<MapId, TerrainLayout> = {
  'seaside-market': {
    rule: 'Surf along the south shore. Weave between stalls, counters and planters.',
    hazards: [
      { kind: 'water', pts: [0, 840, 260, 880, 520, 852, 700, 905, 900, 912, 1100, 862, 1340, 892, 1600, 850, 1600, 1000, 0, 1000] },
    ],
    bridges: [{ kind: 'planks', x: 660, y: 870, w: 280, h: 130, vertical: true }],
    decals: [{ kind: 'path', x: 0, y: 440, w: 1600, h: 110 }],
    spawns: [{ x: 130, y: 120 }, { x: 1470, y: 760 }, { x: 1470, y: 120 }, { x: 130, y: 760 }],
  },
  'barangay-plaza': {
    rule: 'Houses hem in the corners. Fight around the fountain and the stage.',
    hazards: [
      { kind: 'building', pts: R(0, 0, 300, 170) },
      { kind: 'building', pts: R(1300, 0, 300, 170) },
      { kind: 'building', pts: R(620, 870, 360, 130) },
    ],
    bridges: [],
    decals: [{ kind: 'mosaic', x: 620, y: 300, w: 360, h: 360 }],
    spawns: [{ x: 390, y: 100 }, { x: 1420, y: 890 }, { x: 1210, y: 100 }, { x: 180, y: 890 }],
  },
  'bamboo-forest': {
    rule: 'Thickets and ponds wall off the clearings. Stick to the trails.',
    hazards: [
      { kind: 'foliage', pts: [0, 0, 1600, 0, 1600, 60, 1300, 92, 1000, 50, 700, 96, 400, 56, 0, 80] },
      { kind: 'foliage', pts: [0, 1000, 0, 930, 350, 900, 650, 946, 950, 905, 1250, 950, 1600, 920, 1600, 1000] },
      { kind: 'foliage', pts: [250, 200, 420, 170, 470, 300, 400, 420, 280, 400, 220, 300] },
      { kind: 'foliage', pts: [1150, 600, 1330, 580, 1380, 720, 1300, 820, 1180, 790, 1130, 690] },
      { kind: 'foliage', pts: [640, 570, 780, 545, 830, 650, 720, 730, 620, 670] },
      { kind: 'foliage', pts: [890, 200, 1040, 180, 1070, 300, 970, 360, 880, 300] },
      { kind: 'water', pts: [540, 250, 690, 228, 760, 320, 700, 420, 580, 410, 510, 330] },
      { kind: 'water', pts: [290, 650, 420, 630, 465, 720, 380, 790, 285, 745] },
    ],
    bridges: [{ kind: 'stone', x: 590, y: 300, w: 120, h: 60 }],
    decals: [{ kind: 'path', x: 120, y: 470, w: 1360, h: 70 }],
    spawns: [{ x: 120, y: 170 }, { x: 1480, y: 830 }, { x: 1480, y: 170 }, { x: 120, y: 840 }],
  },
  'volcanic-island': {
    rule: 'A lava river splits the island. Three stone bridges are the only way across.',
    hazards: [
      { kind: 'lava', pts: [740, 0, 860, 0, 880, 150, 830, 300, 900, 450, 860, 600, 920, 780, 880, 1000, 760, 1000, 790, 780, 740, 600, 780, 450, 720, 300, 760, 150] },
      { kind: 'lava', pts: [0, 0, 1600, 0, 1600, 50, 1200, 82, 800, 40, 400, 76, 0, 46] },
      { kind: 'lava', pts: [0, 1000, 1600, 1000, 1600, 950, 1200, 924, 800, 960, 400, 930, 0, 956] },
      { kind: 'lava', pts: [250, 380, 380, 360, 430, 460, 360, 560, 240, 530, 200, 450] },
      { kind: 'lava', pts: [1220, 420, 1350, 400, 1400, 500, 1330, 590, 1210, 570, 1180, 480] },
    ],
    bridges: [
      { kind: 'stone', x: 660, y: 190, w: 330, h: 96 },
      { kind: 'stone', x: 660, y: 490, w: 330, h: 96 },
      { kind: 'stone', x: 660, y: 790, w: 330, h: 96 },
    ],
    decals: [],
    spawns: [{ x: 130, y: 150 }, { x: 1470, y: 850 }, { x: 1470, y: 150 }, { x: 130, y: 850 }],
  },
  'midnight-fiesta': {
    rule: 'Shops box in the street. The dance floor is open ground below the stage.',
    hazards: [
      { kind: 'building', pts: R(0, 0, 420, 150) },
      { kind: 'building', pts: R(1180, 0, 420, 150) },
      { kind: 'building', pts: R(500, 880, 600, 120) },
    ],
    bridges: [],
    decals: [{ kind: 'dance', x: 600, y: 500, w: 400, h: 260 }],
    spawns: [{ x: 100, y: 250 }, { x: 1500, y: 900 }, { x: 1500, y: 250 }, { x: 100, y: 900 }],
  },
  'pirate-harbor': {
    rule: 'Open water everywhere. Stay on the wharves, piers and gangways.',
    hazards: [{ kind: 'water', pts: R(0, 0, 1600, 1000) }],
    bridges: [
      { kind: 'planks', x: 60, y: 60, w: 300, h: 880, vertical: true },
      { kind: 'planks', x: 1240, y: 60, w: 300, h: 880, vertical: true },
      { kind: 'planks', x: 360, y: 140, w: 880, h: 92 },
      { kind: 'planks', x: 360, y: 770, w: 880, h: 92 },
      { kind: 'planks', x: 610, y: 380, w: 380, h: 240 },
      { kind: 'planks', x: 755, y: 232, w: 90, h: 148, vertical: true },
      { kind: 'planks', x: 755, y: 620, w: 90, h: 150, vertical: true },
      { kind: 'planks', x: 360, y: 458, w: 250, h: 86 },
    ],
    decals: [],
    spawns: [{ x: 290, y: 110 }, { x: 1310, y: 890 }, { x: 1440, y: 110 }, { x: 200, y: 890 }],
  },
  'crystal-cavern': {
    rule: 'Cave walls pinch the lanes and chasms cut the floor. Cross where the rock holds.',
    hazards: [
      { kind: 'wall', pts: [0, 0, 1600, 0, 1600, 110, 1350, 142, 1100, 92, 800, 132, 500, 86, 250, 136, 0, 100] },
      { kind: 'wall', pts: [0, 1000, 1600, 1000, 1600, 890, 1300, 860, 1000, 912, 700, 872, 400, 916, 0, 880] },
      { kind: 'wall', pts: [0, 380, 120, 400, 160, 500, 110, 620, 0, 640] },
      { kind: 'wall', pts: [1600, 360, 1480, 390, 1440, 500, 1490, 610, 1600, 630] },
      { kind: 'chasm', pts: [290, 430, 560, 405, 590, 480, 320, 515] },
      { kind: 'chasm', pts: [1030, 515, 1300, 492, 1330, 568, 1060, 595] },
    ],
    bridges: [
      { kind: 'stone', x: 410, y: 390, w: 70, h: 140, vertical: true },
      { kind: 'stone', x: 1150, y: 480, w: 70, h: 140, vertical: true },
    ],
    decals: [],
    spawns: [{ x: 210, y: 220 }, { x: 1400, y: 790 }, { x: 1400, y: 220 }, { x: 210, y: 790 }],
  },
  'rice-terrace': {
    rule: 'Paddies drop away on both sides and a canal splits the square. Cross on the footbridges.',
    hazards: [
      { kind: 'terrace', pts: [0, 0, 170, 0, 192, 250, 150, 500, 200, 750, 170, 1000, 0, 1000] },
      { kind: 'terrace', pts: [1600, 0, 1430, 0, 1410, 250, 1450, 500, 1400, 750, 1430, 1000, 1600, 1000] },
      { kind: 'water', pts: [150, 482, 600, 460, 1000, 490, 1450, 466, 1450, 536, 1000, 556, 600, 530, 150, 548] },
    ],
    bridges: [
      { kind: 'planks', x: 360, y: 430, w: 130, h: 150, vertical: true },
      { kind: 'planks', x: 735, y: 440, w: 130, h: 150, vertical: true },
      { kind: 'planks', x: 1110, y: 430, w: 130, h: 150, vertical: true },
    ],
    decals: [],
    spawns: [{ x: 260, y: 90 }, { x: 1340, y: 910 }, { x: 1340, y: 90 }, { x: 260, y: 910 }],
  },
  'coconut-beach': {
    rule: 'The sea eats the east side. Take the jetty out, or hold the sand by the huts.',
    hazards: [
      { kind: 'water', pts: [1250, 0, 1600, 0, 1600, 1000, 900, 1000, 1050, 850, 1180, 650, 1150, 420, 1300, 200] },
      { kind: 'water', pts: [150, 330, 330, 310, 385, 430, 300, 520, 150, 500, 100, 420] },
    ],
    bridges: [
      { kind: 'planks', x: 1120, y: 470, w: 330, h: 90 },
      { kind: 'planks', x: 1400, y: 400, w: 150, h: 230, vertical: true },
    ],
    decals: [],
    spawns: [{ x: 100, y: 100 }, { x: 790, y: 910 }, { x: 1080, y: 100 }, { x: 100, y: 900 }],
  },
  'water-park': {
    rule: 'Pools and a lazy river carve up the deck. Bridges and the pool walkway connect it.',
    hazards: [
      { kind: 'water', pts: R(340, 280, 340, 200) },
      { kind: 'water', pts: R(920, 520, 340, 200) },
      { kind: 'water', pts: [770, 0, 830, 0, 842, 300, 818, 700, 832, 1000, 768, 1000, 758, 700, 782, 300] },
    ],
    bridges: [
      { kind: 'planks', x: 690, y: 130, w: 220, h: 90 },
      { kind: 'planks', x: 690, y: 450, w: 220, h: 100 },
      { kind: 'planks', x: 690, y: 780, w: 220, h: 90 },
      { kind: 'stone', x: 480, y: 270, w: 80, h: 220, vertical: true },
    ],
    decals: [],
    spawns: [{ x: 150, y: 150 }, { x: 1450, y: 850 }, { x: 1450, y: 150 }, { x: 150, y: 850 }],
  },
}

export const terrainOf = (id: MapId) => TERRAIN[id]

/* ───────────── Collision mask ───────────── */
/** Mask cells are 10px. 0 = walkable, 1 = low terrain (blocks feet), 2 = solid (blocks feet and paint). */
export const CELL = 10
export const MW = ARENA_W / CELL
export const MH = ARENA_H / CELL
/** Feet: the circle a character stands on, offset below their body centre. */
export const FOOT = 20
export const FEET_OFF = 14
/** Navigation cells for bots are 20px. */
export const NAV = 20
export const NW = ARENA_W / NAV
export const NH = ARENA_H / NAV

export interface Terrain {
  layout: TerrainLayout
  mask: Uint8Array
  /** 1 where a character's feet fit, on the coarse nav grid. */
  nav: Uint8Array
  spawns: { x: number; y: number }[]
}

const cache = new Map<string, Terrain>()

export function buildTerrain(map: ArenaMap): Terrain {
  const hit = cache.get(map.id)
  if (hit) return hit
  const layout = TERRAIN[map.id]
  const mask = new Uint8Array(MW * MH)
  for (let cy = 0; cy < MH; cy++) for (let cx = 0; cx < MW; cx++) {
    const x = cx * CELL + CELL / 2, y = cy * CELL + CELL / 2
    let v = 0
    for (const h of layout.hazards) {
      if (!inPoly(x, y, h.pts)) continue
      if (TALL[h.kind]) { v = 2; break }
      v = 1
    }
    if (v === 1 && layout.bridges.some((b) => x >= b.x && x <= b.x + b.w && y >= b.y && y <= b.y + b.h)) v = 0
    if (v !== 2 && map.obstacles.some((o) => x >= o.x && x <= o.x + o.w && y >= o.y && y <= o.y + o.h)) v = 2
    mask[cy * MW + cx] = v
  }
  const t: Terrain = { layout, mask, nav: new Uint8Array(NW * NH), spawns: [] }
  for (let cy = 0; cy < NH; cy++) for (let cx = 0; cx < NW; cx++) {
    t.nav[cy * NW + cx] = feetFit(t, cx * NAV + NAV / 2, cy * NAV + NAV / 2 - FEET_OFF, 3) ? 1 : 0
  }
  keepLargestRegion(t)
  t.spawns = layout.spawns.map((s) => nearestFree(t, s.x, s.y))
  cache.set(map.id, t)
  return t
}

/** The mask value under a point; outside the arena counts as solid. */
export function cellAt(t: Terrain, x: number, y: number) {
  if (x < 0 || y < 0 || x >= ARENA_W || y >= ARENA_H) return 2
  return t.mask[Math.floor(y / CELL) * MW + Math.floor(x / CELL)]
}

const RING = Array.from({ length: 12 }, (_, i) => [Math.cos((i / 12) * Math.PI * 2), Math.sin((i / 12) * Math.PI * 2)])

/** True when a character whose body centre is at x, y has every part of their feet on walkable ground. */
export function feetFit(t: Terrain, x: number, y: number, pad = 0) {
  const fy = y + FEET_OFF
  const r = FOOT + pad
  if (cellAt(t, x, fy) !== 0) return false
  for (const [c, s] of RING) if (cellAt(t, x + c * r, fy + s * r) !== 0) return false
  for (const [c, s] of RING) if (cellAt(t, x + c * r * 0.55, fy + s * r * 0.55) !== 0) return false
  return true
}

/**
 * Move a character from (x, y) by (dx, dy), stopping at restricted terrain and sliding along it.
 * Sub-stepped so a fast roll can never tunnel through a thin fence or a narrow lava crack.
 */
export function moveFeet(t: Terrain, x: number, y: number, dx: number, dy: number) {
  const steps = Math.max(1, Math.ceil(Math.hypot(dx, dy) / 6))
  const sx = dx / steps, sy = dy / steps
  let hitX = false, hitY = false
  for (let i = 0; i < steps; i++) {
    if (feetFit(t, x + sx, y + sy)) { x += sx; y += sy; continue }
    if (sx && feetFit(t, x + sx, y)) { x += sx; hitY = true; continue }
    if (sy && feetFit(t, x, y + sy)) { y += sy; hitX = true; continue }
    hitX = hitX || !!sx; hitY = hitY || !!sy
    break
  }
  return { x, y, hitX, hitY }
}

/** Paint flies over water, lava and chasms, but splats on walls, foliage, buildings and cover. */
export const blocksPaint = (t: Terrain, x: number, y: number) => cellAt(t, x, y) === 2

export function paintLine(t: Terrain, x0: number, y0: number, x1: number, y1: number) {
  const d = Math.hypot(x1 - x0, y1 - y0)
  const n = Math.max(1, Math.ceil(d / 8))
  for (let i = 1; i < n; i++) if (blocksPaint(t, x0 + ((x1 - x0) * i) / n, y0 + ((y1 - y0) * i) / n)) return false
  return true
}

/** Can a character walk the straight line from a to b? */
export function walkLine(t: Terrain, x0: number, y0: number, x1: number, y1: number) {
  const d = Math.hypot(x1 - x0, y1 - y0)
  const n = Math.max(1, Math.ceil(d / 10))
  for (let i = 1; i <= n; i++) if (!feetFit(t, x0 + ((x1 - x0) * i) / n, y0 + ((y1 - y0) * i) / n, 1)) return false
  return true
}

/* ───────────── Navigation ───────────── */
const navCell = (x: number, y: number) => {
  const cx = Math.max(0, Math.min(NW - 1, Math.floor(x / NAV)))
  const cy = Math.max(0, Math.min(NH - 1, Math.floor((y + FEET_OFF) / NAV)))
  return cy * NW + cx
}
const navPoint = (i: number) => ({ x: (i % NW) * NAV + NAV / 2, y: Math.floor(i / NW) * NAV + NAV / 2 - FEET_OFF })

/** The nearest body position to (x, y) whose feet stand on open ground. */
export function nearestFree(t: Terrain, x: number, y: number) {
  const start = navCell(x, y)
  if (t.nav[start]) return navPoint(start)
  const sx = start % NW, sy = Math.floor(start / NW)
  for (let r = 1; r < Math.max(NW, NH); r++) {
    let best = -1, bestD = Infinity
    for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
      if (Math.max(Math.abs(dx), Math.abs(dy)) !== r) continue
      const cx = sx + dx, cy = sy + dy
      if (cx < 0 || cy < 0 || cx >= NW || cy >= NH || !t.nav[cy * NW + cx]) continue
      const d = dx * dx + dy * dy
      if (d < bestD) { bestD = d; best = cy * NW + cx }
    }
    if (best >= 0) return navPoint(best)
  }
  return { x, y }
}

const DIRS = [[1, 0, 1], [-1, 0, 1], [0, 1, 1], [0, -1, 1], [1, 1, 1.414], [1, -1, 1.414], [-1, 1, 1.414], [-1, -1, 1.414]]

/** A* over the nav grid. Returns body-centre waypoints from just after `from` to `to`, or null when unreachable. */
export function findPath(t: Terrain, fx: number, fy: number, tx: number, ty: number): { x: number; y: number }[] | null {
  let s = navCell(fx, fy)
  if (!t.nav[s]) { const p = nearestFree(t, fx, fy); s = navCell(p.x, p.y) }
  let goal = navCell(tx, ty)
  if (!t.nav[goal]) { const p = nearestFree(t, tx, ty); goal = navCell(p.x, p.y) }
  if (s === goal) return [navPoint(goal)]
  const n = NW * NH
  const g = new Float32Array(n).fill(Infinity)
  const from = new Int32Array(n).fill(-1)
  const closed = new Uint8Array(n)
  const gx = goal % NW, gy = Math.floor(goal / NW)
  const h = (i: number) => Math.hypot((i % NW) - gx, Math.floor(i / NW) - gy)
  const open: number[] = [s]
  const f = new Float32Array(n).fill(Infinity)
  g[s] = 0; f[s] = h(s)
  while (open.length) {
    let bi = 0
    for (let i = 1; i < open.length; i++) if (f[open[i]] < f[open[bi]]) bi = i
    const cur = open[bi]
    open[bi] = open[open.length - 1]; open.pop()
    if (cur === goal) break
    if (closed[cur]) continue
    closed[cur] = 1
    const cx = cur % NW, cy = Math.floor(cur / NW)
    for (const [dx, dy, c] of DIRS) {
      const nx = cx + dx, ny = cy + dy
      if (nx < 0 || ny < 0 || nx >= NW || ny >= NH) continue
      const ni = ny * NW + nx
      if (!t.nav[ni] || closed[ni]) continue
      if (dx && dy && (!t.nav[cy * NW + nx] || !t.nav[ny * NW + cx])) continue
      const ng = g[cur] + c
      if (ng < g[ni]) { g[ni] = ng; f[ni] = ng + h(ni); from[ni] = cur; open.push(ni) }
    }
  }
  if (from[goal] < 0) return null
  const path: { x: number; y: number }[] = []
  for (let i = goal; i !== s && i >= 0; i = from[i]) path.push(navPoint(i))
  return path.reverse()
}

/** Bots only ever path through the main walkable region; sealed-off pockets are dropped. */
function keepLargestRegion(t: Terrain) {
  const label = new Int32Array(NW * NH)
  const sizes = regions(t, label)
  let best = 0
  for (let i = 1; i < sizes.length; i++) if (sizes[i] > sizes[best]) best = i
  for (let i = 0; i < NW * NH; i++) if (t.nav[i] && label[i] !== best + 1) t.nav[i] = 0
}

/** Sizes of the separate walkable regions, for validating layouts. */
export function regions(t: Terrain, label = new Int32Array(NW * NH)) {
  const sizes: number[] = []
  for (let i = 0; i < NW * NH; i++) {
    if (!t.nav[i] || label[i]) continue
    sizes.push(0)
    const id = sizes.length
    const stack = [i]; label[i] = id
    while (stack.length) {
      const c = stack.pop()!
      sizes[id - 1]++
      const cx = c % NW, cy = Math.floor(c / NW)
      for (const [dx, dy] of DIRS) {
        if (dx && dy) continue
        const nx = cx + dx, ny = cy + dy
        if (nx < 0 || ny < 0 || nx >= NW || ny >= NH) continue
        const ni = ny * NW + nx
        if (t.nav[ni] && !label[ni]) { label[ni] = id; stack.push(ni) }
      }
    }
  }
  return sizes
}

export function inPoly(x: number, y: number, p: number[]) {
  let inside = false
  for (let i = 0, j = p.length - 2; i < p.length; j = i, i += 2) {
    const xi = p[i], yi = p[i + 1], xj = p[j], yj = p[j + 1]
    if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside
  }
  return inside
}
