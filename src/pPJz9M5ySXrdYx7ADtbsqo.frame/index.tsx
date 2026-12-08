import React from 'react'
import { motion } from 'framer-motion'
import { CHARACTERS, charById, mapById, modeById, DIFFICULTIES } from '../shared/splatik/data'
import type { CharId } from '../shared/splatik/data'
import { useSettings } from '../shared/splatik/settings'
import { TropicalBackground, ScreenHeader, ArcadeButton, CharacterFrame, EASE } from '../shared/splatik/ui'
import { IconTrophy, IconCrown, IconPlay } from '../shared/splatik/icons'

const MENU_BG = 'https://cdn.magicpatterns.com/patterns/generated-images/a58e943b-5a0f-4c79-93a9-2f4dab6762f5.jpg'
const ROUNDS = 3
const TO_WIN = 2

type Props = Partial<typeof args> & { onPlayRound?: () => void; onSetup?: () => void; onNewCup?: () => void; onMenu?: () => void }

export default function SplatikCup(props: Props) {
  const { charId, mapId, mode, difficulty, rounds, onPlayRound, onSetup, onNewCup, onMenu } = { ...args, ...props }
  const s = useSettings()
  const me = charById(charId as CharId)
  const map = mapById(mapId)
  const m = modeById(mode)
  const diff = DIFFICULTIES.find((d) => d.id === difficulty) ?? DIFFICULTIES[1]

  const wins: Record<string, number> = {}
  for (const r of rounds) for (const w of r.winners) wins[w] = (wins[w] ?? 0) + 1
  const standings = [...CHARACTERS].sort((a, b) => (wins[b.id] ?? 0) - (wins[a.id] ?? 0) || Number(b.id === me.id) - Number(a.id === me.id))
  const champion = championOf(rounds, wins)
  const next = rounds.length + 1
  const nameOf = (id: CharId) => (id === me.id ? s.nickname : charById(id).name)
  const onPoint = CHARACTERS.filter((c) => (wins[c.id] ?? 0) === TO_WIN - 1)
  const stakes = next === ROUNDS ? 'THE DECIDER' : onPoint.length ? `MATCH POINT · ${onPoint.map((c) => nameOf(c.id)).join(', ')}` : 'ANYONE’S CUP'

  return (
    <TropicalBackground image={MENU_BG} tint="rgba(33,24,46,.78)">
      <div className="flex h-full flex-col">
        <ScreenHeader title="SPLATIK CUP" subtitle={`Best of ${ROUNDS}. First to ${TO_WIN} round wins lifts the cup.`} onBack={onMenu} />

        <div className="no-scrollbar grid min-h-0 flex-1 grid-cols-1 gap-4 overflow-y-auto px-3 pb-3 pt-2 sm:px-6 md:grid-cols-[minmax(0,6fr)_minmax(0,5fr)] md:gap-6 short:grid-cols-[minmax(0,6fr)_minmax(0,5fr)] short:gap-3 short:pt-1">
          {/* The one thing to do next: play the round, or celebrate */}
          {champion ? (
            <ChampionCard id={champion} name={nameOf(champion)} isMe={champion === me.id} onNewCup={onNewCup} onMenu={onMenu} />
          ) : (
            <motion.section
              initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.24, ease: EASE }}
              className="flex min-h-0 flex-col overflow-hidden rounded-[28px] border-4 border-ink bg-ink-2 shadow-[0_7px_0_#21182E]"
            >
              <div className="relative min-h-[180px] flex-1">
                <img src={map.art} alt={map.name} className="absolute inset-0 h-full w-full object-cover" />
                <span className="absolute left-3 top-3 rounded-xl border-[3px] border-ink bg-gold px-2.5 py-0.5 font-display text-sm tracking-wide text-ink shadow-[0_3px_0_#21182E]">
                  ROUND {next} OF {ROUNDS}
                </span>
                <div className="absolute inset-x-0 bottom-0 p-4 short:p-3" style={{ background: 'rgba(33,24,46,.8)' }}>
                  <p className="font-display text-sm tracking-wide text-gold">{stakes}</p>
                  <h2 className="stroke-ink font-display text-4xl italic leading-none text-white sm:text-5xl short:text-3xl" style={{ transform: 'skewX(-6deg)' }}>{map.name.toUpperCase()}</h2>
                </div>
              </div>
              <div className="flex flex-col gap-3 border-t-4 border-ink p-4 sm:flex-row sm:items-center short:flex-row short:items-center short:gap-2 short:p-2.5">
                <dl className="flex min-w-0 flex-1 flex-wrap gap-x-5 gap-y-1">
                  <Fact label="MODE" value={m.name} color={m.color} />
                  <Fact label="BOTS" value={diff.name} />
                  <Fact label="YOU PLAY" value={me.name} color={me.color} />
                </dl>
                <ArcadeButton tone="gold" size="lg" icon={<IconPlay size={22} />} onClick={onPlayRound}>PLAY ROUND {next}</ArcadeButton>
              </div>
            </motion.section>
          )}

          <div className="flex min-w-0 flex-col gap-4 short:gap-2">
            {/* Rounds track */}
            <section aria-label="Rounds" className="rounded-3xl border-[3px] border-ink bg-ink-2/95 p-3 shadow-[0_6px_0_#21182E] short:p-2">
              <ol className="relative grid grid-cols-3">
                <span aria-hidden className="absolute left-[16.6%] right-[16.6%] top-[30px] h-1.5 rounded-full bg-ink-3 short:top-[22px]" />
                <span aria-hidden className="absolute left-[16.6%] top-[30px] h-1.5 rounded-full bg-gold short:top-[22px]" style={{ width: `${(Math.min(rounds.length, ROUNDS - 1) / (ROUNDS - 1)) * 66.8}%` }} />
                {Array.from({ length: ROUNDS }).map((_, i) => {
                  const r = rounds[i]
                  const isNext = !champion && i === rounds.length
                  const w = r ? charById(r.winners[0]) : null
                  return (
                    <li key={i} className="relative flex flex-col items-center gap-1 text-center">
                      {w ? (
                        <CharacterFrame char={w} size={60} className="short:!h-11 short:!w-11" />
                      ) : (
                        <span
                          className={`grid h-[60px] w-[60px] place-items-center rounded-full border-[3px] border-ink font-display text-2xl short:h-11 short:w-11 short:text-xl ${isNext ? 'bg-gold text-ink' : 'border-dashed bg-ink-3 text-cream/45'}`}
                          style={isNext ? { boxShadow: '0 0 0 4px #FFF1D6, 0 4px 0 #21182E' } : undefined}
                        >
                          {i + 1}
                        </span>
                      )}
                      <span className={`mt-1 font-display text-xs tracking-wide ${isNext ? 'text-gold' : 'text-cream/60'}`}>{isNext ? 'UP NEXT' : `ROUND ${i + 1}`}</span>
                      {r && <span className="max-w-full truncate font-display text-sm leading-none text-cream">{r.winners.length > 1 ? r.label.replace(' WINS!', '') : nameOf(w!.id)}</span>}
                      {r && <span className="max-w-full truncate text-[11px] font-black text-cream/55 short:hidden">{mapById(r.mapId).name}</span>}
                    </li>
                  )
                })}
              </ol>
            </section>

            {/* Standings */}
            <section aria-label="Standings" className="rounded-3xl border-[3px] border-ink bg-ink-2/95 p-3 shadow-[0_6px_0_#21182E] short:p-2">
              <div className="mb-1 flex items-baseline justify-between px-1">
                <h3 className="font-display text-base tracking-wide text-cream">STANDINGS</h3>
                <span className="text-[11px] font-black text-cream/55">{TO_WIN} WINS TAKES IT</span>
              </div>
              <ul>
                {standings.map((c, i) => {
                  const n = wins[c.id] ?? 0
                  const lead = n > 0 && i === 0
                  return (
                    <li key={c.id} className={`flex items-center gap-3 rounded-xl px-1.5 py-1.5 short:py-0.5 ${c.id === me.id ? 'bg-ink-3' : ''}`}>
                      <span className="w-4 text-center font-display text-sm tabular-nums text-cream/55">{i + 1}</span>
                      <CharacterFrame char={c} size={38} className="short:!h-7 short:!w-7" />
                      <span className={`min-w-0 flex-1 truncate font-display text-base ${c.id === me.id ? 'text-gold' : 'text-cream'}`}>
                        {nameOf(c.id)}
                        {lead && <IconCrown size={18} className="ml-1.5 inline -translate-y-0.5" />}
                      </span>
                      {!champion && n === TO_WIN - 1 && <span className="hidden whitespace-nowrap rounded-md border-2 border-ink bg-orange px-1.5 font-display text-[10px] tracking-wide text-ink sm:inline">ONE AWAY</span>}
                      <span className="flex gap-1" aria-label={`${n} of ${TO_WIN} round wins`}>
                        {Array.from({ length: TO_WIN }).map((_, k) => (
                          <span key={k} className="grid h-6 w-6 place-items-center rounded-full border-[3px] border-ink short:h-5 short:w-5" style={{ background: k < n ? c.color : '#3D2C55' }}>
                            {k < n && <span className="h-1.5 w-1.5 rounded-full bg-cream" />}
                          </span>
                        ))}
                      </span>
                    </li>
                  )
                })}
              </ul>
            </section>

            {!champion && (
              <div className="mt-auto flex items-center justify-end gap-2.5">
                {rounds.length > 0 && <ArcadeButton tone="red" size="sm" onClick={onNewCup}>RESET CUP</ArcadeButton>}
                <ArcadeButton tone="purple" size="sm" onClick={onSetup}>CHANGE RULES</ArcadeButton>
              </div>
            )}
          </div>
        </div>
      </div>
    </TropicalBackground>
  )
}

function Fact({ label, value, color }: { label: string; value: string; color?: string }) {
  return (
    <div>
      <dt className="text-[10px] font-black text-cream/55">{label}</dt>
      <dd className="font-display text-base leading-tight" style={{ color: color ?? '#FFF1D6' }}>{value}</dd>
    </div>
  )
}

function ChampionCard({ id, name, isMe, onNewCup, onMenu }: { id: CharId; name: string; isMe: boolean; onNewCup?: () => void; onMenu?: () => void }) {
  const c = charById(id)
  return (
    <motion.section
      initial={{ opacity: 0, scale: 0.97 }} animate={{ opacity: 1, scale: 1 }} transition={{ duration: 0.28, ease: EASE }}
      className="flex min-h-0 flex-col overflow-hidden rounded-[28px] border-4 border-ink shadow-[0_7px_0_#21182E]"
      style={{ background: c.color }}
    >
      <div className="relative min-h-[200px] flex-1">
        <img src={c.art} alt={c.name} className="absolute inset-0 h-full w-full object-cover object-[center_22%]" />
        <IconTrophy size={72} className="anim-float absolute right-3 top-3 short:h-12 short:w-12" />
        <div className="absolute inset-x-0 bottom-0 p-4" style={{ background: 'rgba(33,24,46,.78)' }}>
          <p className="font-display text-sm tracking-wide text-gold">{isMe ? 'YOU TAKE THE CUP' : 'CUP CHAMPION'}</p>
          <h2 className="stroke-ink font-display text-5xl italic leading-none text-white short:text-3xl" style={{ transform: 'skewX(-6deg)' }}>{name.toUpperCase()}</h2>
        </div>
      </div>
      <div className="flex items-center justify-end gap-2.5 border-t-4 border-ink bg-ink-2 p-3">
        <ArcadeButton tone="purple" onClick={onMenu}>MENU</ArcadeButton>
        <ArcadeButton tone="gold" size="lg" onClick={onNewCup}>NEW CUP</ArcadeButton>
      </div>
    </motion.section>
  )
}

function championOf(rounds: { winners: string[] }[], wins: Record<string, number>): CharId | null {
  const two = Object.keys(wins).find((k) => wins[k] >= TO_WIN)
  if (two) return two as CharId
  if (rounds.length >= ROUNDS) {
    const best = Object.keys(wins).sort((a, b) => wins[b] - wins[a])[0]
    return (best ?? rounds[rounds.length - 1].winners[0]) as CharId
  }
  return null
}

export const args = {
  charId: 'mango',
  mapId: 'bamboo-forest',
  mode: 'tag-rush',
  difficulty: 'standard',
  rounds: [
    { winners: ['mango'], label: 'ISLANDACE WINS!', mapId: 'seaside-market', mode: 'tag-rush' },
  ],
}

export const argTypes = {
  charId: { control: 'select', options: ['mango', 'tiki', 'miso', 'ube'] },
  mapId: { control: 'select', options: ['seaside-market', 'barangay-plaza', 'bamboo-forest', 'volcanic-island', 'midnight-fiesta', 'pirate-harbor', 'crystal-cavern', 'rice-terrace', 'coconut-beach', 'water-park'] },
  mode: { control: 'select', options: ['tag-rush', 'last-splash', 'duo-dash', 'one-pop'] },
}
