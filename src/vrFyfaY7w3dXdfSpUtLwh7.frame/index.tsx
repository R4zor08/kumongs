import React, { useState } from 'react'
import { AnimatePresence, motion } from 'framer-motion'
import { charById } from '../shared/splatik/data'
import { useSettings, updateSettings } from '../shared/splatik/settings'
import { TropicalBackground, SplatikLogo, GlossyPlayButton, RoundButton, CharacterFrame, HeroCard, Panel, ArcadeButton, EASE } from '../shared/splatik/ui'
import { IconCrew, IconMap, IconMultiplayer, IconTrophy, IconGear, IconSpeaker, IconHelp } from '../shared/splatik/icons'
import { sfx } from '../shared/splatik/audio'

const MENU_BG = 'https://cdn.magicpatterns.com/patterns/generated-images/a58e943b-5a0f-4c79-93a9-2f4dab6762f5.jpg'

type Nav = 'characters' | 'maps' | 'multiplayer' | 'cup' | 'settings'
type Props = Partial<typeof args> & { onPlay?: () => void; onNav?: (to: Nav) => void }

export default function MainMenu(props: Props) {
  const { charId, showHelp, onPlay, onNav } = { ...args, ...props }
  const s = useSettings()
  const char = charById(charId)
  const [help, setHelp] = useState(showHelp)

  return (
    <TropicalBackground image={MENU_BG} tint="linear-gradient(rgba(33,24,46,.15), rgba(33,24,46,0) 40%, rgba(33,24,46,.55))">
      <div className="flex h-full flex-col">
        {/* Top bar: compact profile on narrow screens, utilities on the right */}
        <div className="flex items-center justify-between gap-2 px-3 pt-3 sm:px-6 sm:pt-4 short:pt-2">
          <button
            type="button"
            onClick={() => { sfx.click(); onNav?.('characters') }}
            className="flex min-w-0 items-center gap-2 rounded-2xl border-[3px] border-ink bg-ink-2/90 py-1 pl-1 pr-3 transition-transform duration-[120ms] ease-out active:translate-y-[2px] md:invisible short:invisible"
            style={{ boxShadow: `inset 0 -4px 0 ${char.dark}, 0 4px 0 #21182E` }}
          >
            <CharacterFrame char={char} size={44} />
            <span className="min-w-0 text-left">
              <span className="stroke-ink block truncate font-display text-base leading-tight text-white">{s.nickname}</span>
              <span className="block whitespace-nowrap text-[11px] font-black uppercase tracking-wide" style={{ color: char.light }}>
                {char.name} · {char.species}
              </span>
            </span>
          </button>

          <div className="flex shrink-0 gap-2">
            <RoundButton label={s.muted ? 'Unmute' : 'Mute'} onClick={() => updateSettings({ muted: !s.muted })}>
              <IconSpeaker size={24} muted={s.muted} />
            </RoundButton>
            <RoundButton label="Settings" onClick={() => onNav?.('settings')}>
              <IconGear size={24} />
            </RoundButton>
            <RoundButton label="How to play" onClick={() => setHelp(true)}>
              <IconHelp size={24} />
            </RoundButton>
          </div>
        </div>

        {/* Stage: your splatter on the left, the logo and PLAY at centre, the island art on the right */}
        <div className="grid min-h-0 flex-1 grid-cols-1 items-center gap-2 px-4 md:-mt-14 md:grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)] md:px-8 short:-mt-12 short:grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)]">
          <motion.button
            type="button"
            onClick={() => { sfx.click(); onNav?.('characters') }}
            initial={{ opacity: 0, x: -16 }}
            animate={{ opacity: 1, x: 0 }}
            transition={{ duration: 0.28, ease: EASE, delay: 0.05 }}
            aria-label={`${s.nickname}, playing as ${char.name}. Change character`}
            className="group hidden flex-col items-center gap-2 self-end justify-self-start pb-1 md:flex short:flex short:gap-1"
          >
            <span
              className="stroke-ink max-w-[220px] truncate rounded-xl border-[3px] border-ink bg-ink-2/95 px-3 py-0.5 font-display text-lg text-white short:max-w-[120px] short:text-xs"
              style={{ boxShadow: `inset 0 -3px 0 ${char.color}, 0 4px 0 #21182E` }}
            >
              {s.nickname}
            </span>
            <HeroCard
              char={char}
              sub={char.species.toUpperCase()}
              className="w-[190px] -rotate-3 transition-transform duration-200 ease-out group-hover:-translate-y-1 group-hover:rotate-0 group-active:translate-y-[2px] lg:w-[214px] short:w-[104px]"
            />
            <span className="mt-1 whitespace-nowrap rounded-lg border-2 border-ink bg-cream px-2 py-0.5 font-display text-xs tracking-wide text-ink shadow-[0_3px_0_#21182E] short:hidden">
              CHANGE SPLATTER
            </span>
          </motion.button>

          <div className="flex flex-col items-center justify-center gap-8 py-2 md:gap-12 short:gap-6">
            <div className="hidden md:block short:hidden"><SplatikLogo size="lg" /></div>
            <div className="md:hidden short:block"><SplatikLogo size="md" tagline={false} /></div>
            <GlossyPlayButton onClick={onPlay} />
          </div>

          <div aria-hidden className="hidden md:block short:block" />
        </div>

        {/* Bottom navigation: each destination keeps its own colour */}
        <nav aria-label="Main menu" className="flex items-end justify-center gap-1 px-2 pb-4 sm:gap-5 sm:pb-6 short:pb-2">
          {NAV.map((n) => (
            <MenuTile key={n.to} {...n} onClick={() => onNav?.(n.to)} />
          ))}
        </nav>
      </div>

      <AnimatePresence>
        {help && (
          <motion.div
            className="absolute inset-0 z-20 grid place-items-center bg-ink/70 p-4"
            initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.2 }}
            onClick={() => setHelp(false)}
          >
            <motion.div
              initial={{ scale: 0.96, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} exit={{ scale: 0.96, opacity: 0 }}
              transition={{ duration: 0.22, ease: EASE }}
              onClick={(e) => e.stopPropagation()}
              className="w-full max-w-xl"
            >
              <Panel tone="gold" className="max-h-[86vh] overflow-y-auto p-5 sm:p-7">
                <h2 className="stroke-ink font-display text-3xl italic text-gold">HOW TO PLAY</h2>
                <p className="mt-1 text-sm font-extrabold text-cream/90">Splat rivals with paint. Your paint never runs out, and each knockout is a tag that also heals you.</p>
                <dl className="mt-4 grid grid-cols-1 gap-x-6 gap-y-2 text-sm font-extrabold sm:grid-cols-2">
                  {HELP_ROWS.map(([k, v]) => (
                    <div key={k} className="flex items-baseline justify-between gap-3 border-b-2 border-ink-3 py-1.5">
                      <dt className="text-cream/80">{v}</dt>
                      <dd className="shrink-0 rounded-md border-2 border-ink bg-cream px-1.5 font-display text-xs text-ink">{k}</dd>
                    </div>
                  ))}
                </dl>
                <p className="mt-4 text-sm font-bold text-cream/80">On touch screens: left stick moves, right stick aims and sprays. Roll and Lob buttons sit beside the sticks.</p>
                <div className="mt-5 flex justify-end">
                  <ArcadeButton tone="mint" onClick={() => setHelp(false)}>GOT IT!</ArcadeButton>
                </div>
              </Panel>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </TropicalBackground>
  )
}

/** A dock button: a cream icon disc set in a bevel of the destination's own colour. */
function MenuTile({ icon, label, face, rim, onClick }: { icon: React.ReactNode; label: string; face: string; rim: string; onClick?: () => void }) {
  return (
    <button
      type="button"
      onClick={() => { sfx.click(); onClick?.() }}
      className="group flex w-[86px] flex-col items-center transition-transform duration-[120ms] ease-out active:translate-y-[3px] sm:w-[116px] short:w-[80px]"
    >
      <span
        className="relative grid h-14 w-14 place-items-center rounded-full border-[3px] border-ink transition-transform duration-150 ease-out group-hover:-translate-y-1 sm:h-[76px] sm:w-[76px] short:h-12 short:w-12"
        style={{ background: face, boxShadow: `inset 0 -5px 0 ${rim}, inset 0 3px 0 rgba(255,255,255,.45), 0 5px 0 #21182E` }}
      >
        <span className="absolute inset-[6px] rounded-full border-2 border-ink bg-cream" style={{ boxShadow: 'inset 0 -3px 0 rgba(33,24,46,.14)' }} />
        <span className="relative [&>svg]:h-7 [&>svg]:w-7 sm:[&>svg]:h-10 sm:[&>svg]:w-10 short:[&>svg]:h-6 short:[&>svg]:w-6">{icon}</span>
      </span>
      <span
        className="stroke-ink -mt-2 whitespace-nowrap rounded-lg border-[3px] border-ink px-2 py-0.5 font-display text-[11px] tracking-wide text-white sm:text-sm short:text-[10px]"
        style={{ background: '#3D2C55', boxShadow: `inset 0 -3px 0 ${face}` }}
      >
        {label}
      </span>
    </button>
  )
}

const NAV: { to: Nav; label: string; icon: React.ReactNode; face: string; rim: string }[] = [
  { to: 'characters', label: 'CHARACTERS', icon: <IconCrew />, face: '#FFB800', rim: '#B85A00' },
  { to: 'maps', label: 'MAPS', icon: <IconMap />, face: '#42E0B1', rim: '#0B7356' },
  { to: 'multiplayer', label: 'MULTIPLAYER', icon: <IconMultiplayer />, face: '#00BFFF', rim: '#005391' },
  { to: 'cup', label: 'SPLATIK CUP', icon: <IconTrophy />, face: '#FF529C', rim: '#8E1450' },
]

const HELP_ROWS: [string, string][] = [
  ['WASD', 'Move'],
  ['MOUSE', 'Aim'],
  ['CLICK', 'Spray paint'],
  ['SPACE', 'Roll (dodge)'],
  ['Q / R-CLICK', 'Paint lob'],
  ['ESC', 'Pause'],
]

export const args = {
  charId: 'mango',
  showHelp: false,
}

export const argTypes = {
  charId: { control: 'select', options: ['mango', 'tiki', 'miso', 'ube'] },
  showHelp: { control: 'boolean' },
}
