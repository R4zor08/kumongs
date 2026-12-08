import React from 'react'
import { motion } from 'framer-motion'
import type { Character, ArenaMap, ObstacleKind } from './data'
import { sfx } from './audio'
import { IconBack } from './icons'
import { useSettings, prefersReducedMotion } from './settings'
import { TERRAIN } from './terrain'
import type { HazardKind } from './terrain'

export const EASE = [0.23, 1, 0.32, 1] as const

/* ───────────── Paint splash ───────────── */
export function Splat({ color, className, style }: { color: string; className?: string; style?: React.CSSProperties }) {
  return (
    <svg viewBox="0 0 100 100" className={className} style={style} aria-hidden>
      <path
        d="M52 8c6 0 7 12 13 13s12-8 17-3-4 13 0 18 15 2 15 9-11 7-12 13 9 12 4 17-13-2-17 3-1 15-9 15-7-11-13-12-12 9-17 4 2-13-3-17-15 0-15-8 11-8 12-14-9-12-4-17 13 1 17-4-1-14 7-15 4 8 9 6 2-12 9-12Z"
        fill={color} stroke="#21182E" strokeWidth={3} strokeLinejoin="round"
      />
      <circle cx="90" cy="14" r="5" fill={color} stroke="#21182E" strokeWidth={2.5} />
      <circle cx="10" cy="86" r="4" fill={color} stroke="#21182E" strokeWidth={2.5} />
      <ellipse cx="40" cy="36" rx="9" ry="5" fill="#fff" opacity={0.45} transform="rotate(-30 40 36)" />
    </svg>
  )
}

/* ───────────── Logo ───────────── */
export function SplatikLogo({ size = 'lg', tagline = true, float = true }: { size?: 'sm' | 'md' | 'lg'; tagline?: boolean; float?: boolean }) {
  const text = size === 'lg' ? 'text-[44px] sm:text-[64px] lg:text-[84px] short:text-[44px]' : size === 'md' ? 'text-[36px] sm:text-[48px]' : 'text-[26px]'
  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.9, y: -12 }}
      animate={{ opacity: 1, scale: 1, y: 0 }}
      transition={{ duration: 0.3, ease: EASE }}
      className={`relative inline-flex select-none flex-col items-center ${float ? 'anim-float' : ''}`}
    >
      <Splat color="#00BFFF" className="absolute -left-[8%] -top-[18%] w-[30%] -rotate-12" />
      <Splat color="#FF529C" className="absolute -bottom-[6%] -right-[8%] w-[26%] rotate-45" />
      <Splat color="#42E0B1" className="absolute -right-[2%] -top-[22%] w-[13%]" />
      <span className={`relative font-display italic leading-none tracking-wide ${text}`} style={{ transform: 'skewX(-6deg)' }}>
        {'SPLATIK'.split('').map((ch, i) => (
          <span
            key={i}
            className="stroke-ink inline-block"
            style={{
              color: ['#FFB800', '#FFB800', '#FFC933', '#FFB800', '#FFC933', '#FFB800', '#FFB800'][i],
              transform: `translateY(${[0, -3, 2, -2, 3, -1, 1][i]}px) rotate(${[-4, 2, -2, 3, -3, 2, -2][i]}deg)`,
              textShadow: '0 0.09em 0 #21182E, 0 0.04em 0 #FF7900',
            }}
          >
            {ch}
          </span>
        ))}
      </span>
      {tagline && (
        <span className="stroke-ink relative -mt-1 font-display text-[13px] tracking-[0.18em] text-cream sm:text-base">
          SPLASH. ROLL. RULE.
        </span>
      )}
    </motion.div>
  )
}

/* ───────────── Buttons ───────────── */
const TONES = {
  gold: { face: 'linear-gradient(#FFD54A, #FFB800 55%, #FF8A00)', rim: '#B85A00' },
  mint: { face: 'linear-gradient(#7DF5CF, #42E0B1 55%, #1BB88A)', rim: '#0B7356' },
  blue: { face: 'linear-gradient(#6EE0FF, #00BFFF 55%, #0090E0)', rim: '#005391' },
  red: { face: 'linear-gradient(#FF8C96, #FF4D5E 55%, #E02A40)', rim: '#861226' },
  pink: { face: 'linear-gradient(#FF8CC0, #FF529C 55%, #E5307E)', rim: '#8E1450' },
  purple: { face: 'linear-gradient(#5A437A, #3D2C55 60%, #2E2140)', rim: '#130D1C' },
}
export type Tone = keyof typeof TONES

export function ArcadeButton({
  tone = 'gold', size = 'md', children, icon, onClick, disabled, className = '', full, title,
}: {
  tone?: Tone; size?: 'sm' | 'md' | 'lg'; children?: React.ReactNode; icon?: React.ReactNode
  onClick?: () => void; disabled?: boolean; className?: string; full?: boolean; title?: string
}) {
  const t = TONES[tone]
  const pad = size === 'lg' ? 'h-14 px-7 text-2xl short:h-12 short:text-xl' : size === 'sm' ? 'h-9 px-3 text-sm' : 'h-11 px-5 text-lg'
  return (
    <button
      type="button"
      title={title}
      disabled={disabled}
      onClick={() => { if (!disabled) { sfx.click(); onClick?.() } }}
      className={`group relative inline-flex shrink-0 items-center justify-center gap-2 whitespace-nowrap rounded-2xl border-[3px] border-ink font-display tracking-wide text-white transition-[transform,box-shadow,filter] duration-[120ms] ease-out enabled:active:translate-y-[3px] disabled:cursor-not-allowed disabled:grayscale-[0.8] disabled:opacity-60 ${pad} ${full ? 'w-full' : ''} ${className}`}
      style={{ background: t.face, boxShadow: `inset 0 -5px 0 ${t.rim}, 0 5px 0 #21182E` }}
    >
      <span className="pointer-events-none absolute inset-x-2 top-1 h-[38%] rounded-xl bg-white/35" />
      {icon && <span className="relative">{icon}</span>}
      {children && <span className="stroke-ink relative">{children}</span>}
    </button>
  )
}

export function RoundButton({ children, onClick, label, tone = 'purple', size = 44, active }: {
  children: React.ReactNode; onClick?: () => void; label: string; tone?: Tone; size?: number; active?: boolean
}) {
  const t = TONES[tone]
  return (
    <button
      type="button"
      aria-label={label}
      title={label}
      onClick={() => { sfx.click(); onClick?.() }}
      className={`relative grid shrink-0 place-items-center rounded-full border-[3px] border-ink transition-transform duration-[120ms] ease-out active:translate-y-[3px] ${active ? 'ring-4 ring-gold' : ''}`}
      style={{ width: size, height: size, background: t.face, boxShadow: `inset 0 -4px 0 ${t.rim}, 0 4px 0 #21182E` }}
    >
      <span className="pointer-events-none absolute inset-x-[18%] top-[8%] h-[34%] rounded-full bg-white/30" />
      <span className="relative">{children}</span>
    </button>
  )
}

export function GlossyPlayButton({ onClick, label = 'PLAY!' }: { onClick?: () => void; label?: string }) {
  return (
    <button
      type="button"
      onClick={() => { sfx.confirm(); onClick?.() }}
      className="group relative h-[92px] w-[280px] transition-transform duration-[140ms] ease-out hover:scale-[1.03] active:translate-y-[5px] active:scale-[0.98] sm:h-[110px] sm:w-[340px] short:h-[78px] short:w-[240px]"
    >
      <Splat color="#00BFFF" className="absolute -left-7 -top-7 w-24 -rotate-12 sm:w-28" />
      <Splat color="#FF529C" className="absolute -bottom-6 -right-6 w-20 rotate-45 sm:w-24" />
      <span
        className="absolute inset-0 overflow-hidden rounded-[28px] border-4 border-brown"
        style={{ background: 'linear-gradient(#FFE27A, #FFB800 48%, #FF9500 80%, #FF7900)', boxShadow: 'inset 0 -9px 0 #C25400, inset 0 4px 0 rgba(255,255,255,.6), 0 8px 0 #5A2A0C, 0 14px 24px rgba(33,24,46,.45)' }}
      >
        <span className="absolute inset-x-4 top-2 h-[36%] rounded-[20px] bg-white/40" />
        <span className="anim-shine absolute -left-1/3 top-0 h-full w-1/4 bg-white/35" />
      </span>
      <span className="stroke-brown relative font-display text-[52px] italic leading-none text-white sm:text-[64px] short:text-[44px]" style={{ transform: 'skewX(-8deg)', display: 'inline-block' }}>
        {label}
      </span>
    </button>
  )
}

export function CircleNavButton({ icon, label, onClick, accent = '#FFB800' }: { icon: React.ReactNode; label: string; onClick?: () => void; accent?: string }) {
  return (
    <button
      type="button"
      onClick={() => { sfx.click(); onClick?.() }}
      className="group flex w-[76px] flex-col items-center transition-transform duration-[120ms] ease-out active:translate-y-[3px] sm:w-[104px] short:w-[72px]"
    >
      <span
        className="relative grid h-14 w-14 place-items-center rounded-full border-[3px] border-ink transition-transform duration-150 ease-out group-hover:-translate-y-1 sm:h-[72px] sm:w-[72px] short:h-12 short:w-12"
        style={{ background: 'linear-gradient(#FFE27A, #FFB800 55%, #FF8A00)', boxShadow: 'inset 0 -5px 0 #B85A00, 0 5px 0 #21182E' }}
      >
        <span className="pointer-events-none absolute inset-x-3 top-1 h-[34%] rounded-full bg-white/40" />
        <span className="absolute inset-[5px] rounded-full border-2 border-white/40" />
        <span className="relative [&>svg]:h-8 [&>svg]:w-8 sm:[&>svg]:h-10 sm:[&>svg]:w-10 short:[&>svg]:h-7 short:[&>svg]:w-7">{icon}</span>
      </span>
      <span
        className="stroke-ink -mt-2 whitespace-nowrap rounded-lg border-[3px] border-ink px-2 py-0.5 font-display text-[11px] tracking-wide text-white sm:text-sm short:text-[10px]"
        style={{ background: '#3D2C55', boxShadow: `inset 0 -3px 0 ${accent}` }}
      >
        {label}
      </span>
    </button>
  )
}

/* ───────────── Panels & layout ───────────── */
export function Panel({ children, className = '', tone = 'ink' }: { children: React.ReactNode; className?: string; tone?: 'ink' | 'gold' }) {
  return (
    <div
      className={`relative rounded-3xl border-[3px] border-ink ${className}`}
      style={{
        background: '#2E2140',
        boxShadow: tone === 'gold' ? 'inset 0 0 0 3px #FFB800, inset 0 -6px 0 rgba(0,0,0,.25), 0 6px 0 #21182E' : 'inset 0 0 0 2px #4E3A6B, inset 0 -6px 0 rgba(0,0,0,.25), 0 6px 0 #21182E',
      }}
    >
      {children}
    </div>
  )
}

export function TropicalBackground({ image, tint = 'rgba(33,24,46,0.35)', particles = true, children, className = '' }: {
  image: string; tint?: string; particles?: boolean; children?: React.ReactNode; className?: string
}) {
  const s = useSettings()
  const still = prefersReducedMotion(s)
  return (
    <div className={`relative h-screen w-full overflow-hidden bg-ink font-body text-cream ${still ? 'reduce-motion' : ''} ${s.readableText ? 'text-[17px]' : ''} ${className}`}>
      <img src={image} alt="" className="absolute inset-0 h-full w-full scale-105 object-cover" draggable={false} />
      <div className="absolute inset-0" style={{ background: tint }} />
      {particles && !still && (
        <div className="pointer-events-none absolute inset-0">
          {PARTICLES.map((p, i) => (
            <span
              key={i}
              className="anim-rise absolute rounded-full border-2 border-ink"
              style={{ left: `${p.x}%`, bottom: `${p.y}%`, width: p.s, height: p.s, background: p.c, animationDelay: `${p.d}s`, animationDuration: `${p.t}s` }}
            />
          ))}
        </div>
      )}
      <div className="relative h-full w-full">{children}</div>
    </div>
  )
}

const PARTICLES = [
  { x: 8, y: 6, s: 10, c: '#FF529C', d: 0, t: 5 }, { x: 22, y: 12, s: 7, c: '#00BFFF', d: 1.4, t: 6 },
  { x: 41, y: 4, s: 9, c: '#FFB800', d: 2.6, t: 5.5 }, { x: 63, y: 10, s: 8, c: '#42E0B1', d: 0.8, t: 6.5 },
  { x: 78, y: 5, s: 11, c: '#A855F7', d: 2, t: 5 }, { x: 91, y: 14, s: 7, c: '#FF7900', d: 3.2, t: 6 },
]

export function ScreenHeader({ title, subtitle, onBack, right }: { title: string; subtitle?: string; onBack?: () => void; right?: React.ReactNode }) {
  return (
    <header className="relative z-10 flex items-center gap-3 px-3 pt-3 sm:px-6 sm:pt-4 short:pt-2">
      {onBack && (
        <ArcadeButton tone="purple" size="sm" onClick={onBack} icon={<IconBack size={22} />} className="!h-11 !w-12 !px-0" title="Back" />
      )}
      <div className="min-w-0 flex-1">
        <h1 className="stroke-ink truncate font-display text-[26px] italic leading-none text-gold sm:text-[40px] short:text-[26px]" style={{ transform: 'skewX(-6deg)' }}>
          {title}
        </h1>
        {subtitle && <p className="mt-1 truncate text-xs font-extrabold text-cream/90 sm:text-sm short:hidden">{subtitle}</p>}
      </div>
      {right}
    </header>
  )
}

/* ───────────── Character frame & motifs ───────────── */
export function Motif({ char, className }: { char: Character['id']; className?: string }) {
  if (char === 'mango')
    return (
      <svg viewBox="0 0 40 40" className={className} aria-hidden>
        <path d="M4 22C8 8 22 4 30 8 24 12 16 22 4 22Z" fill="#3FA34D" stroke="#21182E" strokeWidth={2.5} strokeLinejoin="round" />
        <ellipse cx="25" cy="27" rx="10" ry="9" fill="#FF9A1F" stroke="#21182E" strokeWidth={2.5} />
        <ellipse cx="22" cy="24" rx="3" ry="2" fill="#FFE27A" />
      </svg>
    )
  if (char === 'tiki')
    return (
      <svg viewBox="0 0 40 40" className={className} aria-hidden>
        <path d="M2 30c6-10 16-12 22-6-6 0-7 6-2 8 5 1 10-2 12-6 3 8-6 12-16 12S2 34 2 30Z" fill="#00BFFF" stroke="#21182E" strokeWidth={2.5} strokeLinejoin="round" />
        <path d="M24 4c8 4 12 12 10 18-6-2-10-8-10-18Z" fill="#FF7900" stroke="#21182E" strokeWidth={2.5} strokeLinejoin="round" />
      </svg>
    )
  if (char === 'miso')
    return (
      <svg viewBox="0 0 40 40" className={className} aria-hidden>
        {[0, 72, 144, 216, 288].map((a) => (
          <ellipse key={a} cx="20" cy="11" rx="7" ry="9" fill="#FF529C" stroke="#21182E" strokeWidth={2.5} transform={`rotate(${a} 20 20)`} />
        ))}
        <circle cx="20" cy="20" r="4.5" fill="#FFB800" stroke="#21182E" strokeWidth={2.5} />
      </svg>
    )
  return (
    <svg viewBox="0 0 40 40" className={className} aria-hidden>
      <path d="M8 36l4-20 6-8 5 10-3 18Z" fill="#A855F7" stroke="#21182E" strokeWidth={2.5} strokeLinejoin="round" />
      <path d="M20 36l5-26 7-6 4 12-4 20Z" fill="#C084FC" stroke="#21182E" strokeWidth={2.5} strokeLinejoin="round" />
      <path d="M27 12l3 14" stroke="#F3E8FF" strokeWidth={2} />
    </svg>
  )
}

/** A framed portrait badge: a bevelled rim in the hero's colours around a glossy window. Large ones wear the hero's emblem and gold rivets. */
export function CharacterFrame({ char, size = 96, selected, focus = 'center 30%', className = '' }: {
  char: Character; size?: number | string; selected?: boolean; focus?: string; className?: string
}) {
  const px = typeof size === 'number' ? size : 96
  const big = px >= 64
  return (
    <div className={`relative shrink-0 ${className}`} style={{ width: size, height: size }}>
      <div
        className="absolute inset-0 rounded-[24%] border-[3px] border-ink"
        style={{
          background: `linear-gradient(150deg, ${char.light} 0%, ${char.color} 42%, ${char.dark} 100%)`,
          boxShadow: `inset 0 2px 0 rgba(255,255,255,.6), inset 0 -3px 0 ${char.dark}, 0 4px 0 #21182E${selected ? `, 0 0 0 3px #FFF1D6, 0 0 0 6px ${char.color}` : ''}`,
        }}
      >
        <div className="absolute inset-[9%] overflow-hidden rounded-[18%] border-2 border-ink" style={{ background: char.light }}>
          <img src={char.art} alt={char.name} className="absolute inset-0 h-full w-full object-cover" style={{ objectPosition: focus }} draggable={false} />
          <span className="pointer-events-none absolute inset-x-0 top-0 h-[38%] bg-white/20" style={{ borderRadius: '0 0 50% 50% / 0 0 30% 30%' }} />
        </div>
        {big && <Rivets />}
      </div>
      {big && (
        <span className="absolute -bottom-[8%] -right-[8%] grid aspect-square w-[36%] place-items-center rounded-full border-[3px] border-ink" style={{ background: char.dark, boxShadow: `inset 0 0 0 2px ${char.light}, 0 3px 0 #21182E` }}>
          <Motif char={char.id} className="w-[72%]" />
        </span>
      )}
    </div>
  )
}

function Rivets() {
  return (
    <>
      {['left-[3%] top-[3%]', 'right-[3%] top-[3%]', 'left-[3%] bottom-[3%]'].map((p) => (
        <span key={p} className={`absolute ${p} aspect-square w-[7%] min-w-[5px] rounded-full border-[1.5px] border-ink bg-[#FFE27A]`} />
      ))}
    </>
  )
}

/** A collectible hero card: tall framed portrait, emblem, name ribbon and species tag. Width comes from className. */
export function HeroCard({ char, sub, focus = 'center 22%', className = '', selected, children }: {
  char: Character; sub?: string; focus?: string; className?: string; selected?: boolean; children?: React.ReactNode
}) {
  return (
    <div className={`relative aspect-[3/4] [container-type:inline-size] ${className}`}>
      <div
        className="absolute inset-0 rounded-[28px] border-4 border-ink p-[5%] pb-[16%]"
        style={{
          background: `linear-gradient(160deg, ${char.light} 0%, ${char.color} 38%, ${char.dark} 100%)`,
          boxShadow: `inset 0 3px 0 rgba(255,255,255,.55), inset 0 -6px 0 ${char.dark}, 0 8px 0 #21182E${selected ? `, 0 0 0 4px #FFF1D6, 0 0 0 8px ${char.color}` : ''}`,
        }}
      >
        {/* Portrait window with a gold bezel */}
        <div className="relative h-full w-full overflow-hidden rounded-[20px] border-[3px] border-ink" style={{ background: char.light, boxShadow: 'inset 0 0 0 3px #FFE27A' }}>
          <img src={char.art} alt={char.name} className="absolute inset-[3px] h-[calc(100%-6px)] w-[calc(100%-6px)] rounded-[16px] object-cover" style={{ objectPosition: focus }} draggable={false} />
          <span className="pointer-events-none absolute inset-x-[3px] top-[3px] h-[30%] rounded-t-[16px] bg-white/15" style={{ borderRadius: '16px 16px 50% 50% / 16px 16px 24% 24%' }} />
          {children}
        </div>
        <Rivets />
        {/* Emblem */}
        <span className="absolute left-[3%] top-[3%] grid aspect-square w-[22%] place-items-center rounded-full border-[3px] border-ink" style={{ background: char.dark, boxShadow: `inset 0 0 0 3px ${char.light}, 0 3px 0 #21182E` }}>
          <Motif char={char.id} className="w-[70%]" />
        </span>
        {/* Name ribbon */}
        <div className="absolute inset-x-[7%] bottom-[3.5%] flex flex-col items-center">
          <span
            className="stroke-ink w-full rounded-xl border-[3px] border-ink py-0.5 text-center font-display text-[clamp(14px,11cqw,34px)] italic leading-tight text-white"
            style={{ background: char.color, boxShadow: `inset 0 -4px 0 ${char.dark}, inset 0 2px 0 rgba(255,255,255,.45), 0 4px 0 #21182E` }}
          >
            {char.name}
          </span>
          {sub && <span className="-mt-1 whitespace-nowrap rounded-md border-2 border-ink bg-ink-2 px-2 font-display text-[clamp(9px,5cqw,13px)] tracking-wide text-cream">{sub}</span>}
        </div>
      </div>
    </div>
  )
}

/* ───────────── Arena preview ───────────── */
const GLYPH: Record<ObstacleKind, { fill: string; round: boolean }> = {
  stall: { fill: '#FFF1D6', round: false }, crate: { fill: '#C8874E', round: false }, barrel: { fill: '#A0622D', round: true },
  palm: { fill: '#3FA34D', round: true }, planter: { fill: '#D9603B', round: false }, bamboo: { fill: '#6FBF3F', round: false },
  rock: { fill: '#7D7A86', round: true }, lantern: { fill: '#FF529C', round: true }, crystal: { fill: '#A855F7', round: false },
  hut: { fill: '#E8B44A', round: false }, slide: { fill: '#FFF1D6', round: false }, umbrella: { fill: '#FFB800', round: true },
  pool: { fill: '#16A6E8', round: false }, fence: { fill: '#8B5A2B', round: false }, fountain: { fill: '#16A6E8', round: true },
  stage: { fill: '#A855F7', round: false },
}

const HAZARD_FILL: Record<HazardKind, string> = {
  water: '#16A6E8', lava: '#FF7900', chasm: '#0B0812', terrace: '#4E9A34', foliage: '#2F7A3A', wall: '#1E1729', building: '#D9603B',
}

/** The playable arena, top-down: the painted floor and the real cover layout the match uses. */
export function ArenaPreview({ map, className = '' }: { map: ArenaMap; className?: string }) {
  return (
    <div
      className={`relative aspect-[8/5] rounded-[18px] border-[3px] border-ink p-[3%] ${className}`}
      style={{ background: map.frame.main, boxShadow: `inset 0 0 0 3px ${map.frame.trim}, inset 0 -4px 0 rgba(0,0,0,.25), 0 5px 0 #21182E` }}
    >
      <div className="relative h-full w-full overflow-hidden rounded-[12px] border-2 border-ink" style={{ background: map.floor }}>
        <img src={map.arena} alt="" className="absolute inset-0 h-full w-full object-cover" draggable={false} />
        <svg viewBox="0 0 1600 1000" preserveAspectRatio="none" className="absolute inset-0 h-full w-full" aria-hidden>
          {/* Restricted terrain and bridges: the same geometry the match collides against. */}
          {TERRAIN[map.id].hazards.map((h, i) => (
            <polygon key={`h${i}`} points={h.pts.join(' ')} fill={HAZARD_FILL[h.kind]} stroke="#21182E" strokeWidth={10} strokeLinejoin="round" />
          ))}
          {TERRAIN[map.id].bridges.map((b, i) => (
            <rect key={`b${i}`} x={b.x} y={b.y} width={b.w} height={b.h} rx={10} fill={b.kind === 'planks' ? '#C8874E' : '#9A94A4'} stroke="#21182E" strokeWidth={8} />
          ))}
          {map.obstacles.map((o, i) => {
            const g = GLYPH[o.kind]
            const fill = map.edgeKind === 'lava' && o.kind === 'rock' ? '#2A2226' : g.fill
            return g.round ? (
              <ellipse key={i} cx={o.x + o.w / 2} cy={o.y + o.h / 2} rx={o.w / 2 + (o.kind === 'palm' ? 14 : 0)} ry={o.h / 2 + (o.kind === 'palm' ? 14 : 0)} fill={fill} stroke="#21182E" strokeWidth={10} />
            ) : (
              <rect key={i} x={o.x} y={o.y} width={o.w} height={o.h} rx={18} fill={fill} stroke="#21182E" strokeWidth={10} />
            )
          })}
        </svg>
      </div>
    </div>
  )
}

export function Nameplate({ char, sub, className = '' }: { char: Character; sub?: string; className?: string }) {
  return (
    <div className={`relative inline-flex flex-col items-start ${className}`}>
      <div className="rounded-2xl border-[3px] border-ink px-4 py-1" style={{ background: char.color, boxShadow: `inset 0 -5px 0 ${char.dark}, 0 5px 0 #21182E` }}>
        <span className="stroke-ink font-display text-3xl italic text-white sm:text-5xl short:text-3xl">{char.name}</span>
      </div>
      {sub && (
        <span className="-mt-1 ml-3 rounded-lg border-[3px] border-ink bg-ink-2 px-2 py-0.5 font-display text-xs tracking-wide text-cream sm:text-sm">
          {sub}
        </span>
      )}
    </div>
  )
}

export function Pips({ value, color }: { value: number; color: string }) {
  return (
    <div className="flex gap-1">
      {[1, 2, 3, 4, 5].map((i) => (
        <span key={i} className="h-2.5 w-5 rounded-sm border-2 border-ink" style={{ background: i <= value ? color : '#3D2C55' }} />
      ))}
    </div>
  )
}
