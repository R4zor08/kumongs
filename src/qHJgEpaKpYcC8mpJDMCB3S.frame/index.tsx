import React, { useState } from 'react'
import { AnimatePresence, motion } from 'framer-motion'
import { CHARACTERS, charById } from '../shared/splatik/data'
import type { CharId } from '../shared/splatik/data'
import { useSettings, updateSettings, resetSettings, prefersReducedMotion } from '../shared/splatik/settings'
import type { Settings as S, Graphics } from '../shared/splatik/settings'
import { sfx } from '../shared/splatik/audio'
import { TropicalBackground, ScreenHeader, ArcadeButton, EASE } from '../shared/splatik/ui'
import { IconSpeaker, IconCrew, IconHeart, IconRoll, IconSun, IconLob, IconCheck } from '../shared/splatik/icons'

const MENU_BG = 'https://cdn.magicpatterns.com/patterns/generated-images/a58e943b-5a0f-4c79-93a9-2f4dab6762f5.jpg'

type Tab = 'profile' | 'audio' | 'controls' | 'graphics' | 'access'
type Props = Partial<typeof args> & { onBack?: () => void }

export default function Settings(props: Props) {
  const { tab: initialTab, onBack } = { ...args, ...props }
  const [tab, setTab] = useState<Tab>(initialTab as Tab)
  React.useEffect(() => setTab(initialTab as Tab), [initialTab])
  const s = useSettings()
  const set = (patch: Partial<S>) => updateSettings(patch)
  const meta = TABS.find((t) => t.id === tab)!
  const still = prefersReducedMotion(s)

  return (
    <TropicalBackground image={MENU_BG} tint="rgba(33,24,46,.84)" particles={false}>
      <div className="flex h-full flex-col">
        <ScreenHeader
          title="SETTINGS"
          subtitle="Saved on this device."
          onBack={onBack}
          right={<ArcadeButton tone="red" size="sm" onClick={() => { sfx.click(); resetSettings() }}>RESET ALL</ArcadeButton>}
        />

        <div className="grid min-h-0 flex-1 grid-cols-1 grid-rows-[auto_minmax(0,1fr)] gap-3 px-3 pb-3 pt-3 sm:px-6 md:grid-cols-[210px_minmax(0,1fr)] md:grid-rows-1 md:gap-5 short:grid-cols-[170px_minmax(0,1fr)] short:grid-rows-1 short:gap-3 short:pt-1">
          <nav role="tablist" aria-label="Settings sections" className="no-scrollbar flex gap-2 overflow-x-auto pb-1 md:flex-col md:overflow-visible short:flex-col short:overflow-y-auto">
            {TABS.map((t) => {
              const on = t.id === tab
              return (
                <button
                  key={t.id}
                  type="button"
                  role="tab"
                  aria-selected={on}
                  onClick={() => { sfx.click(); setTab(t.id) }}
                  className="flex shrink-0 items-center gap-2.5 whitespace-nowrap rounded-2xl border-[3px] border-ink px-3 py-2 text-left transition-[transform,background-color] duration-[140ms] ease-out active:translate-y-[2px] short:gap-2 short:px-2 short:py-1"
                  style={{ background: on ? t.tone : '#2E2140', boxShadow: on ? 'inset 0 -4px 0 rgba(0,0,0,.22), 0 4px 0 #21182E' : '0 4px 0 #21182E' }}
                >
                  <span className="grid h-8 w-8 shrink-0 place-items-center rounded-xl border-2 border-ink short:h-6 short:w-6" style={{ background: on ? '#FFF1D6' : '#3D2C55' }}>{t.icon}</span>
                  <span className={`font-display text-base tracking-wide short:text-sm ${on ? 'text-ink' : 'text-cream'}`}>{t.label}</span>
                </button>
              )
            })}
          </nav>

          <section role="tabpanel" aria-label={meta.label} className="no-scrollbar relative min-h-0 overflow-y-auto rounded-3xl border-[3px] border-ink bg-ink-2/95 shadow-[0_6px_0_#21182E]">
            <div className="sticky top-0 z-10 flex items-center gap-3 border-b-[3px] border-ink bg-ink-2 px-4 py-3 sm:px-6 short:py-2">
              <span className="h-8 w-2 rounded-full" style={{ background: meta.tone }} />
              <div className="min-w-0">
                <h2 className="stroke-ink font-display text-2xl leading-none text-cream short:text-lg">{meta.label}</h2>
                <p className="mt-1 truncate text-xs font-extrabold text-cream/65">{meta.desc}</p>
              </div>
            </div>

            <AnimatePresence mode="wait" initial={false}>
              <motion.div
                key={tab}
                initial={still ? false : { opacity: 0, y: 6 }}
                animate={{ opacity: 1, y: 0 }}
                exit={still ? undefined : { opacity: 0, y: -4 }}
                transition={{ duration: 0.16, ease: EASE }}
                className="px-4 py-4 sm:px-6 sm:py-5 short:py-3"
              >
                {tab === 'profile' && <ProfileTab s={s} set={set} />}
                {tab === 'audio' && <AudioTab s={s} set={set} />}
                {tab === 'controls' && <ControlsTab s={s} set={set} />}
                {tab === 'graphics' && <GraphicsTab s={s} set={set} />}
                {tab === 'access' && (
                  <Rows>
                    <Row label="Reduce motion" hint="Stops ambient animation and screen shake."><Toggle on={s.reducedMotion} onChange={(v) => set({ reducedMotion: v })} /></Row>
                    <Row label="Shape markers" hint="A shape beside each name, so players aren't told apart by colour alone."><Toggle on={s.shapeMarkers} onChange={(v) => set({ shapeMarkers: v })} /></Row>
                    <Row label="High-contrast outlines" hint="White outlines on splatters in the arena."><Toggle on={s.highContrast} onChange={(v) => set({ highContrast: v })} /></Row>
                    <Row label="Larger text" hint="Bigger type on menus and the match HUD."><Toggle on={s.readableText} onChange={(v) => set({ readableText: v })} /></Row>
                  </Rows>
                )}
              </motion.div>
            </AnimatePresence>
          </section>
        </div>
      </div>
    </TropicalBackground>
  )
}

type TabProps = { s: S; set: (p: Partial<S>) => void }

/* ───────────── Profile: who rivals see ───────────── */
function ProfileTab({ s, set }: TabProps) {
  const fav = charById(s.favoriteChar)
  return (
    <div className="grid grid-cols-1 gap-5 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)] lg:gap-7 short:grid-cols-[minmax(0,4fr)_minmax(0,7fr)] short:gap-4">
      {/* Live player card */}
      <figure className="relative overflow-hidden rounded-3xl border-[3px] border-ink shadow-[0_5px_0_#21182E]" style={{ background: fav.color }}>
        <img src={fav.art} alt={fav.name} className="aspect-[4/3] w-full object-cover object-[center_25%] lg:aspect-[4/4.2] short:aspect-[4/3.6]" />
        <figcaption className="absolute inset-x-0 bottom-0 flex flex-col items-start gap-1 p-3" style={{ background: 'rgba(33,24,46,.78)' }}>
          <span className="text-[11px] font-black text-cream/70">HOW RIVALS SEE YOU</span>
          <span className="stroke-ink max-w-full truncate font-display text-3xl leading-none text-gold short:text-xl">{s.nickname || 'Splatter'}</span>
          <span className="rounded-md border-2 border-ink px-1.5 font-display text-xs tracking-wide text-ink" style={{ background: fav.light }}>{fav.name} · {fav.species.toUpperCase()}</span>
        </figcaption>
      </figure>

      <div className="flex min-w-0 flex-col gap-5 short:gap-3">
        <div>
          <label htmlFor="nickname" className="font-display text-lg text-cream">Nickname</label>
          <p className="text-xs font-bold text-cream/65">Shown above your splatter and on results.</p>
          <div className="mt-2 flex items-center gap-2">
            <input
              id="nickname"
              value={s.nickname}
              maxLength={14}
              onChange={(e) => set({ nickname: e.target.value.replace(/\s+/g, ' ').trimStart() })}
              onBlur={() => { if (!s.nickname.trim()) set({ nickname: 'Splatter' }) }}
              className="h-12 min-w-0 flex-1 rounded-xl border-[3px] border-ink bg-cream px-3 font-display text-xl text-ink outline-none focus:shadow-[0_0_0_3px_#00BFFF]"
            />
            <span className="w-12 shrink-0 text-right font-display text-sm tabular-nums text-cream/60">{s.nickname.length}/14</span>
          </div>
        </div>

        <div>
          <p className="font-display text-lg text-cream">Favourite splatter</p>
          <p className="text-xs font-bold text-cream/65">Picked for you when a match starts.</p>
          <div className="mt-2 grid grid-cols-2 gap-2.5 sm:grid-cols-4">
            {CHARACTERS.map((c) => {
              const on = s.favoriteChar === c.id
              return (
                <button
                  key={c.id}
                  type="button"
                  aria-pressed={on}
                  onClick={() => { sfx.click(); set({ favoriteChar: c.id as CharId }) }}
                  className="relative flex flex-col overflow-hidden rounded-2xl border-[3px] border-ink text-left transition-transform duration-[140ms] ease-out active:translate-y-[2px]"
                  style={{ background: on ? c.color : '#3D2C55', boxShadow: on ? `0 0 0 3px ${c.light}, 0 4px 0 #21182E` : '0 4px 0 #21182E' }}
                >
                  <img src={c.art} alt="" className={`aspect-square w-full object-cover object-[center_22%] transition-opacity duration-150 ${on ? '' : 'opacity-75'}`} />
                  <span className="px-2 py-1.5">
                    <span className={`block font-display text-base leading-none ${on ? 'text-ink' : 'text-cream'}`}>{c.name}</span>
                    <span className={`block truncate text-[11px] font-black ${on ? 'text-ink/75' : 'text-cream/60'}`}>{c.species}</span>
                  </span>
                  {on && <span className="absolute right-1.5 top-1.5 grid h-7 w-7 place-items-center rounded-full border-2 border-ink bg-cream"><IconCheck size={16} /></span>}
                </button>
              )
            })}
          </div>
        </div>
      </div>
    </div>
  )
}

/* ───────────── Audio ───────────── */
function AudioTab({ s, set }: TabProps) {
  return (
    <div className="flex flex-col gap-4">
      <div className="flex items-center justify-between gap-4 rounded-2xl border-[3px] border-ink bg-ink-3 p-3">
        <div className="flex items-center gap-3">
          <IconSpeaker size={34} muted={s.muted} />
          <div>
            <p className="font-display text-lg leading-tight text-cream">{s.muted ? 'Sound is off' : 'Sound is on'}</p>
            <p className="text-xs font-bold text-cream/65">Mutes music and effects together.</p>
          </div>
        </div>
        <Toggle on={!s.muted} onChange={(v) => set({ muted: !v })} label="Sound" />
      </div>
      <Rows>
        <Row label="Master volume"><Slider value={s.master} onChange={(v) => set({ master: v })} disabled={s.muted} /></Row>
        <Row label="Music"><Slider value={s.music} onChange={(v) => set({ music: v })} disabled={s.muted} /></Row>
        <Row label="Effects" hint="Plays a click as you drag."><Slider value={s.sfx} onChange={(v) => { set({ sfx: v }); sfx.click() }} disabled={s.muted} /></Row>
      </Rows>
    </div>
  )
}

/* ───────────── Controls, with a live touch preview ───────────── */
function ControlsTab({ s, set }: TabProps) {
  return (
    <div className="grid grid-cols-1 gap-5 lg:grid-cols-[minmax(0,1fr)_minmax(0,300px)] lg:gap-7">
      <div className="min-w-0">
        <p className="mb-1 font-display text-sm tracking-wide text-cream/70">TOUCH SCREEN</p>
        <Rows>
          <Row label="Joystick size"><Slider value={s.joystickSize} min={0.7} max={1.4} onChange={(v) => set({ joystickSize: v })} /></Row>
          <Row label="Button size"><Slider value={s.buttonSize} min={0.7} max={1.4} onChange={(v) => set({ buttonSize: v })} /></Row>
          <Row label="Control opacity"><Slider value={s.controlOpacity} min={0.3} max={1} onChange={(v) => set({ controlOpacity: v })} /></Row>
          <Row label="Left-handed" hint="Aim stick on the left."><Toggle on={s.leftHanded} onChange={(v) => set({ leftHanded: v })} /></Row>
        </Rows>
        <p className="mb-2 mt-5 font-display text-sm tracking-wide text-cream/70">KEYBOARD &amp; MOUSE</p>
        <dl className="grid grid-cols-1 gap-x-6 gap-y-1 text-sm font-extrabold sm:grid-cols-2">
          {KEYS.map(([k, v]) => (
            <div key={k} className="flex items-center justify-between gap-3 border-b-2 border-ink-3 py-1.5">
              <dt className="text-cream/85">{v}</dt>
              <dd className="rounded-md border-2 border-ink bg-cream px-1.5 font-display text-xs text-ink shadow-[0_2px_0_#21182E]">{k}</dd>
            </div>
          ))}
        </dl>
      </div>

      <figure className="flex flex-col gap-2 lg:sticky lg:top-20 lg:self-start">
        <figcaption className="font-display text-sm tracking-wide text-cream/70">PREVIEW</figcaption>
        <div className="relative aspect-[16/9] overflow-hidden rounded-2xl border-[3px] border-ink bg-[#F4B48E]">
          <img src="https://cdn.magicpatterns.com/patterns/generated-images/e007ee0b-1951-48c5-80fd-66a6f3e06c28.jpg" alt="" className="absolute inset-0 h-full w-full object-cover" />
          <div className={`absolute inset-x-0 bottom-0 flex items-end justify-between p-2.5 ${s.leftHanded ? 'flex-row-reverse' : ''}`} style={{ opacity: s.controlOpacity }}>
            <MiniStick size={54 * s.joystickSize} tone="#42E0B1" />
            <div className={`flex items-end gap-1.5 ${s.leftHanded ? 'flex-row-reverse' : ''}`}>
              <div className="flex flex-col gap-1.5">
                <MiniButton size={24 * s.buttonSize} tone="#FF529C"><IconLob size={14 * s.buttonSize} /></MiniButton>
                <MiniButton size={24 * s.buttonSize} tone="#42E0B1"><IconRoll size={14 * s.buttonSize} /></MiniButton>
              </div>
              <MiniStick size={54 * s.joystickSize} tone="#FFB800" />
            </div>
          </div>
        </div>
        <p className="text-xs font-bold text-cream/60">Updates as you change the sliders.</p>
      </figure>
    </div>
  )
}

function MiniStick({ size, tone }: { size: number; tone: string }) {
  return (
    <span className="grid shrink-0 place-items-center rounded-full border-2 border-ink" style={{ width: size, height: size, background: 'rgba(46,33,64,.7)', boxShadow: `inset 0 0 0 3px ${tone}55` }}>
      <span className="rounded-full border-2 border-ink" style={{ width: size * 0.44, height: size * 0.44, background: tone }} />
    </span>
  )
}

function MiniButton({ size, tone, children }: { size: number; tone: string; children: React.ReactNode }) {
  return <span className="grid shrink-0 place-items-center rounded-full border-2 border-ink" style={{ width: size, height: size, background: tone }}>{children}</span>
}

/* ───────────── Graphics ───────────── */
function GraphicsTab({ s, set }: TabProps) {
  return (
    <div className="flex flex-col gap-5">
      <div>
        <p className="font-display text-lg text-cream">Quality</p>
        <div role="radiogroup" aria-label="Graphics quality" className="mt-2 grid grid-cols-2 gap-2.5 xl:grid-cols-4">
          {GRAPHICS.map((o) => {
            const on = o.id === s.graphics
            return (
              <button
                key={o.id}
                type="button"
                role="radio"
                aria-checked={on}
                onClick={() => { sfx.click(); set({ graphics: o.id as Graphics }) }}
                className="flex flex-col gap-1 rounded-2xl border-[3px] border-ink p-3 text-left transition-[transform,background-color] duration-[140ms] ease-out active:translate-y-[2px]"
                style={{ background: on ? '#FFB800' : '#3D2C55', boxShadow: on ? 'inset 0 -4px 0 #B86A00, 0 4px 0 #21182E' : '0 4px 0 #21182E' }}
              >
                <span className="flex items-center justify-between gap-2">
                  <span className={`font-display text-base tracking-wide ${on ? 'text-ink' : 'text-cream'}`}>{o.label}</span>
                  {o.id === 'auto' && <span className={`rounded border-2 border-ink px-1 font-display text-[10px] ${on ? 'bg-cream text-ink' : 'bg-mint text-ink'}`}>BEST</span>}
                </span>
                <span className={`text-xs font-bold leading-snug ${on ? 'text-ink/80' : 'text-cream/65'}`}>{o.hint}</span>
              </button>
            )
          })}
        </div>
      </div>
      <Rows>
        <Row label="Show FPS" hint="A frame counter in the corner of the match."><Toggle on={s.showFps} onChange={(v) => set({ showFps: v })} /></Row>
      </Rows>
    </div>
  )
}

/* ───────────── Shared controls ───────────── */
function Rows({ children }: { children: React.ReactNode }) {
  return <div className="flex flex-col divide-y-2 divide-ink-3">{children}</div>
}

function Row({ label, hint, children }: { label: string; hint?: string; children: React.ReactNode }) {
  return (
    <div className="flex flex-col gap-2 py-3.5 sm:flex-row sm:items-center sm:justify-between sm:gap-6 short:py-2">
      <div className="min-w-0">
        <p className="font-display text-lg leading-tight text-cream">{label}</p>
        {hint && <p className="text-xs font-bold text-cream/65">{hint}</p>}
      </div>
      <div className="shrink-0">{children}</div>
    </div>
  )
}

function Toggle({ on, onChange, label }: { on: boolean; onChange: (v: boolean) => void; label?: string }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={on}
      aria-label={label}
      onClick={() => { sfx.click(); onChange(!on) }}
      className="relative h-9 w-[68px] rounded-full border-[3px] border-ink transition-colors duration-150 ease-out"
      style={{ background: on ? '#42E0B1' : '#3D2C55', boxShadow: '0 3px 0 #21182E' }}
    >
      <span
        className="absolute top-[2px] h-6 w-6 rounded-full border-[3px] border-ink bg-cream transition-transform duration-150"
        style={{ left: 3, transform: `translateX(${on ? 30 : 0}px)`, transitionTimingFunction: 'cubic-bezier(0.23, 1, 0.32, 1)' }}
      />
    </button>
  )
}

function Slider({ value, onChange, min = 0, max = 1, disabled }: { value: number; onChange: (v: number) => void; min?: number; max?: number; disabled?: boolean }) {
  const pct = ((value - min) / (max - min)) * 100
  return (
    <div className={`flex items-center gap-3 ${disabled ? 'opacity-45' : ''}`}>
      <input
        type="range"
        min={min}
        max={max}
        step={0.05}
        value={value}
        disabled={disabled}
        onChange={(e) => onChange(Number(e.target.value))}
        className="h-4 w-full cursor-pointer appearance-none rounded-full border-[3px] border-ink sm:w-56 [&::-webkit-slider-thumb]:h-6 [&::-webkit-slider-thumb]:w-6 [&::-webkit-slider-thumb]:appearance-none [&::-webkit-slider-thumb]:rounded-full [&::-webkit-slider-thumb]:border-[3px] [&::-webkit-slider-thumb]:border-ink [&::-webkit-slider-thumb]:bg-gold [&::-moz-range-thumb]:h-5 [&::-moz-range-thumb]:w-5 [&::-moz-range-thumb]:rounded-full [&::-moz-range-thumb]:border-[3px] [&::-moz-range-thumb]:border-ink [&::-moz-range-thumb]:bg-gold"
        style={{ background: `linear-gradient(90deg, #00BFFF ${pct}%, #3D2C55 ${pct}%)` }}
      />
      <span className="w-10 text-right font-display text-sm tabular-nums text-cream">{Math.round(pct)}%</span>
    </div>
  )
}

const TABS: { id: Tab; label: string; desc: string; tone: string; icon: React.ReactNode }[] = [
  { id: 'profile', label: 'PROFILE', desc: 'Your name and the splatter you start with.', tone: '#FFB800', icon: <IconCrew size={20} /> },
  { id: 'audio', label: 'AUDIO', desc: 'Music and sound effect levels.', tone: '#00BFFF', icon: <IconSpeaker size={20} /> },
  { id: 'controls', label: 'CONTROLS', desc: 'Touch layout and keyboard keys.', tone: '#42E0B1', icon: <IconRoll size={20} /> },
  { id: 'graphics', label: 'GRAPHICS', desc: 'Sharpness against smoothness and battery.', tone: '#FF7900', icon: <IconSun size={20} /> },
  { id: 'access', label: 'ACCESSIBILITY', desc: 'Motion, contrast and readability.', tone: '#FF529C', icon: <IconHeart size={20} /> },
]

const GRAPHICS = [
  { id: 'auto', label: 'AUTO', hint: 'Lowers resolution only while your device can’t keep up.' },
  { id: 'high', label: 'HIGH', hint: 'Sharpest arena on high-density screens.' },
  { id: 'balanced', label: 'BALANCED', hint: 'Slightly softer, steadier frame rate.' },
  { id: 'battery', label: 'BATTERY', hint: 'Lowest resolution, fewer particles.' },
]

const KEYS: [string, string][] = [
  ['WASD', 'Move'], ['MOUSE', 'Aim'], ['CLICK', 'Spray paint'], ['SPACE', 'Roll'],
  ['Q / R-CLICK', 'Paint lob'], ['ESC', 'Pause'],
]

export const args = {
  tab: 'profile',
}

export const argTypes = {
  tab: { control: 'radio', options: ['profile', 'audio', 'controls', 'graphics', 'access'] },
}
