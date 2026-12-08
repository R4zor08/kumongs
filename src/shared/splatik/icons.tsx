import React from 'react'

// Illustrated SPLATIK icons: chunky fills, ink outlines, a highlight on each.
const INK = '#21182E'
type P = { size?: number; className?: string }

function Svg({ size = 32, className, children }: P & { children: React.ReactNode }) {
  return (
    <svg width={size} height={size} viewBox="0 0 48 48" className={className} fill="none" stroke={INK} strokeWidth={3} strokeLinejoin="round" strokeLinecap="round" aria-hidden>
      {children}
    </svg>
  )
}

export const IconTrophy = (p: P) => (
  <Svg {...p}>
    <path d="M14 9h20v9c0 7-4.5 12-10 12S14 25 14 18V9Z" fill="#FFB800" />
    <path d="M14 13H8c0 6 3 9 7 9M34 13h6c0 6-3 9-7 9" />
    <path d="M21 30h6v6h-6z" fill="#FF7900" />
    <path d="M14 36h20v6H14z" fill="#A855F7" />
    <path d="M18 12v6c0 3 1 5 3 6" stroke="#FFF1D6" strokeWidth={2.5} />
  </Svg>
)

export const IconCrew = (p: P) => (
  <Svg {...p}>
    <circle cx="31" cy="20" r="9" fill="#00BFFF" />
    <path d="M18 42c0-7 6-12 13-12s13 5 13 12" fill="#00BFFF" />
    <circle cx="17" cy="19" r="10" fill="#FFB800" />
    <path d="M3 42c0-8 6-13 14-13s14 5 14 13" fill="#FFB800" />
    <circle cx="14" cy="18" r="1.6" fill={INK} stroke="none" />
    <circle cx="20" cy="18" r="1.6" fill={INK} stroke="none" />
    <path d="M13 14c1-2 3-3 5-3" stroke="#FFF1D6" strokeWidth={2.5} />
  </Svg>
)

export const IconMap = (p: P) => (
  <Svg {...p}>
    <path d="M5 11l12-4 14 4 12-4v30l-12 4-14-4-12 4V11Z" fill="#FFF1D6" />
    <path d="M17 7v30M31 11v30" />
    <path d="M9 26c3-4 6-4 8-2s4 3 6 0" stroke="#42E0B1" strokeWidth={3.5} />
    <path d="M34 19l5 5M39 19l-5 5" stroke="#FF529C" strokeWidth={3.5} />
  </Svg>
)

export const IconMultiplayer = (p: P) => (
  <Svg {...p}>
    <circle cx="16" cy="25" r="7" fill="#42E0B1" />
    <path d="M5 43c0-6 5-10 11-10s11 4 11 10" fill="#42E0B1" />
    <circle cx="32" cy="25" r="7" fill="#FF529C" />
    <path d="M21 43c0-6 5-10 11-10s11 4 11 10" fill="#FF529C" />
    <path d="M16 11a12 12 0 0 1 16 0M19.5 15a6.5 6.5 0 0 1 9 0" stroke="#FFB800" strokeWidth={3.5} />
    <path d="M16 11a12 12 0 0 1 16 0M19.5 15a6.5 6.5 0 0 1 9 0" strokeWidth={1} />
  </Svg>
)

function gearPath(cx: number, cy: number, r1: number, r2: number, teeth: number) {
  const pts: string[] = []
  for (let i = 0; i < teeth * 2; i++) {
    const r = i % 2 === 0 ? r2 : r1
    const a0 = (i / (teeth * 2)) * Math.PI * 2 - 0.18
    const a1 = (i / (teeth * 2)) * Math.PI * 2 + 0.18
    pts.push(`${(cx + Math.cos(a0) * r).toFixed(1)},${(cy + Math.sin(a0) * r).toFixed(1)}`)
    pts.push(`${(cx + Math.cos(a1) * r).toFixed(1)},${(cy + Math.sin(a1) * r).toFixed(1)}`)
  }
  return `M${pts.join('L')}Z`
}

export const IconGear = (p: P) => (
  <Svg {...p}>
    <path d={gearPath(24, 24, 14, 19, 8)} fill="#A855F7" />
    <circle cx="24" cy="24" r="6" fill="#FFF1D6" />
  </Svg>
)

export const IconSpeaker = ({ muted, ...p }: P & { muted?: boolean }) => (
  <Svg {...p}>
    <path d="M7 19h8l10-8v26l-10-8H7V19Z" fill="#FFB800" />
    {muted ? (
      <path d="M32 18l10 12M42 18L32 30" stroke="#FF4D5E" strokeWidth={4} />
    ) : (
      <path d="M31 18c3 3 3 9 0 12M36 13c6 6 6 16 0 22" />
    )}
  </Svg>
)

export const IconHelp = (p: P) => (
  <Svg {...p}>
    <circle cx="24" cy="24" r="18" fill="#00BFFF" />
    <path d="M18 19c0-4 3-6 6-6s6 2 6 5c0 4-6 4-6 9" stroke="#FFF1D6" strokeWidth={4} />
    <circle cx="24" cy="34" r="2.5" fill="#FFF1D6" stroke="none" />
  </Svg>
)

export const IconBack = (p: P) => (
  <Svg {...p}>
    <path d="M22 9L7 24l15 15v-9h18V18H22V9Z" fill="#FFF1D6" />
  </Svg>
)

export const IconChevron = ({ dir = 'right', ...p }: P & { dir?: 'left' | 'right' }) => (
  <Svg {...p}>
    <path d={dir === 'right' ? 'M17 8l16 16-16 16-5-5 11-11-11-11 5-5Z' : 'M31 8L15 24l16 16 5-5-11-11 11-11-5-5Z'} fill="#FFF1D6" />
  </Svg>
)

export const IconCrown = (p: P) => (
  <Svg {...p}>
    <path d="M6 16l9 8 9-13 9 13 9-8-4 22H10L6 16Z" fill="#FFB800" />
    <path d="M10 38h28" />
    <circle cx="24" cy="29" r="3" fill="#FF529C" />
  </Svg>
)

export const IconHeart = ({ empty, ...p }: P & { empty?: boolean }) => (
  <Svg {...p}>
    <path d="M24 41S6 30 6 18c0-6 4-10 9-10 4 0 7 2 9 6 2-4 5-6 9-6 5 0 9 4 9 10 0 12-18 23-18 23Z" fill={empty ? '#3D2C55' : '#FF529C'} />
    {!empty && <path d="M13 15c1-2 3-3 5-3" stroke="#FFF1D6" strokeWidth={3} />}
  </Svg>
)

export const IconDrop = ({ color = '#00BFFF', ...p }: P & { color?: string }) => (
  <Svg {...p}>
    <path d="M24 5s13 15 13 25a13 13 0 0 1-26 0C11 20 24 5 24 5Z" fill={color} />
    <path d="M18 29c0 3 2 6 5 7" stroke="#FFF1D6" strokeWidth={3} />
  </Svg>
)

export const IconRoll = (p: P) => (
  <Svg {...p}>
    <circle cx="24" cy="24" r="13" fill="#42E0B1" />
    <path d="M24 11a13 13 0 0 1 13 13" stroke="#FFF1D6" strokeWidth={3} />
    <path d="M4 22h6M2 30h8M6 38h6" strokeWidth={3.5} />
  </Svg>
)

export const IconLob = (p: P) => (
  <Svg {...p}>
    <path d="M6 40C10 16 30 8 40 22" strokeDasharray="4 5" />
    <path d="M37 22s7 7 7 11a7 7 0 0 1-14 0c0-4 7-11 7-11Z" fill="#FF529C" />
    <circle cx="9" cy="40" r="4" fill="#FFB800" />
  </Svg>
)

export const IconRefill = (p: P) => (
  <Svg {...p}>
    <path d="M17 12h14v6l4 4v19H13V22l4-4v-6Z" fill="#00BFFF" />
    <path d="M19 6h10v6H19z" fill="#FFB800" />
    <path d="M24 26v10M19 31h10" stroke="#FFF1D6" strokeWidth={4} />
  </Svg>
)

export const IconPause = (p: P) => (
  <Svg {...p}>
    <rect x="11" y="9" width="9" height="30" rx="2" fill="#FFF1D6" />
    <rect x="28" y="9" width="9" height="30" rx="2" fill="#FFF1D6" />
  </Svg>
)

export const IconPlay = (p: P) => (
  <Svg {...p}>
    <path d="M14 8l26 16-26 16V8Z" fill="#FFF1D6" />
  </Svg>
)

export const IconRefresh = (p: P) => (
  <Svg {...p}>
    <path d="M38 20A15 15 0 1 0 38 30" strokeWidth={5} stroke={INK} />
    <path d="M38 20A15 15 0 1 0 38 30" strokeWidth={2.5} stroke="#FFF1D6" />
    <path d="M30 18h10V8z" fill="#FFF1D6" />
  </Svg>
)

export const IconCopy = (p: P) => (
  <Svg {...p}>
    <rect x="15" y="14" width="24" height="28" rx="4" fill="#FFF1D6" />
    <path d="M10 34V10a4 4 0 0 1 4-4h18" />
  </Svg>
)

export const IconSignal = ({ strength = 3, ...p }: P & { strength?: number }) => (
  <Svg {...p}>
    {[0, 1, 2].map((i) => (
      <rect key={i} x={10 + i * 11} y={34 - i * 10} width="8" height={8 + i * 10} rx="2" fill={i < strength ? '#42E0B1' : '#3D2C55'} />
    ))}
  </Svg>
)

export const IconCheck = (p: P) => (
  <Svg {...p}>
    <path d="M8 25l10 10 22-22" strokeWidth={8} stroke={INK} />
    <path d="M8 25l10 10 22-22" strokeWidth={4} stroke="#FFF1D6" />
  </Svg>
)

export const IconBot = (p: P) => (
  <Svg {...p}>
    <path d="M24 6v6" />
    <circle cx="24" cy="5" r="2.5" fill="#FF529C" />
    <rect x="9" y="12" width="30" height="24" rx="8" fill="#A855F7" />
    <circle cx="18" cy="24" r="3.5" fill="#42E0B1" />
    <circle cx="30" cy="24" r="3.5" fill="#42E0B1" />
    <path d="M14 42h20" />
  </Svg>
)

export const IconSun = (p: P) => (
  <Svg {...p}>
    <circle cx="24" cy="24" r="10" fill="#FFB800" />
    {[0, 45, 90, 135, 180, 225, 270, 315].map((a) => (
      <path key={a} d="M24 4v6" transform={`rotate(${a} 24 24)`} />
    ))}
  </Svg>
)

export const IconWave = (p: P) => (
  <Svg {...p}>
    <path d="M4 30c5-12 14-18 24-14-6 2-8 8-4 12 4 3 10 1 14-3 2 7-4 15-14 15S4 36 4 30Z" fill="#00BFFF" />
    <path d="M14 30c2-5 6-8 10-8" stroke="#FFF1D6" strokeWidth={2.5} />
  </Svg>
)
