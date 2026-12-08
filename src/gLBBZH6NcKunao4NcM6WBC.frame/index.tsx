import React, { useEffect, useState } from 'react'
import { AnimatePresence, motion } from 'framer-motion'
import { MAPS, mapById } from '../shared/splatik/data'
import type { MapId } from '../shared/splatik/data'
import { TropicalBackground, ScreenHeader, ArcadeButton, ArenaPreview, EASE } from '../shared/splatik/ui'
import { IconCheck } from '../shared/splatik/icons'
import { TERRAIN } from '../shared/splatik/terrain'
import { sfx } from '../shared/splatik/audio'

type Props = Partial<typeof args> & { onBack?: () => void; onConfirm?: (id: MapId) => void }

export default function MapSelect(props: Props) {
  const { mapId, onBack, onConfirm } = { ...args, ...props }
  const [picked, setPicked] = useState<MapId>(mapId as MapId)
  useEffect(() => setPicked(mapId as MapId), [mapId])
  const map = mapById(picked)

  return (
    <TropicalBackground image={map.art} tint="rgba(33,24,46,.82)" particles={false}>
      <div className="flex h-full flex-col">
        <ScreenHeader title="MAPS" subtitle="Ten arenas across the islands. What you see is where you play." onBack={onBack} />

        <div className="no-scrollbar grid min-h-0 flex-1 grid-cols-1 gap-4 overflow-y-auto px-3 pb-3 pt-2 sm:px-6 md:grid-cols-[minmax(0,7fr)_minmax(0,5fr)] md:gap-6 md:overflow-hidden short:gap-3 short:pt-1">
          {/* Selected map: the postcard, and the arena it becomes */}
          <section className="flex min-h-0 flex-col">
            <div
              className="relative min-h-[260px] flex-1 rounded-[30px] border-4 border-ink p-2"
              style={{ background: map.frame.main, boxShadow: `inset 0 0 0 4px ${map.frame.trim}, inset 0 -6px 0 rgba(0,0,0,.25), 0 7px 0 #21182E` }}
            >
              <div className="relative h-full w-full overflow-hidden rounded-[22px] border-[3px] border-ink">
                <AnimatePresence initial={false}>
                  <motion.img
                    key={map.id}
                    src={map.art}
                    alt={map.name}
                    initial={{ opacity: 0, scale: 1.04 }}
                    animate={{ opacity: 1, scale: 1 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.26, ease: EASE }}
                    className="absolute inset-0 h-full w-full object-cover"
                    draggable={false}
                  />
                </AnimatePresence>

                {/* The playable arena, inset like a map pinned to the postcard */}
                <AnimatePresence initial={false} mode="popLayout">
                  <motion.div
                    key={map.id}
                    initial={{ opacity: 0, y: -8, rotate: 0 }}
                    animate={{ opacity: 1, y: 0, rotate: 2 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.24, ease: EASE }}
                    className="absolute right-3 top-3 w-[44%] max-w-[300px] sm:w-[36%]"
                  >
                    <ArenaPreview map={map} />
                    <span className="absolute -bottom-3 left-1/2 -translate-x-1/2 whitespace-nowrap rounded-lg border-[3px] border-ink bg-cream px-2 font-display text-[11px] tracking-wide text-ink sm:text-xs">
                      ARENA LAYOUT
                    </span>
                  </motion.div>
                </AnimatePresence>

                <div className="absolute inset-x-0 bottom-0 p-4 pt-16 short:p-3 short:pt-10" style={{ background: 'linear-gradient(rgba(33,24,46,0), rgba(33,24,46,.94) 55%)' }}>
                  <h2 className="stroke-ink font-display text-3xl italic leading-none text-white sm:text-[44px] short:text-2xl" style={{ transform: 'skewX(-6deg)' }}>
                    {map.name.toUpperCase()}
                  </h2>
                  <p className="mt-1.5 max-w-xl text-sm font-extrabold text-cream short:line-clamp-1 short:text-xs">{map.description}</p>
                  <p className="mt-1 max-w-xl text-xs font-extrabold short:hidden" style={{ color: map.frame.trim }}>{TERRAIN[map.id].rule}</p>
                  <div className="mt-2.5 flex flex-wrap items-center gap-1.5 short:mt-1.5">
                    {map.landmarks.map((l) => (
                      <span key={l} className="whitespace-nowrap rounded-lg border-2 border-ink px-2 py-0.5 font-display text-[11px] tracking-wide text-ink sm:text-xs" style={{ background: map.frame.trim }}>
                        {l}
                      </span>
                    ))}
                    <span className="ml-1 flex overflow-hidden rounded-md border-2 border-ink" aria-label="Map palette">
                      {map.palette.map((c) => <span key={c} className="h-4 w-4" style={{ background: c }} />)}
                    </span>
                  </div>
                </div>
              </div>
            </div>
          </section>

          {/* Every map, framed in its own colours */}
          <section className="flex min-h-0 flex-col gap-3">
            <ul className="no-scrollbar grid min-h-0 flex-1 auto-rows-min grid-cols-2 gap-3 overflow-y-auto p-1.5 sm:grid-cols-3 md:grid-cols-2 lg:grid-cols-3 short:grid-cols-5 short:gap-2">
              {MAPS.map((m) => {
                const on = m.id === picked
                return (
                  <li key={m.id}>
                    <button
                      type="button"
                      onClick={() => { sfx.click(); setPicked(m.id) }}
                      aria-pressed={on}
                      className={`relative block w-full rounded-2xl border-[3px] border-ink p-1 text-left transition-transform duration-[140ms] ease-out active:translate-y-[2px] ${on ? '-translate-y-1' : ''}`}
                      style={{ background: m.frame.main, boxShadow: on ? `inset 0 0 0 2px ${m.frame.trim}, 0 0 0 3px #FFF1D6, 0 0 0 6px ${m.frame.main}, 0 5px 0 #21182E` : `inset 0 0 0 2px ${m.frame.trim}, 0 4px 0 #21182E` }}
                    >
                      <span className="relative block aspect-[4/3] overflow-hidden rounded-xl border-2 border-ink">
                        <img src={m.art} alt="" className={`h-full w-full object-cover transition-[filter] duration-150 ${on ? '' : 'brightness-[.8] saturate-[.85]'}`} draggable={false} />
                        {on && (
                          <span className="absolute right-1 top-1 grid h-6 w-6 place-items-center rounded-full border-2 border-ink bg-cream">
                            <IconCheck size={16} />
                          </span>
                        )}
                      </span>
                      <span className="stroke-ink mt-1 block truncate px-1 font-display text-xs tracking-wide text-white sm:text-[13px]">{m.name}</span>
                    </button>
                  </li>
                )
              })}
            </ul>
            <ArcadeButton tone="gold" size="lg" full onClick={() => onConfirm?.(picked)}>PLAY HERE</ArcadeButton>
          </section>
        </div>
      </div>
    </TropicalBackground>
  )
}

export const args = {
  mapId: 'seaside-market',
}

export const argTypes = {
  mapId: { control: 'select', options: ['seaside-market', 'barangay-plaza', 'bamboo-forest', 'volcanic-island', 'midnight-fiesta', 'pirate-harbor', 'crystal-cavern', 'rice-terrace', 'coconut-beach', 'water-park'] },
}
