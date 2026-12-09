import React from 'react'
import { motion } from 'framer-motion'
import { MODES, DIFFICULTIES, charById, mapById } from '../shared/splatik/data'
import type { CharId, MapId, ModeId, Difficulty, Competition } from '../shared/splatik/data'
import { TropicalBackground, ScreenHeader, ArcadeButton, CharacterFrame, ArenaPreview, Splat, EASE } from '../shared/splatik/ui'
import { IconTrophy, IconBot, IconSun, IconWave, IconChevron } from '../shared/splatik/icons'
import { sfx } from '../shared/splatik/audio'

const MENU_BG = 'https://cdn.magicpatterns.com/patterns/generated-images/a58e943b-5a0f-4c79-93a9-2f4dab6762f5.jpg'

type Props = Partial<typeof args> & {
  onCompetition?: (c: Competition) => void
  onMode?: (m: ModeId) => void
  onDifficulty?: (d: Difficulty) => void
  onBack?: () => void
  onChangeMap?: () => void
  onChangeCharacter?: () => void
  onStart?: () => void
}

export default function MatchSetup(props: Props) {
  const p = { ...args, ...props }
  const [local, setLocal] = React.useState({ mode: p.mode as ModeId, difficulty: p.difficulty as Difficulty, competition: p.competition as Competition })
  // Driven by the prototype when it passes handlers; otherwise the frame keeps its own picks.
  const mode = props.onMode ? (p.mode as ModeId) : local.mode
  const difficulty = props.onDifficulty ? (p.difficulty as Difficulty) : local.difficulty
  const competition = props.onCompetition ? (p.competition as Competition) : local.competition
  const setMode = (m: ModeId) => { sfx.click(); props.onMode ? props.onMode(m) : setLocal((s) => ({ ...s, mode: m })) }
  const setDiff = (d: Difficulty) => { sfx.click(); props.onDifficulty ? props.onDifficulty(d) : setLocal((s) => ({ ...s, difficulty: d })) }
  const setComp = (c: Competition) => { sfx.click(); props.onCompetition ? props.onCompetition(c) : setLocal((s) => ({ ...s, competition: c })) }

  const host = p.context === 'host'
  const char = charById(p.charId as CharId)
  const map = mapById(p.mapId as MapId)
  const modeInfo = MODES.find((m) => m.id === mode)!
  const startLabel = host ? 'TO LOBBY' : competition === 'cup' ? 'START CUP' : 'START MATCH'

  return (
    <TropicalBackground image={MENU_BG} tint="rgba(33,24,46,.72)" particles={false}>
      <div className="flex h-full flex-col">
        <ScreenHeader
          title={host ? 'ROOM SETUP' : 'MATCH SETUP'}
          subtitle={host ? 'Pick the rules your crew will play by.' : 'You vs three bots. Set the rules, then splat.'}
          onBack={p.onBack}
        />

        <div className="no-scrollbar grid min-h-0 flex-1 grid-cols-1 gap-4 overflow-y-auto px-3 pb-3 pt-3 sm:px-6 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)] lg:gap-6 short:gap-3 short:pt-2">
          {/* Left: the matchup — who and where */}
          <motion.section
            initial={{ opacity: 0, x: -16 }} animate={{ opacity: 1, x: 0 }} transition={{ duration: 0.28, ease: EASE }}
            className="relative flex min-h-[300px] flex-col overflow-hidden rounded-[28px] border-4 border-ink lg:min-h-0"
            style={{ boxShadow: `inset 0 0 0 6px ${map.frame.main}, inset 0 0 0 9px ${map.frame.trim}, 0 7px 0 #21182E` }}
          >
            <img src={map.art} alt={map.name} className="absolute inset-[9px] h-[calc(100%-18px)] w-[calc(100%-18px)] rounded-[20px] object-cover" />
            <div className="absolute inset-[9px] rounded-[20px]" style={{ background: 'linear-gradient(rgba(33,24,46,0) 30%, rgba(33,24,46,.85))' }} />
            <ArenaPreview map={map} className="absolute left-4 top-4 w-[36%] max-w-[180px] -rotate-2 short:hidden" />
            <button
              type="button"
              onClick={() => { sfx.click(); p.onChangeMap?.() }}
              className="absolute right-3 top-3 flex items-center gap-1 rounded-xl border-[3px] border-ink bg-ink-2/90 py-1 pl-3 pr-1 font-display text-sm tracking-wide text-cream transition-transform duration-[120ms] ease-out active:translate-y-[2px]"
              style={{ boxShadow: `inset 0 -3px 0 ${map.frame.main}, 0 3px 0 #21182E` }}
            >
              CHANGE MAP <IconChevron size={20} />
            </button>

            <div className="relative mt-auto flex items-end gap-3 p-4 short:p-3">
              <button type="button" onClick={() => { sfx.click(); p.onChangeCharacter?.() }} className="group relative shrink-0 transition-transform duration-[120ms] ease-out active:translate-y-[2px]" aria-label="Change character">
                <CharacterFrame char={char} size={112} className="short:!h-[76px] short:!w-[76px]" />
                <span className="absolute -bottom-2 left-1/2 -translate-x-1/2 whitespace-nowrap rounded-lg border-[3px] border-ink bg-cream px-2 font-display text-[11px] tracking-wide text-ink">SWAP</span>
              </button>
              <div className="min-w-0 pb-1">
                <p className="stroke-ink font-display text-3xl italic leading-none text-white sm:text-4xl short:text-2xl">{char.name}</p>
                <p className="text-xs font-black uppercase tracking-wide" style={{ color: char.light }}>{char.species}</p>
                <p className="mt-2 font-display text-lg leading-tight text-gold short:mt-1 short:text-base">{map.name}</p>
                <p className="line-clamp-2 text-xs font-bold text-cream/85 short:hidden">{map.description}</p>
              </div>
            </div>
          </motion.section>

          {/* Right: the rules */}
          <div className="flex min-w-0 flex-col gap-4 short:gap-2.5">
            <Group label="Mode">
              <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-4 short:gap-2">
                {MODES.map((m) => {
                  const on = m.id === mode
                  return (
                    <button
                      key={m.id}
                      type="button"
                      onClick={() => setMode(m.id)}
                      aria-pressed={on}
                      className="relative flex min-h-[78px] flex-col items-start justify-between rounded-2xl border-[3px] border-ink p-2.5 text-left transition-[transform,background-color] duration-[140ms] ease-out active:translate-y-[2px] short:min-h-[58px] short:p-2"
                      style={{ background: on ? m.color : '#3D2C55', boxShadow: on ? `inset 0 -5px 0 rgba(0,0,0,.22), 0 4px 0 #21182E` : 'inset 0 -4px 0 #2E2140, 0 4px 0 #21182E' }}
                    >
                      {on && <Splat color="#FFF1D6" className="absolute -right-2 -top-3 w-9 opacity-90" />}
                      <span className={`font-display text-lg leading-none short:text-base ${on ? 'stroke-ink text-white' : 'text-cream'}`}>{m.name.toUpperCase()}</span>
                      <span className={`text-[11px] font-black ${on ? 'text-ink' : 'text-cream/70'}`}>{m.short}</span>
                    </button>
                  )
                })}
              </div>
              <p className="mt-2 text-sm font-extrabold text-cream short:mt-1 short:text-xs">
                <span className="font-display tracking-wide" style={{ color: modeInfo.color }}>{modeInfo.name}: </span>{modeInfo.rule}
                {mode === 'duo-dash' && (
                  <span className="ml-2 inline-flex translate-y-1 items-center gap-0.5"><IconSun size={18} /><IconWave size={18} /></span>
                )}
              </p>
            </Group>

            <Group label="Bot skill">
              <div className="grid grid-cols-3 gap-2.5 short:gap-2">
                {DIFFICULTIES.map((d) => {
                  const on = d.id === difficulty
                  return (
                    <button
                      key={d.id}
                      type="button"
                      onClick={() => setDiff(d.id)}
                      aria-pressed={on}
                      className="flex items-center gap-2 rounded-2xl border-[3px] border-ink px-2.5 py-2 text-left transition-[transform,background-color] duration-[140ms] ease-out active:translate-y-[2px] short:py-1.5"
                      style={{ background: on ? d.color : '#3D2C55', boxShadow: on ? 'inset 0 -5px 0 rgba(0,0,0,.2), 0 4px 0 #21182E' : 'inset 0 -4px 0 #2E2140, 0 4px 0 #21182E' }}
                    >
                      <IconBot size={26} className="hidden shrink-0 sm:block" />
                      <span className="min-w-0">
                        <span className={`block font-display text-base leading-tight ${on ? 'stroke-ink text-white' : 'text-cream'}`}>{d.name.toUpperCase()}</span>
                        <span className={`block truncate text-[11px] font-black ${on ? 'text-ink' : 'text-cream/70'} short:hidden`}>{d.blurb}</span>
                      </span>
                    </button>
                  )
                })}
              </div>
            </Group>

            {!host && (
              <Group label="Format">
                <div className="grid grid-cols-2 gap-2.5 short:gap-2">
                  <FormatButton on={competition === 'single'} onClick={() => setComp('single')} title="SINGLE MATCH" sub="One match, one winner" />
                  <FormatButton on={competition === 'cup'} onClick={() => setComp('cup')} title="SPLATIK CUP" sub="Best of three rounds" icon={<IconTrophy size={26} />} />
                </div>
              </Group>
            )}

            <div className="mt-auto flex items-center justify-end gap-3 pt-1">
              <p className="hidden min-w-0 truncate text-right text-xs font-extrabold text-cream/75 sm:block">
                {modeInfo.name} · {map.name} · {DIFFICULTIES.find((d) => d.id === difficulty)!.name} bots
              </p>
              <ArcadeButton tone="gold" size="lg" onClick={p.onStart}>{startLabel}</ArcadeButton>
            </div>
          </div>
        </div>
      </div>
    </TropicalBackground>
  )
}

function Group({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <section>
      <h2 className="stroke-ink mb-2 font-display text-xl italic leading-none text-cream short:mb-1.5 short:text-base">{label.toUpperCase()}</h2>
      {children}
    </section>
  )
}

function FormatButton({ on, onClick, title, sub, icon }: { on: boolean; onClick: () => void; title: string; sub: string; icon?: React.ReactNode }) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-pressed={on}
      className="flex items-center gap-2 rounded-2xl border-[3px] border-ink px-3 py-2 text-left transition-[transform,background-color] duration-[140ms] ease-out active:translate-y-[2px] short:py-1.5"
      style={{ background: on ? '#FFF1D6' : '#3D2C55', boxShadow: on ? 'inset 0 -5px 0 #E8C48A, 0 4px 0 #21182E' : 'inset 0 -4px 0 #2E2140, 0 4px 0 #21182E' }}
    >
      {icon && <span className="shrink-0">{icon}</span>}
      <span className="min-w-0">
        <span className={`block font-display text-base leading-tight ${on ? 'text-ink' : 'text-cream'}`}>{title}</span>
        <span className={`block truncate text-[11px] font-black ${on ? 'text-ink/70' : 'text-cream/70'} short:hidden`}>{sub}</span>
      </span>
    </button>
  )
}

export const args = {
  context: 'solo',
  competition: 'single',
  mode: 'tag-rush',
  difficulty: 'normal',
  mapId: 'seaside-market',
  charId: 'mango',
}

export const argTypes = {
  context: { control: 'radio', options: ['solo', 'host'] },
  competition: { control: 'radio', options: ['single', 'cup'] },
  mode: { control: 'select', options: ['tag-rush', 'last-splash', 'duo-dash', 'one-pop'] },
  difficulty: { control: 'radio', options: ['easy', 'normal', 'hard', 'insane'] },
  mapId: { control: 'select', options: ['seaside-market', 'barangay-plaza', 'bamboo-forest', 'volcanic-island', 'midnight-fiesta', 'pirate-harbor', 'crystal-cavern', 'rice-terrace', 'coconut-beach', 'water-park'] },
  charId: { control: 'select', options: ['mango', 'tiki', 'miso', 'ube'] },
}
