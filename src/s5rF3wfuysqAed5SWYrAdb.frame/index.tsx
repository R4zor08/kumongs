import React, { useEffect } from 'react'
import { motion } from 'framer-motion'
import { charById, mapById, modeById } from '../shared/splatik/data'
import type { MatchResult } from '../shared/splatik/data'
import { useSettings } from '../shared/splatik/settings'
import { sfx } from '../shared/splatik/audio'
import { TropicalBackground, ArcadeButton, CharacterFrame, HeroCard, Splat, EASE } from '../shared/splatik/ui'
import { IconCrown, IconSun, IconWave, IconTrophy } from '../shared/splatik/icons'

type Props = Partial<typeof args> & {
  onRematch?: () => void; onLobby?: () => void; onMenu?: () => void; onCup?: () => void
}

export default function Results(props: Props) {
  const { result: raw, inCup, hasLobby, onRematch, onLobby, onMenu, onCup } = { ...args, ...props }
  const result = raw as MatchResult
  const s = useSettings()
  const winner = charById(result.winnerIds[0])
  const map = mapById(result.mapId)
  const mode = modeById(result.mode)
  const team = result.teams
  const nameOf = (id: string, isPlayer: boolean) => (isPlayer ? s.nickname : charById(id).name)

  useEffect(() => { if (result.playerWon) sfx.win() }, [result.playerWon])

  return (
    <TropicalBackground image={map.art} tint={`linear-gradient(100deg, ${winner.dark}F0, rgba(33,24,46,.9) 55%)`}>
      <div className="no-scrollbar grid h-full grid-cols-1 gap-4 overflow-y-auto p-3 sm:p-6 md:grid-cols-[minmax(0,5fr)_minmax(0,7fr)] md:gap-8 short:gap-3 short:p-3">
        {/* Winner */}
        <section className="relative flex min-h-[280px] flex-col items-center justify-center md:min-h-0">
          <motion.div
            initial={{ opacity: 0, scale: 0.96, y: 12 }} animate={{ opacity: 1, scale: 1, y: 0 }} transition={{ duration: 0.3, ease: EASE }}
            className="relative flex flex-col items-center"
          >
            <Splat color={winner.color} className="absolute left-1/2 top-[40%] w-[130%] -translate-x-1/2 -translate-y-1/2" />
            <IconCrown size={64} className="anim-float relative z-10 -mb-5 short:-mb-3 short:h-11 short:w-11" />
            <HeroCard char={winner} sub={result.playerWon ? 'CHAMPION' : 'WINNER'} className="w-[min(56vw,230px)] short:w-[120px]" />
            {team && result.winnerIds[1] && (
              <CharacterFrame char={charById(result.winnerIds[1])} size={84} className="absolute -bottom-2 -right-10 short:!h-14 short:!w-14" />
            )}
          </motion.div>
          <motion.h1
            initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.26, delay: 0.12, ease: EASE }}
            className="stroke-ink relative mt-4 text-center font-display text-[40px] italic leading-none sm:text-[56px] short:mt-2 short:text-[34px]"
            style={{ color: result.playerWon ? '#FFB800' : '#FFF1D6', transform: 'skewX(-6deg)' }}
          >
            {result.playerWon ? 'VICTORY!' : result.winnerLabel}
          </motion.h1>
          <p className="stroke-ink relative mt-1 text-center font-display text-lg text-cream short:text-base">
            {result.playerWon ? result.winnerLabel : 'Shake it off and splat again.'}
          </p>
        </section>

        {/* Standings */}
        <section className="flex min-w-0 flex-col gap-3 md:justify-center short:gap-2">
          <div className="flex flex-wrap items-center gap-2">
            <span className="rounded-lg border-[3px] border-ink px-2 py-0.5 font-display text-sm tracking-wide text-ink" style={{ background: mode.color }}>{mode.name.toUpperCase()}</span>
            <span className="font-display text-sm tracking-wide text-cream/85">{map.name} · {fmt(result.duration)}</span>
            {team && (
              <span className="ml-auto flex items-center gap-1.5 rounded-xl border-[3px] border-ink bg-ink-2 px-2 py-0.5">
                <IconSun size={20} /><span className="font-display text-xl text-gold tabular-nums">{team.sun}</span>
                <span className="text-xs font-black text-cream/60">–</span>
                <span className="font-display text-xl text-ocean tabular-nums">{team.surf}</span><IconWave size={20} />
              </span>
            )}
          </div>

          <div className="overflow-hidden rounded-3xl border-[3px] border-ink bg-ink-2/95 shadow-[0_6px_0_#21182E]">
            <table className="w-full text-left">
              <thead>
                <tr className="font-display text-xs tracking-wide text-cream/65">
                  <th className="py-2 pl-4 font-normal">PLAYER</th>
                  <th className="py-2 text-right font-normal">TAGS</th>
                  <th className="hidden py-2 text-right font-normal sm:table-cell">ACCURACY</th>
                  <th className="py-2 pr-4 text-right font-normal">SPLATTED</th>
                </tr>
              </thead>
              <tbody>
                {result.rows.map((r, i) => {
                  const c = charById(r.id)
                  const acc = r.shots ? Math.round((r.hits / r.shots) * 100) : 0
                  return (
                    <motion.tr
                      key={r.id}
                      initial={{ opacity: 0, x: 12 }} animate={{ opacity: 1, x: 0 }} transition={{ duration: 0.22, delay: 0.15 + i * 0.05, ease: EASE }}
                      className="border-t-[3px] border-ink"
                      style={r.isPlayer ? { background: 'rgba(255,184,0,.14)' } : undefined}
                    >
                      <td className="py-2 pl-3 short:py-1">
                        <div className="flex items-center gap-2.5">
                          <span className={`w-6 text-center font-display text-xl ${r.place === 1 ? 'text-gold' : 'text-cream/70'}`}>{r.place}</span>
                          <CharacterFrame char={c} size={40} className="short:!h-8 short:!w-8" />
                          <div className="min-w-0">
                            <p className={`truncate font-display text-base leading-tight ${r.isPlayer ? 'text-gold' : 'text-cream'}`}>{nameOf(r.id, r.isPlayer)}</p>
                            <p className="flex items-center gap-1 text-[11px] font-black text-cream/60">
                              {r.team === 'sun' && <><IconSun size={12} /> SUN</>}
                              {r.team === 'surf' && <><IconWave size={12} /> SURF</>}
                              {!r.team && (r.isPlayer ? 'You' : 'Bot')}
                            </p>
                          </div>
                        </div>
                      </td>
                      <td className="py-2 text-right font-display text-2xl tabular-nums text-cream short:py-1 short:text-xl">{r.tags}</td>
                      <td className="hidden py-2 text-right font-display text-lg tabular-nums text-cream/80 sm:table-cell">{acc}%</td>
                      <td className="py-2 pr-4 text-right font-display text-lg tabular-nums text-cream/80">{r.kos}</td>
                    </motion.tr>
                  )
                })}
              </tbody>
            </table>
          </div>

          <div className="flex flex-wrap items-center justify-end gap-2.5 pt-1">
            <ArcadeButton tone="purple" onClick={onMenu}>MENU</ArcadeButton>
            {inCup ? (
              <ArcadeButton tone="gold" size="lg" icon={<IconTrophy size={26} />} onClick={onCup}>CUP STANDINGS</ArcadeButton>
            ) : (
              <>
                <ArcadeButton tone="blue" onClick={onLobby}>{hasLobby ? 'LOBBY' : 'CHANGE SETUP'}</ArcadeButton>
                <ArcadeButton tone="gold" size="lg" onClick={onRematch}>REMATCH</ArcadeButton>
              </>
            )}
          </div>
        </section>
      </div>
    </TropicalBackground>
  )
}

const fmt = (s: number) => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`

export const args = {
  inCup: false,
  hasLobby: false,
  result: {
    mode: 'tag-rush',
    mapId: 'seaside-market',
    duration: 104,
    winnerIds: ['mango'],
    winnerLabel: 'ISLANDACE WINS!',
    playerWon: true,
    rows: [
      { id: 'mango', isPlayer: true, tags: 7, splats: 31, shots: 64, hits: 27, kos: 3, place: 1 },
      { id: 'miso', isPlayer: false, tags: 5, splats: 26, shots: 88, hits: 24, kos: 5, place: 2 },
      { id: 'tiki', isPlayer: false, tags: 4, splats: 19, shots: 51, hits: 17, kos: 4, place: 3 },
      { id: 'ube', isPlayer: false, tags: 2, splats: 14, shots: 47, hits: 13, kos: 6, place: 4 },
    ],
  },
}

export const argTypes = {
  inCup: { control: 'boolean' },
  hasLobby: { control: 'boolean' },
}
