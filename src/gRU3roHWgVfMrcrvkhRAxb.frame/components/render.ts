// Canvas renderer for the SPLATIK arena: floor, persistent paint, obstacles, fighters and effects.
import type { ArenaMap, CharId, ObstacleKind } from '../../shared/splatik/data'
import { CHARACTERS } from '../../shared/splatik/data'
import { W, H, RADIUS, lobPos, myFighter } from './engine'
import type { Game, Fighter, PaintSplat } from './engine'
import { TERRAIN } from '../../shared/splatik/terrain'
import type { Hazard, Bridge, Decal } from '../../shared/splatik/terrain'
import { getAtlas, loadAtlas, newTrack, advance, drawTrack } from '../../shared/splatik/spriteAtlas'
import type { AnimTrack } from '../../shared/splatik/spriteAtlas'

const INK = '#21182E'
const SHAPES: Record<CharId, 'triangle' | 'circle' | 'square' | 'diamond'> = { mango: 'triangle', tiki: 'circle', miso: 'square', ube: 'diamond' }

export interface Renderer {
  floor: HTMLCanvasElement
  paint: HTMLCanvasElement
  paintCtx: CanvasRenderingContext2D
  images: Partial<Record<CharId, HTMLImageElement>>
  /** The map's painted arena floor, drawn from its preview art. */
  arena: HTMLImageElement
  /** Each fighter's animation state machine. */
  tracks: Partial<Record<CharId, AnimTrack>>
  /** The dimmed world around the arena, baked once at half resolution. */
  surround: HTMLCanvasElement | null
}

const SUR_X = -900, SUR_Y = -560, SUR_W = W + 1800, SUR_H = H + 1120

export function createRenderer(map: ArenaMap): Renderer {
  const floor = document.createElement('canvas')
  floor.width = W; floor.height = H
  const fctx = floor.getContext('2d')!
  drawFloor(fctx, map)
  drawTerrain(fctx, map)
  // The painted floor replaces the procedural one as soon as it arrives; terrain is painted over it
  // from the same geometry the collision mask is built from, so what you see is what blocks you.
  const arena = new Image()
  const r: Renderer = { floor, paint: document.createElement('canvas'), paintCtx: null as unknown as CanvasRenderingContext2D, images: {}, arena, tracks: {}, surround: null }
  arena.onload = () => {
    drawArenaFloor(fctx, arena, map); drawTerrain(fctx, map)
    const sur = document.createElement('canvas')
    sur.width = SUR_W / 2; sur.height = SUR_H / 2
    const sc = sur.getContext('2d')!
    sc.fillStyle = map.edge; sc.fillRect(0, 0, sur.width, sur.height)
    sc.globalAlpha = 0.55; sc.drawImage(arena, 0, 0, sur.width, sur.height); sc.globalAlpha = 1
    sc.fillStyle = 'rgba(33,24,46,.35)'; sc.fillRect(0, 0, sur.width, sur.height)
    r.surround = sur
  }
  arena.src = map.arena
  const paint = r.paint
  paint.width = W; paint.height = H
  r.paintCtx = paint.getContext('2d')!
  for (const c of CHARACTERS) {
    const img = new Image()
    img.decoding = 'async'
    img.src = c.art
    r.images[c.id] = img
    // Cut and clean the HD animation atlas during the countdown; fighters use a
    // portrait stand-in until each atlas is ready so nobody starts invisible.
    loadAtlas(c.id).catch(() => {})
  }
  return r
}

export interface Camera { x: number; y: number; zoom: number }
export interface DrawOpts { shapeMarkers: boolean; highContrast: boolean; aimLine: boolean }

export function draw(ctx: CanvasRenderingContext2D, g: Game, r: Renderer, cam: Camera, vw: number, vh: number, opts: DrawOpts) {
  // Bake new paint into the persistent paint layer.
  for (const s of g.pendingSplats) blob(r.paintCtx, s)
  g.pendingSplats.length = 0

  const map = g.map
  ctx.save()
  ctx.fillStyle = map.edge
  ctx.fillRect(0, 0, vw, vh)

  const sx = g.shake ? (Math.random() - 0.5) * g.shake : 0
  const sy = g.shake ? (Math.random() - 0.5) * g.shake : 0
  ctx.translate(vw / 2 + sx, vh / 2 + sy)
  ctx.scale(cam.zoom, cam.zoom)
  ctx.translate(-cam.x, -cam.y)

  // Surroundings: the same painted place, dimmed, so the arena sits inside its world.
  if (r.surround) ctx.drawImage(r.surround, SUR_X, SUR_Y, SUR_W, SUR_H)
  drawEdge(ctx, map, g.time)

  // Arena frame
  roundRect(ctx, -26, -26, W + 52, H + 52, 34)
  ctx.fillStyle = map.frame.main; ctx.fill()
  ctx.lineWidth = 6; ctx.strokeStyle = INK; ctx.stroke()
  roundRect(ctx, -12, -12, W + 24, H + 24, 22)
  ctx.fillStyle = map.frame.trim; ctx.fill()
  ctx.stroke()

  ctx.drawImage(r.floor, 0, 0)
  drawLiveTerrain(ctx, map, g.time)
  for (const b of TERRAIN[map.id].bridges) drawBridge(ctx, b)
  ctx.globalAlpha = 0.92
  ctx.drawImage(r.paint, 0, 0)
  ctx.globalAlpha = 1
  ctx.lineWidth = 5; ctx.strokeStyle = INK
  ctx.strokeRect(0, 0, W, H)

  // Shadows first so obstacles and fighters sit on the floor.
  ctx.fillStyle = 'rgba(33,24,46,.28)'
  for (const o of map.obstacles) if (o.kind !== 'pool') { roundRect(ctx, o.x + 8, o.y + 12, o.w, o.h, 14); ctx.fill() }
  ctx.fillStyle = 'rgba(33,24,46,.2)'
  for (const f of g.fighters) if (f.alive) { ctx.beginPath(); ctx.ellipse(f.x, f.y + FEET, 22, 7, 0, 0, Math.PI * 2); ctx.fill() }

  for (const o of map.obstacles) drawObstacle(ctx, o.kind, o.x, o.y, o.w, o.h, map, g.time)

  // Player aim guide
  const me = myFighter(g)
  if (opts.aimLine && me.alive && g.phase !== 'over') {
    ctx.save()
    ctx.setLineDash([10, 12])
    ctx.lineCap = 'round'
    ctx.lineWidth = 5
    ctx.strokeStyle = 'rgba(255,241,214,.55)'
    ctx.beginPath()
    ctx.moveTo(me.x + Math.cos(me.aim) * (RADIUS + 16), me.y + Math.sin(me.aim) * (RADIUS + 16))
    ctx.lineTo(me.x + Math.cos(me.aim) * me.range, me.y + Math.sin(me.aim) * me.range)
    ctx.stroke()
    ctx.restore()
  }

  // Shots
  for (const s of g.shots) {
    const a = Math.atan2(s.vy, s.vx)
    ctx.save()
    ctx.translate(s.x, s.y); ctx.rotate(a)
    ctx.fillStyle = s.color; ctx.globalAlpha = 0.45
    ctx.beginPath(); ctx.ellipse(-14, 0, 16, 5, 0, 0, Math.PI * 2); ctx.fill()
    ctx.globalAlpha = 1
    ctx.beginPath(); ctx.ellipse(0, 0, 11, 8, 0, 0, Math.PI * 2)
    ctx.fill(); ctx.lineWidth = 3; ctx.strokeStyle = INK; ctx.stroke()
    ctx.fillStyle = 'rgba(255,255,255,.6)'
    ctx.beginPath(); ctx.ellipse(2, -3, 4, 2, 0, 0, Math.PI * 2); ctx.fill()
    ctx.restore()
  }

  // Lobs: landing ring, shadow, then the airborne paint bomb.
  for (const l of g.lobs) {
    const p = lobPos(l)
    ctx.save()
    ctx.setLineDash([8, 8]); ctx.lineWidth = 4; ctx.strokeStyle = l.color
    ctx.globalAlpha = 0.5 + 0.5 * l.t
    ctx.beginPath(); ctx.arc(l.x1, l.y1, 95 * (0.6 + 0.4 * l.t), 0, Math.PI * 2); ctx.stroke()
    ctx.restore()
    ctx.fillStyle = 'rgba(33,24,46,.3)'
    ctx.beginPath(); ctx.ellipse(p.x, p.y + 10, 16, 7, 0, 0, Math.PI * 2); ctx.fill()
    ctx.beginPath(); ctx.arc(p.x, p.y - p.z, 15, 0, Math.PI * 2)
    ctx.fillStyle = l.color; ctx.fill(); ctx.lineWidth = 4; ctx.strokeStyle = INK; ctx.stroke()
    ctx.fillStyle = 'rgba(255,255,255,.55)'
    ctx.beginPath(); ctx.arc(p.x - 5, p.y - p.z - 5, 4, 0, Math.PI * 2); ctx.fill()
  }

  // Fighters, back to front
  // Knocked-out fighters stay on the floor playing their knockout until they respawn.
  const order = [...g.fighters].filter((f) => f.alive || g.time - f.koAt < KO_SHOWN).sort((a, b) => a.y - b.y)
  for (const f of order) drawFighter(ctx, f, g, r, opts)

  // Particles
  for (const p of g.particles) {
    ctx.globalAlpha = Math.min(1, p.life / p.max * 1.6)
    ctx.fillStyle = p.color
    ctx.beginPath(); ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2); ctx.fill()
    ctx.lineWidth = 2; ctx.strokeStyle = INK; ctx.stroke()
  }
  ctx.globalAlpha = 1

  // Floating text
  ctx.textAlign = 'center'
  ctx.font = '34px "Lilita One", "Arial Black", sans-serif'
  for (const fl of g.floaters) {
    ctx.globalAlpha = Math.min(1, fl.life * 2)
    ctx.lineWidth = 8; ctx.strokeStyle = INK; ctx.lineJoin = 'round'
    ctx.strokeText(fl.text, fl.x, fl.y)
    ctx.fillStyle = fl.color === '#42E0B1' ? '#42E0B1' : '#FFF1D6'
    ctx.fillText(fl.text, fl.x, fl.y)
  }
  ctx.globalAlpha = 1
  ctx.restore()
}

function drawFighter(ctx: CanvasRenderingContext2D, f: Fighter, g: Game, r: Renderer, opts: DrawOpts) {
  const t = g.time

  ctx.save()
  ctx.translate(f.x, f.y + FEET)

  // Contact shadow on the ground, shrinking as a knocked-out fighter fades.
  if (f.alive || t - f.koAt < KO_SHOWN) {
    ctx.save()
    ctx.globalAlpha = f.alive ? 1 : Math.max(0, Math.min(1, (KO_SHOWN - (t - f.koAt)) / 0.35))
    ctx.fillStyle = 'rgba(33,24,46,.32)'
    ctx.beginPath(); ctx.ellipse(0, 0, 30, 10, 0, 0, Math.PI * 2); ctx.fill()
    ctx.restore()
  }

  // Full-body HD sprite, frame by frame from the character's atlas, chosen by the animation state machine.
  // Until the atlas finishes loading (common during the opening countdown), draw a portrait stand-in
  // so fighters are never invisible at match start.
  const atlas = getAtlas(f.id)
  const fade = f.alive ? 1 : Math.max(0, Math.min(1, (KO_SHOWN - (t - f.koAt)) / 0.35))
  if (atlas) {
    const track = (r.tracks[f.id] ??= newTrack(t, f.face))
    // Face where you are shooting while shooting, otherwise where you are going.
    const speed = Math.hypot(f.vx, f.vy)
    const shooting = f.firing || t - f.lastShotAt < 0.7 || t - f.lastLobAt < 0.5
    const dir = !shooting && speed > f.speed * 0.15 ? Math.atan2(f.vy, f.vx) : f.aim

    advance(track, atlas, {
      dir,
      t, alive: f.alive, koAt: f.koAt, spawnedAt: f.spawnedAt,
      moving: Math.hypot(f.vx, f.vy) / Math.max(1, f.speed),
      rollStart: f.rollUntil > 0 ? f.rollUntil - ROLL_TIME : -99, rollUntil: f.rollUntil > 0 ? f.rollUntil : -99,
      hitAt: f.hitAt, lastShotAt: f.lastShotAt, lastLobAt: f.lastLobAt,
      firing: f.firing, refilling: f.refilling,
      outcome: g.phase === 'over' ? (g.winner?.ids.includes(f.id) ? 'victory' : 'defeat') : null,
    })
    drawTrack(ctx, atlas, track, t, {
      alpha: fade,
      flash: t < f.hitFlashUntil ? 0.55 : 0,
      outline: opts.highContrast ? '#FFFFFF' : undefined,
    })
  } else {
    drawFallbackFighter(ctx, f, r.images[f.id], fade, t < f.hitFlashUntil)
  }
  if (!f.alive) { ctx.restore(); return }

  // Team ring in Duo Dash, on the ground around the feet
  if (f.team) {
    ctx.beginPath(); ctx.ellipse(0, 0, 32, 12, 0, 0, Math.PI * 2)
    ctx.lineWidth = 5; ctx.strokeStyle = f.team === 'sun' ? '#FFB800' : '#00BFFF'; ctx.stroke()
  }

  ctx.translate(0, -FEET)

  // Spawn shield
  if (t < f.shieldUntil) {
    ctx.save(); ctx.setLineDash([6, 6]); ctx.lineWidth = 3; ctx.strokeStyle = '#FFF1D6'
    ctx.globalAlpha = 0.5 + 0.5 * Math.sin(t * 20)
    ctx.beginPath(); ctx.ellipse(0, -14, 40, 52, 0, 0, Math.PI * 2); ctx.stroke(); ctx.restore()
  }

  // Refilling drip
  if (f.refilling) {
    const y = -RADIUS - 92 - ((t * 40) % 10)
    ctx.beginPath(); ctx.moveTo(0, y - 12); ctx.quadraticCurveTo(10, y + 2, 0, y + 8); ctx.quadraticCurveTo(-10, y + 2, 0, y - 12)
    ctx.fillStyle = '#00BFFF'; ctx.fill(); ctx.lineWidth = 3; ctx.strokeStyle = INK; ctx.stroke()
  }

  // Name + health above
  const barW = 64
  const top = -RADIUS - 58
  ctx.font = '17px "Lilita One", "Arial Black", sans-serif'
  ctx.textAlign = 'center'
  ctx.lineJoin = 'round'
  const label = f.isPlayer ? 'YOU' : f.name
  ctx.lineWidth = 6; ctx.strokeStyle = INK; ctx.strokeText(label, opts.shapeMarkers ? 8 : 0, top - 6)
  ctx.fillStyle = f.isPlayer ? '#FFB800' : '#FFF1D6'; ctx.fillText(label, opts.shapeMarkers ? 8 : 0, top - 6)
  if (opts.shapeMarkers) {
    const w = ctx.measureText(label).width
    shape(ctx, SHAPES[f.id], -w / 2 - 4, top - 12, 7, f.color)
  }
  roundRect(ctx, -barW / 2, top, barW, 11, 5)
  ctx.fillStyle = '#3D2C55'; ctx.fill()
  const hpW = Math.max(0, (f.hp / f.maxHp) * (barW - 4))
  if (hpW > 0) { roundRect(ctx, -barW / 2 + 2, top + 2, hpW, 7, 3); ctx.fillStyle = f.isPlayer ? '#42E0B1' : f.team && myFighter(g).team === f.team ? '#00BFFF' : '#FF4D5E'; ctx.fill() }
  roundRect(ctx, -barW / 2, top, barW, 11, 5)
  ctx.lineWidth = 3; ctx.strokeStyle = INK; ctx.stroke()
  // Segment ticks: one per splat
  ctx.lineWidth = 2
  for (let hp = 25; hp < f.maxHp; hp += 25) {
    const x = -barW / 2 + 2 + (hp / f.maxHp) * (barW - 4)
    ctx.beginPath(); ctx.moveTo(x, top + 2); ctx.lineTo(x, top + 9); ctx.stroke()
  }
  ctx.restore()
}

/* ───────────── Terrain ───────────── */
/** Where a sprite's feet touch the ground, below the body centre the engine tracks. */
const FEET = 22
/** Matches the engine's roll length, so the roll animation spans the whole dodge. */
const ROLL_TIME = 0.26
/** How long a knocked-out fighter stays visible on the floor. */
const KO_SHOWN = 1.9

/** Stand-in while the HD atlas is still downloading: portrait clip, or a solid colored body. */
function drawFallbackFighter(
  ctx: CanvasRenderingContext2D,
  f: Fighter,
  img: HTMLImageElement | undefined,
  alpha: number,
  flash: boolean,
) {
  ctx.save()
  ctx.globalAlpha *= alpha
  const face = f.face < 0 ? -1 : 1
  ctx.scale(face, 1)

  const ready = !!(img && img.complete && img.naturalWidth > 0)
  if (ready) {
    ctx.beginPath()
    ctx.ellipse(0, -46, 40, 52, 0, 0, Math.PI * 2)
    ctx.save()
    ctx.clip()
    // Character art is framed portrait-style; crop to the upper body for a readable stand-in.
    const iw = img!.naturalWidth, ih = img!.naturalHeight
    const side = Math.min(iw, ih * 0.85)
    const sx = (iw - side) / 2, sy = ih * 0.05
    ctx.drawImage(img!, sx, sy, side, side, -48, -100, 96, 96)
    ctx.restore()
    ctx.beginPath()
    ctx.ellipse(0, -46, 40, 52, 0, 0, Math.PI * 2)
    ctx.lineWidth = 5
    ctx.strokeStyle = INK
    ctx.stroke()
    // Soft colored rim so the stand-in still reads as that fighter's color.
    ctx.beginPath()
    ctx.ellipse(0, -46, 40, 52, 0, 0, Math.PI * 2)
    ctx.lineWidth = 3
    ctx.strokeStyle = f.color
    ctx.globalAlpha *= 0.85
    ctx.stroke()
  } else {
    // Solid body until the portrait image arrives.
    ctx.beginPath()
    ctx.ellipse(0, -46, 36, 48, 0, 0, Math.PI * 2)
    ctx.fillStyle = f.color
    ctx.fill()
    ctx.lineWidth = 5
    ctx.strokeStyle = INK
    ctx.stroke()
    ctx.beginPath()
    ctx.arc(-10, -58, 5, 0, Math.PI * 2)
    ctx.arc(10, -58, 5, 0, Math.PI * 2)
    ctx.fillStyle = INK
    ctx.fill()
    ctx.beginPath()
    ctx.arc(0, -42, 10, 0.15, Math.PI - 0.15)
    ctx.lineWidth = 3
    ctx.stroke()
  }

  if (flash) {
    ctx.globalCompositeOperation = 'source-atop'
    ctx.globalAlpha *= 0.55
    ctx.fillStyle = '#FFFFFF'
    ctx.beginPath()
    ctx.ellipse(0, -46, 40, 52, 0, 0, Math.PI * 2)
    ctx.fill()
  }
  ctx.restore()
}

function polyPath(c: CanvasRenderingContext2D, pts: number[]) {
  c.beginPath()
  for (let i = 0; i < pts.length; i += 2) i ? c.lineTo(pts[i], pts[i + 1]) : c.moveTo(pts[i], pts[i + 1])
  c.closePath()
}

/** Bakes restricted terrain and floor decals onto the floor layer. */
function drawTerrain(c: CanvasRenderingContext2D, map: ArenaMap) {
  const layout = TERRAIN[map.id]
  for (const d of layout.decals) drawDecal(c, d)
  // Low terrain first, tall terrain over it.
  const sorted = [...layout.hazards].sort((a, b) => Number(isTall(a)) - Number(isTall(b)))
  for (const h of sorted) drawHazard(c, h, map)
}

const isTall = (h: Hazard) => h.kind === 'foliage' || h.kind === 'wall' || h.kind === 'building'

function drawHazard(c: CanvasRenderingContext2D, h: Hazard, map: ArenaMap) {
  c.save()
  c.lineJoin = 'round'
  const inside = (fn: () => void) => { c.save(); polyPath(c, h.pts); c.clip(); fn(); c.restore() }
  const [x0, y0, x1, y1] = bounds(h.pts)
  switch (h.kind) {
    case 'water': {
      polyPath(c, h.pts); c.fillStyle = '#16A6E8'; c.fill()
      inside(() => {
        polyPath(c, h.pts); c.lineWidth = 26; c.strokeStyle = '#4FCBF2'; c.stroke()
        c.fillStyle = 'rgba(255,255,255,.12)'
        for (let y = y0 + 20; y < y1; y += 46) for (let x = x0 + ((y / 46) % 2) * 40; x < x1; x += 90) { c.beginPath(); c.ellipse(x, y, 22, 5, 0, 0, Math.PI * 2); c.fill() }
      })
      polyPath(c, h.pts); c.lineWidth = 10; c.strokeStyle = 'rgba(255,255,255,.75)'; c.stroke()
      polyPath(c, h.pts); c.lineWidth = 4; c.strokeStyle = INK; c.stroke()
      break
    }
    case 'lava': {
      polyPath(c, h.pts); c.fillStyle = '#FF7900'; c.fill()
      inside(() => {
        polyPath(c, h.pts); c.lineWidth = 30; c.strokeStyle = '#C8340E'; c.stroke()
        c.fillStyle = '#FFB800'
        for (let y = y0 + 30; y < y1; y += 60) for (let x = x0 + ((y / 60) % 2) * 50; x < x1; x += 110) { c.beginPath(); c.ellipse(x, y, 26, 10, 0.3, 0, Math.PI * 2); c.fill() }
      })
      polyPath(c, h.pts); c.lineWidth = 12; c.strokeStyle = '#2A2226'; c.stroke()
      polyPath(c, h.pts); c.lineWidth = 4; c.strokeStyle = INK; c.stroke()
      break
    }
    case 'chasm': {
      polyPath(c, h.pts); c.fillStyle = '#0B0812'; c.fill()
      inside(() => { polyPath(c, h.pts); c.lineWidth = 22; c.strokeStyle = '#2A2038'; c.stroke() })
      polyPath(c, h.pts); c.lineWidth = 8; c.strokeStyle = 'rgba(168,85,247,.7)'; c.stroke()
      polyPath(c, h.pts); c.lineWidth = 4; c.strokeStyle = INK; c.stroke()
      break
    }
    case 'terrace': {
      polyPath(c, h.pts); c.fillStyle = '#4E9A34'; c.fill()
      inside(() => {
        c.strokeStyle = '#7CC254'; c.lineWidth = 5
        for (let y = y0 + 14; y < y1; y += 26) { c.beginPath(); c.moveTo(x0, y); c.lineTo(x1, y + 8); c.stroke() }
        c.strokeStyle = '#2F6A8A'; c.lineWidth = 3
        for (let y = y0 + 120; y < y1; y += 240) { c.beginPath(); c.moveTo(x0, y); c.lineTo(x1, y + 20); c.stroke() }
      })
      polyPath(c, h.pts); c.lineWidth = 14; c.strokeStyle = '#8B5A2B'; c.stroke()
      polyPath(c, h.pts); c.lineWidth = 4; c.strokeStyle = INK; c.stroke()
      break
    }
    case 'foliage': {
      polyPath(c, h.pts); c.fillStyle = '#2F7A3A'; c.fill()
      inside(() => {
        const rnd = seeded(x0 + y0)
        for (let y = y0; y < y1 + 20; y += 26) for (let x = x0; x < x1 + 20; x += 26) {
          c.beginPath(); c.arc(x + rnd() * 14, y + rnd() * 14, 14 + rnd() * 8, 0, Math.PI * 2)
          c.fillStyle = rnd() > 0.5 ? '#3FA34D' : '#2F8A3E'; c.fill(); c.lineWidth = 2.5; c.strokeStyle = 'rgba(33,24,46,.45)'; c.stroke()
        }
        c.fillStyle = '#6FBF3F'
        for (let i = 0; i < 18; i++) { const x = x0 + rnd() * (x1 - x0), y = y0 + rnd() * (y1 - y0); c.beginPath(); c.arc(x, y, 6, 0, Math.PI * 2); c.fill() }
      })
      polyPath(c, h.pts); c.lineWidth = 5; c.strokeStyle = INK; c.stroke()
      break
    }
    case 'wall': {
      polyPath(c, h.pts); c.fillStyle = '#1E1729'; c.fill()
      inside(() => {
        polyPath(c, h.pts); c.lineWidth = 28; c.strokeStyle = '#4A3E5E'; c.stroke()
        const rnd = seeded(x0 * 3 + y0)
        for (let i = 0; i < 14; i++) { const x = x0 + rnd() * (x1 - x0), y = y0 + rnd() * (y1 - y0); c.beginPath(); c.moveTo(x, y - 9); c.lineTo(x + 5, y); c.lineTo(x, y + 9); c.lineTo(x - 5, y); c.closePath(); c.fillStyle = rnd() > 0.5 ? '#A855F7' : '#00BFFF'; c.fill() }
      })
      polyPath(c, h.pts); c.lineWidth = 5; c.strokeStyle = INK; c.stroke()
      break
    }
    case 'building': {
      c.save(); c.translate(8, 12); polyPath(c, h.pts); c.fillStyle = 'rgba(33,24,46,.3)'; c.fill(); c.restore()
      polyPath(c, h.pts); c.fillStyle = map.edgeKind === 'night' ? '#3D2C55' : '#D9603B'; c.fill()
      inside(() => {
        c.strokeStyle = map.edgeKind === 'night' ? '#2A1F3D' : '#B04A2B'; c.lineWidth = 4
        for (let y = y0 + 18; y < y1; y += 22) { c.beginPath(); c.moveTo(x0, y); c.lineTo(x1, y); c.stroke() }
        c.fillStyle = map.edgeKind === 'night' ? '#FFB800' : '#FFF1D6'
        for (let x = x0 + 40; x < x1 - 30; x += 90) { roundRect(c, x, y1 - 46, 30, 26, 5); c.fill(); c.lineWidth = 3; c.strokeStyle = INK; c.stroke() }
      })
      polyPath(c, h.pts); c.lineWidth = 5; c.strokeStyle = INK; c.stroke()
      break
    }
  }
  c.restore()
}

/** Moving water and lava, clipped to the same polygons that stop your feet. */
function drawLiveTerrain(c: CanvasRenderingContext2D, map: ArenaMap, t: number) {
  for (const h of TERRAIN[map.id].hazards) {
    if (h.kind !== 'water' && h.kind !== 'lava') continue
    const [x0, y0, x1, y1] = bounds(h.pts)
    c.save(); polyPath(c, h.pts); c.clip()
    if (h.kind === 'water') {
      c.strokeStyle = 'rgba(255,255,255,.55)'; c.lineWidth = 4; c.lineCap = 'round'
      c.beginPath()
      for (let y = y0 + 30; y < y1; y += 64) for (let x = x0 + ((y / 64) % 2) * 60; x < x1; x += 130) {
        const o = Math.sin(t * 1.6 + x * 0.013 + y * 0.02) * 12
        c.moveTo(x + o, y); c.quadraticCurveTo(x + 18 + o, y - 9, x + 36 + o, y)
      }
      c.stroke()
    } else {
      for (let y = y0 + 40; y < y1; y += 80) for (let x = x0 + ((y / 80) % 2) * 70; x < x1; x += 150) {
        const k = (Math.sin(t * 2.2 + x * 0.05 + y * 0.03) + 1) / 2
        c.beginPath(); c.arc(x, y, 6 + k * 10, 0, Math.PI * 2)
        c.fillStyle = `rgba(255,241,214,${0.15 + k * 0.4})`; c.fill()
      }
    }
    c.restore()
  }
}

function drawBridge(c: CanvasRenderingContext2D, b: Bridge) {
  c.save()
  c.fillStyle = 'rgba(33,24,46,.3)'; roundRect(c, b.x + 5, b.y + 8, b.w, b.h, 8); c.fill()
  roundRect(c, b.x, b.y, b.w, b.h, 8)
  c.fillStyle = b.kind === 'planks' ? '#B07A4A' : '#8A8494'; c.fill()
  c.save(); roundRect(c, b.x, b.y, b.w, b.h, 8); c.clip()
  if (b.kind === 'planks') {
    c.strokeStyle = '#7A4E28'; c.lineWidth = 3
    if (b.vertical) for (let y = b.y + 18; y < b.y + b.h; y += 18) { c.beginPath(); c.moveTo(b.x, y); c.lineTo(b.x + b.w, y); c.stroke() }
    else for (let x = b.x + 18; x < b.x + b.w; x += 18) { c.beginPath(); c.moveTo(x, b.y); c.lineTo(x, b.y + b.h); c.stroke() }
    c.fillStyle = '#C8874E'
    if (b.vertical) { c.fillRect(b.x, b.y, 6, b.h); c.fillRect(b.x + b.w - 6, b.y, 6, b.h) } else { c.fillRect(b.x, b.y, b.w, 6); c.fillRect(b.x, b.y + b.h - 6, b.w, 6) }
  } else {
    c.strokeStyle = '#5E5868'; c.lineWidth = 3
    for (let y = b.y; y < b.y + b.h; y += 32) for (let x = b.x + ((y - b.y) / 32 % 2) * 22; x < b.x + b.w; x += 44) { roundRect(c, x + 2, y + 2, 40, 28, 6); c.stroke() }
  }
  c.restore()
  roundRect(c, b.x, b.y, b.w, b.h, 8); c.lineWidth = 4; c.strokeStyle = INK; c.stroke()
  c.restore()
}

function drawDecal(c: CanvasRenderingContext2D, d: Decal) {
  c.save()
  if (d.kind === 'dance') {
    const cols = ['#FF529C', '#A855F7', '#00BFFF', '#FFB800']
    const s = 50
    for (let y = d.y, j = 0; y < d.y + d.h; y += s, j++) for (let x = d.x, i = 0; x < d.x + d.w; x += s, i++) {
      c.fillStyle = cols[(i + j * 2) % 4]; c.globalAlpha = 0.6; c.fillRect(x, y, s, s)
    }
    c.globalAlpha = 1
    c.lineWidth = 4; c.strokeStyle = INK; c.strokeRect(d.x, d.y, d.w, d.h)
  } else if (d.kind === 'path') {
    roundRect(c, d.x, d.y, d.w, d.h, d.h / 2); c.fillStyle = 'rgba(255,241,214,.22)'; c.fill()
  } else {
    const cx = d.x + d.w / 2, cy = d.y + d.h / 2
    for (let i = 0; i < 16; i++) {
      const a = (i / 16) * Math.PI * 2
      c.beginPath(); c.moveTo(cx, cy); c.arc(cx, cy, d.w / 2, a, a + Math.PI / 16); c.closePath()
      c.fillStyle = i % 2 ? 'rgba(255,184,0,.35)' : 'rgba(217,96,59,.3)'; c.fill()
    }
  }
  c.restore()
}

function bounds(p: number[]) {
  let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity
  for (let i = 0; i < p.length; i += 2) { x0 = Math.min(x0, p[i]); x1 = Math.max(x1, p[i]); y0 = Math.min(y0, p[i + 1]); y1 = Math.max(y1, p[i + 1]) }
  return [x0, y0, x1, y1]
}

/* ───────────── Floor & surroundings ───────────── */
function drawArenaFloor(c: CanvasRenderingContext2D, img: HTMLImageElement, map: ArenaMap) {
  // Cover-fit the painting into the 1600 × 1000 arena.
  const s = Math.max(W / img.naturalWidth, H / img.naturalHeight)
  const sw = W / s, sh = H / s
  c.fillStyle = map.floor
  c.fillRect(0, 0, W, H)
  c.drawImage(img, (img.naturalWidth - sw) / 2, (img.naturalHeight - sh) / 2, sw, sh, 0, 0, W, H)
  // A soft inner vignette keeps fighters and paint readable at the edges.
  const v = c.createRadialGradient(W / 2, H / 2, H * 0.35, W / 2, H / 2, W * 0.62)
  v.addColorStop(0, 'rgba(33,24,46,0)')
  v.addColorStop(1, 'rgba(33,24,46,.22)')
  c.fillStyle = v
  c.fillRect(0, 0, W, H)
}

function drawFloor(c: CanvasRenderingContext2D, map: ArenaMap) {
  const rnd = seeded(map.id.length * 97 + map.name.charCodeAt(0))
  c.fillStyle = map.floor
  c.fillRect(0, 0, W, H)
  const dark = 'rgba(33,24,46,.14)'
  if (map.pattern === 'tiles') {
    const s = 100
    for (let y = 0; y < H; y += s) for (let x = 0; x < W; x += s) {
      if (((x + y) / s) % 2 === 0) { c.fillStyle = map.floorAlt; c.fillRect(x, y, s, s) }
    }
    c.strokeStyle = dark; c.lineWidth = 3
    for (let x = 0; x <= W; x += s) { c.beginPath(); c.moveTo(x, 0); c.lineTo(x, H); c.stroke() }
    for (let y = 0; y <= H; y += s) { c.beginPath(); c.moveTo(0, y); c.lineTo(W, y); c.stroke() }
  } else if (map.pattern === 'planks') {
    const s = 50
    for (let y = 0; y < H; y += s) {
      c.fillStyle = (y / s) % 2 ? map.floorAlt : map.floor
      c.fillRect(0, y, W, s)
      c.strokeStyle = dark; c.lineWidth = 3
      c.beginPath(); c.moveTo(0, y); c.lineTo(W, y); c.stroke()
      for (let x = ((y / s) % 3) * 70; x < W; x += 210) { c.beginPath(); c.moveTo(x, y); c.lineTo(x, y + s); c.stroke() }
      c.fillStyle = 'rgba(33,24,46,.25)'
      for (let x = ((y / s) % 3) * 70 + 10; x < W; x += 210) { c.beginPath(); c.arc(x, y + 12, 2.5, 0, 7); c.arc(x, y + s - 12, 2.5, 0, 7); c.fill() }
    }
  } else if (map.pattern === 'pooltile') {
    c.strokeStyle = 'rgba(255,255,255,.45)'; c.lineWidth = 2
    for (let x = 0; x <= W; x += 50) { c.beginPath(); c.moveTo(x, 0); c.lineTo(x, H); c.stroke() }
    for (let y = 0; y <= H; y += 50) { c.beginPath(); c.moveTo(0, y); c.lineTo(W, y); c.stroke() }
  } else if (map.pattern === 'stone') {
    const s = 80
    for (let y = 0; y < H; y += s) for (let x = (y / s) % 2 ? -s / 2 : 0; x < W; x += s) {
      c.fillStyle = rnd() > 0.5 ? map.floorAlt : map.floor
      roundRect(c, x + 4 + rnd() * 4, y + 4 + rnd() * 4, s - 10, s - 10, 16); c.fill()
      c.strokeStyle = 'rgba(0,0,0,.22)'; c.lineWidth = 3; c.stroke()
    }
  } else {
    // grass, sand, dirt: speckled texture
    const n = map.pattern === 'sand' ? 900 : 500
    for (let i = 0; i < n; i++) {
      const x = rnd() * W, y = rnd() * H
      c.fillStyle = rnd() > 0.5 ? map.floorAlt : 'rgba(255,255,255,.12)'
      if (map.pattern === 'grass') {
        c.strokeStyle = map.floorAlt; c.lineWidth = 3; c.lineCap = 'round'
        c.beginPath(); c.moveTo(x, y); c.lineTo(x - 4, y - 10); c.moveTo(x, y); c.lineTo(x + 4, y - 9); c.stroke()
      } else {
        c.beginPath(); c.arc(x, y, map.pattern === 'sand' ? 2 + rnd() * 2 : 4 + rnd() * 10, 0, 7); c.fill()
      }
    }
  }
}

function drawEdge(c: CanvasRenderingContext2D, map: ArenaMap, t: number) {
  const k = map.edgeKind
  c.save()
  if (k === 'ocean' || k === 'water') {
    // One path, one stroke: hundreds of separate strokes were the costliest thing drawn each frame.
    c.strokeStyle = 'rgba(255,255,255,.5)'; c.lineWidth = 5; c.lineCap = 'round'
    c.beginPath()
    for (let y = -400; y < H + 400; y += 70) for (let x = -700; x < W + 700; x += 140) {
      if (x > 0 && x < W - 40 && y > 10 && y < H) continue
      const o = Math.sin(t * 1.2 + x * 0.01 + y) * 10
      c.moveTo(x + o, y); c.quadraticCurveTo(x + 20 + o, y - 10, x + 40 + o, y)
    }
    c.stroke()
  } else if (k === 'lava') {
    for (let i = 0; i < 40; i++) {
      const x = ((i * 397) % (W + 1000)) - 500, y = ((i * 211) % (H + 700)) - 350
      if (x > -60 && x < W + 60 && y > -60 && y < H + 60) continue
      c.fillStyle = i % 2 ? '#FFB800' : '#FF4D5E'
      c.beginPath(); c.arc(x, y, 12 + 6 * Math.sin(t * 3 + i), 0, 7); c.fill()
    }
  } else if (k === 'foliage' || k === 'terrace') {
    for (let i = 0; i < 60; i++) {
      const x = ((i * 433) % (W + 1000)) - 500, y = ((i * 271) % (H + 700)) - 350
      if (x > -80 && x < W + 80 && y > -80 && y < H + 80) continue
      c.fillStyle = i % 3 ? 'rgba(0,0,0,.14)' : 'rgba(255,255,255,.12)'
      c.beginPath(); c.arc(x, y, 40 + (i % 4) * 12, 0, 7); c.fill()
    }
  } else {
    for (let i = 0; i < 50; i++) {
      const x = ((i * 523) % (W + 1000)) - 500, y = ((i * 307) % (H + 700)) - 350
      if (x > -60 && x < W + 60 && y > -60 && y < H + 60) continue
      c.globalAlpha = 0.4 + 0.4 * Math.sin(t * 2 + i)
      c.fillStyle = k === 'cave' ? '#A855F7' : '#FFB800'
      c.beginPath(); c.arc(x, y, 3 + (i % 3), 0, 7); c.fill()
    }
  }
  c.restore()
}

/* ───────────── Obstacles ───────────── */
function drawObstacle(c: CanvasRenderingContext2D, kind: ObstacleKind, x: number, y: number, w: number, h: number, map: ArenaMap, t: number) {
  c.save()
  c.lineWidth = 4; c.strokeStyle = INK; c.lineJoin = 'round'
  const cx = x + w / 2, cy = y + h / 2
  switch (kind) {
    case 'stall': {
      roundRect(c, x, y + h * 0.35, w, h * 0.65, 10); c.fillStyle = '#B07A4A'; c.fill(); c.stroke()
      const stripes = 6
      for (let i = 0; i < stripes; i++) {
        c.fillStyle = i % 2 ? '#FFF1D6' : map.frame.trim === '#42E0B1' ? '#FF529C' : map.frame.main
        c.fillRect(x + (w / stripes) * i, y, w / stripes, h * 0.45)
      }
      roundRect(c, x, y, w, h * 0.45, 8); c.stroke()
      for (let i = 0; i < 4; i++) { c.beginPath(); c.arc(x + w * (0.2 + i * 0.2), y + h * 0.7, 9, 0, 7); c.fillStyle = ['#FFB800', '#FF7900', '#42E0B1', '#FF529C'][i]; c.fill(); c.lineWidth = 3; c.stroke() }
      break
    }
    case 'crate': {
      roundRect(c, x, y, w, h, 8); c.fillStyle = '#C8874E'; c.fill(); c.stroke()
      c.strokeStyle = '#8B5A2B'; c.lineWidth = 6
      c.strokeRect(x + 10, y + 10, w - 20, h - 20)
      c.beginPath(); c.moveTo(x + 12, y + 12); c.lineTo(x + w - 12, y + h - 12); c.stroke()
      c.strokeStyle = INK; c.lineWidth = 4; roundRect(c, x, y, w, h, 8); c.stroke()
      break
    }
    case 'barrel': {
      c.beginPath(); c.arc(cx, cy, Math.min(w, h) / 2, 0, 7); c.fillStyle = '#A0622D'; c.fill(); c.stroke()
      c.beginPath(); c.arc(cx, cy, Math.min(w, h) / 2 - 9, 0, 7); c.lineWidth = 4; c.strokeStyle = '#5A2A0C'; c.stroke()
      c.beginPath(); c.arc(cx - 6, cy - 6, 5, 0, 7); c.fillStyle = 'rgba(255,255,255,.35)'; c.fill()
      break
    }
    case 'palm': case 'umbrella': {
      const r = Math.min(w, h) / 2 + (kind === 'palm' ? 18 : 6)
      const sway = Math.sin(t * 1.5 + x) * 0.05
      c.translate(cx, cy); c.rotate(sway)
      const n = kind === 'palm' ? 7 : 8
      for (let i = 0; i < n; i++) {
        const a = (i / n) * Math.PI * 2
        c.beginPath()
        if (kind === 'palm') {
          c.moveTo(0, 0)
          c.quadraticCurveTo(Math.cos(a - 0.4) * r * 0.9, Math.sin(a - 0.4) * r * 0.9, Math.cos(a) * r, Math.sin(a) * r)
          c.quadraticCurveTo(Math.cos(a + 0.4) * r * 0.6, Math.sin(a + 0.4) * r * 0.6, 0, 0)
          c.fillStyle = i % 2 ? '#3FA34D' : '#2F8A3E'
        } else {
          c.moveTo(0, 0); c.arc(0, 0, r, a, a + (Math.PI * 2) / n)
          c.fillStyle = i % 2 ? '#FFF1D6' : map.frame.main
        }
        c.closePath(); c.fill(); c.lineWidth = 3.5; c.stroke()
      }
      c.beginPath(); c.arc(0, 0, 8, 0, 7); c.fillStyle = kind === 'palm' ? '#8B5A2B' : '#FFB800'; c.fill(); c.stroke()
      break
    }
    case 'planter': {
      roundRect(c, x, y, w, h, 12); c.fillStyle = '#D9603B'; c.fill(); c.stroke()
      roundRect(c, x + 7, y + 7, w - 14, h - 14, 8); c.fillStyle = '#3FA34D'; c.fill(); c.lineWidth = 3; c.stroke()
      for (let i = 0; i < Math.floor(w / 34); i++) {
        const fx = x + 20 + i * 34, fy = cy + (i % 2 ? -6 : 6)
        for (let p = 0; p < 5; p++) { const a = (p / 5) * Math.PI * 2; c.beginPath(); c.arc(fx + Math.cos(a) * 6, fy + Math.sin(a) * 6, 5, 0, 7); c.fillStyle = i % 2 ? '#FF529C' : '#FFB800'; c.fill() }
        c.beginPath(); c.arc(fx, fy, 3.5, 0, 7); c.fillStyle = '#FFF1D6'; c.fill()
      }
      break
    }
    case 'bamboo': {
      const vertical = h > w
      const n = Math.max(2, Math.floor((vertical ? w : h) / 22))
      for (let i = 0; i < n; i++) {
        const s = (vertical ? w : h) / n
        if (vertical) { roundRect(c, x + i * s + 2, y, s - 4, h, 8) } else { roundRect(c, x, y + i * s + 2, w, s - 4, 8) }
        c.fillStyle = i % 2 ? '#6FBF3F' : '#5AA832'; c.fill(); c.lineWidth = 3; c.stroke()
        for (let k = 1; k < 4; k++) {
          c.beginPath()
          if (vertical) { c.moveTo(x + i * s + 2, y + (h / 4) * k); c.lineTo(x + i * s + s - 2, y + (h / 4) * k) } else { c.moveTo(x + (w / 4) * k, y + i * s + 2); c.lineTo(x + (w / 4) * k, y + i * s + s - 2) }
          c.stroke()
        }
      }
      break
    }
    case 'rock': {
      c.beginPath()
      const pts = 9
      for (let i = 0; i <= pts; i++) {
        const a = (i / pts) * Math.PI * 2
        const rr = 0.86 + ((i * 37) % 7) / 50
        const px = cx + Math.cos(a) * (w / 2) * rr, py = cy + Math.sin(a) * (h / 2) * rr
        i ? c.lineTo(px, py) : c.moveTo(px, py)
      }
      c.closePath(); c.fillStyle = map.edgeKind === 'lava' ? '#2A2226' : '#7D7A86'; c.fill(); c.stroke()
      c.beginPath(); c.ellipse(cx - w * 0.15, cy - h * 0.15, w * 0.18, h * 0.1, -0.4, 0, 7); c.fillStyle = 'rgba(255,255,255,.22)'; c.fill()
      if (map.edgeKind === 'lava') { c.strokeStyle = '#FF7900'; c.lineWidth = 3; c.beginPath(); c.moveTo(cx - w * 0.2, cy); c.lineTo(cx, cy + h * 0.15); c.lineTo(cx + w * 0.2, cy + h * 0.05); c.stroke() }
      break
    }
    case 'lantern': {
      const glow = 0.25 + 0.1 * Math.sin(t * 3)
      c.beginPath(); c.arc(cx, cy, w * 0.75, 0, 7); c.fillStyle = `rgba(255,184,0,${glow})`; c.fill()
      c.beginPath()
      for (let i = 0; i < 10; i++) { const a = (i / 10) * Math.PI * 2 - Math.PI / 2; const rr = i % 2 ? w * 0.24 : w * 0.5; c.lineTo(cx + Math.cos(a) * rr, cy + Math.sin(a) * rr) }
      c.closePath(); c.fillStyle = '#FF529C'; c.fill(); c.stroke()
      c.beginPath(); c.arc(cx, cy, w * 0.16, 0, 7); c.fillStyle = '#FFB800'; c.fill(); c.stroke()
      break
    }
    case 'crystal': {
      const shards = [[-0.3, 0.4, 0.22, 0.9], [0, 0.5, 0.28, 1.1], [0.3, 0.4, 0.2, 0.8]]
      for (const [ox, oy, sw, sh] of shards) {
        const bx = cx + ox * w, by = y + h * (oy + 0.5)
        c.beginPath(); c.moveTo(bx - sw * w, by); c.lineTo(bx - sw * w * 0.6, by - sh * h * 0.7); c.lineTo(bx, by - sh * h); c.lineTo(bx + sw * w * 0.6, by - sh * h * 0.7); c.lineTo(bx + sw * w, by); c.closePath()
        c.fillStyle = '#A855F7'; c.fill(); c.stroke()
        c.beginPath(); c.moveTo(bx, by - sh * h * 0.9); c.lineTo(bx, by - 6); c.strokeStyle = '#E9D5FF'; c.lineWidth = 3; c.stroke(); c.strokeStyle = INK; c.lineWidth = 4
      }
      break
    }
    case 'hut': {
      roundRect(c, x + 8, y + h * 0.3, w - 16, h * 0.7, 8); c.fillStyle = '#C8874E'; c.fill(); c.stroke()
      c.beginPath(); c.moveTo(x - 6, y + h * 0.5); c.lineTo(cx, y - 4); c.lineTo(x + w + 6, y + h * 0.5); c.closePath()
      c.fillStyle = '#E8B44A'; c.fill(); c.stroke()
      c.strokeStyle = '#B07A20'; c.lineWidth = 3
      for (let i = 1; i < 6; i++) { c.beginPath(); c.moveTo(cx, y + 4); c.lineTo(x + (w / 6) * i, y + h * 0.48); c.stroke() }
      c.strokeStyle = INK; c.lineWidth = 4
      roundRect(c, cx - 16, y + h * 0.62, 32, h * 0.38 - 4, 6); c.fillStyle = '#5A2A0C'; c.fill(); c.stroke()
      break
    }
    case 'slide': {
      roundRect(c, x, y, w, h, h / 2); c.fillStyle = map.frame.trim; c.fill(); c.stroke()
      roundRect(c, x + 12, y + 14, w - 24, h - 28, (h - 28) / 2); c.fillStyle = '#FFF1D6'; c.fill(); c.lineWidth = 3; c.stroke()
      break
    }
    case 'fence': {
      const vertical = h > w
      c.fillStyle = '#C8874E'
      if (vertical) { roundRect(c, cx - 4, y, 8, h, 3); c.fill(); c.stroke() } else { roundRect(c, x, cy - 4, w, 8, 3); c.fill(); c.stroke() }
      const n = Math.max(2, Math.round((vertical ? h : w) / 40))
      for (let i = 0; i <= n; i++) {
        const px = vertical ? cx : x + (w / n) * i, py = vertical ? y + (h / n) * i : cy
        roundRect(c, px - 7, py - 12, 14, 20, 4); c.fillStyle = '#8B5A2B'; c.fill(); c.stroke()
      }
      break
    }
    case 'fountain': {
      const r = Math.min(w, h) / 2
      c.beginPath(); c.arc(cx, cy, r, 0, 7); c.fillStyle = '#E9C9A0'; c.fill(); c.stroke()
      c.beginPath(); c.arc(cx, cy, r - 16, 0, 7); c.fillStyle = '#16A6E8'; c.fill(); c.lineWidth = 3; c.stroke()
      c.strokeStyle = 'rgba(255,255,255,.6)'
      for (let i = 0; i < 3; i++) { const rr = ((t * 30 + i * 18) % 50) + 14; c.globalAlpha = 1 - (rr - 14) / 50; c.beginPath(); c.arc(cx, cy, rr, 0, 7); c.stroke() }
      c.globalAlpha = 1; c.strokeStyle = INK; c.lineWidth = 4
      c.beginPath(); c.arc(cx, cy, 14, 0, 7); c.fillStyle = '#D9603B'; c.fill(); c.stroke()
      c.beginPath(); c.arc(cx, cy - 4 - Math.abs(Math.sin(t * 4)) * 4, 6, 0, 7); c.fillStyle = '#8FE6FF'; c.fill(); c.lineWidth = 2.5; c.stroke()
      break
    }
    case 'stage': {
      roundRect(c, x, y, w, h, 10); c.fillStyle = '#5B21B6'; c.fill(); c.stroke()
      roundRect(c, x + 8, y + 8, w - 16, h * 0.62, 8); c.fillStyle = '#A855F7'; c.fill(); c.lineWidth = 3; c.stroke()
      for (let i = 0; i < Math.floor(w / 30); i++) {
        const on = Math.sin(t * 5 + i) > 0
        c.beginPath(); c.arc(x + 18 + i * 30, y + h - 14, 5, 0, 7); c.fillStyle = on ? '#FFB800' : '#3D2C55'; c.fill(); c.lineWidth = 2; c.stroke()
      }
      break
    }
    case 'pool': {
      roundRect(c, x - 8, y - 8, w + 16, h + 16, 24); c.fillStyle = '#FFF1D6'; c.fill(); c.stroke()
      roundRect(c, x, y, w, h, 18); c.fillStyle = '#16A6E8'; c.fill(); c.stroke()
      c.strokeStyle = 'rgba(255,255,255,.6)'; c.lineWidth = 3
      for (let i = 0; i < 4; i++) { const yy = y + 30 + i * 32; const o = Math.sin(t * 2 + i) * 12; c.beginPath(); c.moveTo(x + 30 + o, yy); c.quadraticCurveTo(x + 60 + o, yy - 10, x + 90 + o, yy); c.stroke() }
      break
    }
  }
  c.restore()
}

/* ───────────── Helpers ───────────── */
function blob(c: CanvasRenderingContext2D, s: PaintSplat) {
  const rnd = seeded(s.seed)
  c.save()
  c.fillStyle = s.color
  c.beginPath()
  const n = 11
  for (let i = 0; i <= n; i++) {
    const a = (i / n) * Math.PI * 2
    const rr = s.r * (0.72 + rnd() * 0.5)
    const px = s.x + Math.cos(a) * rr, py = s.y + Math.sin(a) * rr
    i ? c.lineTo(px, py) : c.moveTo(px, py)
  }
  c.closePath(); c.fill()
  for (let i = 0; i < 5; i++) {
    const a = rnd() * Math.PI * 2, d = s.r * (1.1 + rnd() * 0.7)
    c.beginPath(); c.arc(s.x + Math.cos(a) * d, s.y + Math.sin(a) * d, s.r * (0.1 + rnd() * 0.16), 0, 7); c.fill()
  }
  c.restore()
}

function shape(c: CanvasRenderingContext2D, kind: 'triangle' | 'circle' | 'square' | 'diamond', x: number, y: number, r: number, color: string) {
  c.beginPath()
  if (kind === 'circle') c.arc(x, y, r, 0, 7)
  else if (kind === 'square') c.rect(x - r, y - r, r * 2, r * 2)
  else if (kind === 'triangle') { c.moveTo(x, y - r - 1); c.lineTo(x + r + 1, y + r); c.lineTo(x - r - 1, y + r); c.closePath() }
  else { c.moveTo(x, y - r - 2); c.lineTo(x + r + 2, y); c.lineTo(x, y + r + 2); c.lineTo(x - r - 2, y); c.closePath() }
  c.fillStyle = color; c.fill(); c.lineWidth = 3; c.strokeStyle = INK; c.stroke()
}

export function roundRect(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) {
  const rr = Math.min(r, w / 2, h / 2)
  c.beginPath()
  c.moveTo(x + rr, y)
  c.arcTo(x + w, y, x + w, y + h, rr)
  c.arcTo(x + w, y + h, x, y + h, rr)
  c.arcTo(x, y + h, x, y, rr)
  c.arcTo(x, y, x + w, y, rr)
  c.closePath()
}

function seeded(seed: number) {
  let s = Math.floor(seed * 9301) % 233280 || 1
  return () => { s = (s * 9301 + 49297) % 233280; return s / 233280 }
}
