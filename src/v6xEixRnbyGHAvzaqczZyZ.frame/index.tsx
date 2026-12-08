import React, { useState } from 'react'
import { AnimatePresence, motion } from 'framer-motion'
import { CHARACTERS, charById } from '../shared/splatik/data'
import type { CharId, Character } from '../shared/splatik/data'
import { TropicalBackground, ScreenHeader, ArcadeButton, HeroCard, EASE } from '../shared/splatik/ui'
import { sfx } from '../shared/splatik/audio'
import { SpritePreview } from '../shared/splatik/SpritePreview'
import { IconCheck } from '../shared/splatik/icons'

type Props = Partial<typeof args> & { onBack?: () => void; onConfirm?: (id: CharId) => void }

export default function CharacterSelect(props: Props) {
  const { charId, onBack, onConfirm } = { ...args, ...props }
  const [picked, setPicked] = useState<CharId>(charId as CharId)
  React.useEffect(() => setPicked(charId as CharId), [charId])
  const char = charById(picked)
  const current = picked === charId

  return (
    <TropicalBackground image={char.art} tint={`${char.dark}E8`} particles={false} className="[&>img]:blur-md">
      <div className="flex h-full flex-col">
        <ScreenHeader title="CHARACTERS" subtitle="Each splatter plays differently. Pick your favourite." onBack={onBack} />

        <div className="no-scrollbar grid min-h-0 flex-1 grid-cols-1 gap-4 overflow-y-auto px-3 pb-3 pt-2 sm:px-6 md:grid-cols-[190px_minmax(0,1fr)_minmax(0,1.15fr)] md:gap-6 short:grid-cols-[64px_minmax(0,0.8fr)_minmax(0,1.2fr)] short:gap-3 short:pt-1">
          {/* Roster */}
          <div role="radiogroup" aria-label="Characters" className="grid grid-cols-4 gap-2 md:flex md:flex-col md:justify-center md:gap-2.5 short:flex short:flex-col short:justify-center short:gap-1.5">
            {CHARACTERS.map((c) => {
              const on = c.id === picked
              return (
                <button
                  key={c.id}
                  type="button"
                  role="radio"
                  aria-checked={on}
                  aria-label={c.name}
                  onClick={() => { if (!on) { sfx.click(); setPicked(c.id) } }}
                  className="relative flex flex-col items-center gap-1 overflow-hidden rounded-2xl border-[3px] border-ink p-1.5 text-left transition-[transform,background-color] duration-[160ms] ease-out active:translate-y-[2px] md:flex-row md:gap-2.5 short:p-1"
                  style={{ background: on ? c.color : 'rgba(33,24,46,.72)', boxShadow: on ? `0 0 0 3px ${c.light}, 0 4px 0 #21182E` : '0 4px 0 #21182E' }}
                >
                  <img src={c.art} alt="" className={`aspect-square w-full shrink-0 rounded-xl border-2 border-ink object-cover object-[center_22%] transition-opacity duration-150 md:w-14 short:w-full ${on ? '' : 'opacity-70'}`} />
                  <span className="min-w-0 text-center md:text-left short:hidden">
                    <span className={`block font-display text-sm leading-none md:text-lg ${on ? 'text-ink' : 'text-cream'}`}>{c.name}</span>
                    <span className={`hidden truncate text-[11px] font-black md:block ${on ? 'text-ink/75' : 'text-cream/60'}`}>{specialty(c)}</span>
                  </span>
                  {c.id === charId && (
                    <span className="absolute right-1 top-1 grid h-5 w-5 place-items-center rounded-full border-2 border-ink bg-cream" title="Your current pick"><IconCheck size={12} /></span>
                  )}
                </button>
              )
            })}
          </div>

          {/* Hero portrait */}
          <div className="relative flex min-h-[340px] items-center justify-center md:min-h-0">
            <AnimatePresence mode="popLayout" initial={false}>
              <motion.div
                key={char.id}
                initial={{ opacity: 0, y: 12, scale: 0.97 }}
                animate={{ opacity: 1, y: 0, scale: 1 }}
                exit={{ opacity: 0, y: -8, scale: 0.98 }}
                transition={{ duration: 0.22, ease: EASE }}
                className="aspect-[3/4] h-full max-h-[480px] w-auto max-w-full"
              >
                <HeroCard char={char} sub={char.stage.toUpperCase()} className="h-full w-full" />
              </motion.div>
            </AnimatePresence>
          </div>

          {/* Details */}
          <AnimatePresence mode="wait" initial={false}>
            <motion.div
              key={char.id}
              initial={{ opacity: 0, x: 10 }} animate={{ opacity: 1, x: 0 }} exit={{ opacity: 0 }}
              transition={{ duration: 0.18, ease: EASE }}
              className="flex min-w-0 flex-col gap-4 md:justify-center short:gap-2"
            >
              <div>
                <span className="rounded-md border-2 border-ink px-2 py-0.5 font-display text-xs tracking-wide text-ink" style={{ background: char.light }}>{char.species.toUpperCase()}</span>
                <h2 className="stroke-ink mt-2 font-display text-5xl italic leading-none text-white lg:text-6xl short:mt-1 short:text-3xl" style={{ transform: 'skewX(-6deg)' }}>{char.name}</h2>
                <p className="mt-2 max-w-md text-base font-black leading-snug text-cream short:mt-1 short:text-sm">{char.trait}</p>
              </div>

              <div className="flex flex-col gap-3 rounded-3xl border-[3px] border-ink bg-ink-2/90 p-4 shadow-[0_6px_0_#21182E] sm:flex-row sm:items-stretch short:flex-row short:gap-2 short:p-2.5">
                <dl className="flex min-w-0 flex-1 flex-col justify-center gap-2.5 short:gap-1">
                  {char.bars.map((b) => (
                    <div key={b.label} className="grid grid-cols-[88px_minmax(0,1fr)_auto] items-center gap-3 short:grid-cols-[72px_minmax(0,1fr)_auto] short:gap-2">
                      <dt className="font-display text-sm tracking-wide text-cream short:text-xs">{b.label.toUpperCase()}</dt>
                      <dd className="h-3.5 overflow-hidden rounded-full border-2 border-ink bg-ink-3">
                        <motion.div
                          className="h-full rounded-full"
                          style={{ background: char.color }}
                          initial={{ width: 0 }}
                          animate={{ width: `${(b.value / 5) * 100}%` }}
                          transition={{ duration: 0.28, ease: EASE }}
                        />
                      </dd>
                      <span className={`w-9 text-right font-display text-[10px] tracking-wide ${b.value === 5 ? 'text-gold' : 'text-transparent'}`} aria-hidden={b.value !== 5}>{b.value === 5 ? 'BEST' : '—'}</span>
                    </div>
                  ))}
                </dl>
                <figure className="flex w-full shrink-0 flex-col overflow-hidden rounded-2xl border-[3px] border-ink sm:w-32 short:w-24" style={{ background: char.light }}>
                  <div className="h-28 sm:h-auto sm:min-h-[112px] sm:flex-1 short:h-auto short:min-h-[72px] short:flex-1"><SpritePreview char={char} /></div>
                  <figcaption className="border-t-[3px] border-ink bg-ink-2 py-0.5 text-center font-display text-[10px] tracking-wide text-cream">IN THE ARENA</figcaption>
                </figure>
              </div>

              <div className="flex items-center gap-3">
                <ArcadeButton tone="gold" size="lg" onClick={() => onConfirm?.(picked)}>
                  {current ? `KEEP ${char.name}` : `PLAY AS ${char.name}`}
                </ArcadeButton>
                {!current && <span className="text-xs font-black text-cream/70">Replaces {charById(charId).name}</span>}
              </div>
            </motion.div>
          </AnimatePresence>
        </div>
      </div>
    </TropicalBackground>
  )
}

/** What a splatter is best at, from its top stat. */
function specialty(c: Character) {
  const top = [...c.bars].sort((a, b) => b.value - a.value)[0]
  return SPECIALTY[top.label] ?? top.label
}

const SPECIALTY: Record<string, string> = {
  Speed: 'Fastest mover',
  Range: 'Longest range',
  'Fire rate': 'Fastest sprayer',
  Toughness: 'Toughest shell',
}

export const args = {
  charId: 'mango',
}

export const argTypes = {
  charId: { control: 'select', options: ['mango', 'tiki', 'miso', 'ube'] },
}
