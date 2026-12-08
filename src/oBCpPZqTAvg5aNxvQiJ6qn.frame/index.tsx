import React from 'react'
import { motion } from 'framer-motion'
import { CHARACTERS, charById, mapById, modeById } from '../shared/splatik/data'
import { TropicalBackground, ScreenHeader, ArcadeButton, CharacterFrame, Splat, EASE } from '../shared/splatik/ui'
import { IconMultiplayer } from '../shared/splatik/icons'

const MENU_BG = 'https://cdn.magicpatterns.com/patterns/generated-images/a58e943b-5a0f-4c79-93a9-2f4dab6762f5.jpg'

type Props = Partial<typeof args> & {
  onBack?: () => void; onQuickStart?: () => void; onSetup?: () => void; onHost?: () => void; onJoin?: () => void
}

export default function ChooseHowToPlay(props: Props) {
  const { charId, mode, mapId, onBack, onQuickStart, onSetup, onHost, onJoin } = { ...args, ...props }
  const char = charById(charId)
  const map = mapById(mapId)
  const m = modeById(mode)
  const tiki = charById('tiki')

  return (
    <TropicalBackground image={MENU_BG} tint="rgba(33,24,46,.62)" particles={false}>
      <div className="flex h-full flex-col">
        <ScreenHeader title="CHOOSE HOW TO PLAY" subtitle="Jump in against bots, or splat with friends on the same Wi‑Fi." onBack={onBack} />

        <div className="no-scrollbar grid min-h-0 flex-1 grid-cols-1 gap-4 overflow-y-auto px-3 pb-4 pt-3 sm:px-6 md:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)] md:gap-6 md:pb-6 short:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)] short:gap-3 short:pb-2 short:pt-2">
          {/* SOLO — the main path */}
          <motion.section
            initial={{ opacity: 0, y: 14 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.26, ease: EASE }}
            className="flex min-h-[420px] flex-col rounded-[28px] border-4 border-ink p-2 md:min-h-0"
            style={{ background: '#FF9A1F', boxShadow: 'inset 0 -7px 0 #B54E00, 0 7px 0 #21182E' }}
          >
            <div className="relative min-h-[180px] flex-1 overflow-hidden rounded-[20px] border-[3px] border-ink short:min-h-[100px]">
              <img src={map.art} alt="" className="absolute inset-0 h-full w-full object-cover" />
              <div className="absolute inset-0 bg-[#FF7900]/20" />
              <Splat color="#FFB800" className="absolute -left-5 bottom-3 w-28 short:w-16" />
              <img
                src={char.art}
                alt={char.name}
                className="anim-bob absolute bottom-0 right-[6%] h-[94%] rounded-t-[44%] border-[3px] border-b-0 border-ink object-cover"
                style={{ aspectRatio: '1', objectPosition: 'center 20%' }}
              />
              {/* What Quick Start will play */}
              <div className="absolute left-3 top-3 flex max-w-[55%] flex-col items-start gap-1.5 short:left-2 short:top-2 short:gap-1">
                <Chip bg={m.color}>{m.name.toUpperCase()}</Chip>
                <Chip bg="#FFF1D6">{map.name.toUpperCase()}</Chip>
                <Chip bg="#FFF1D6">VS 3 BOTS</Chip>
              </div>
            </div>

            <div className="flex flex-col gap-1 px-2 pt-3 short:pt-1.5">
              <h2 className="stroke-ink font-display text-[32px] italic leading-none text-white sm:text-[40px] short:text-2xl" style={{ transform: 'skewX(-6deg)' }}>
                SOLO MATCH
              </h2>
              <p className="text-sm font-black text-ink short:text-xs">
                Quick Start drops you in as {char.name} right now. Setup lets you pick the mode, map and bot difficulty.
              </p>
            </div>

            <div className="mt-auto flex flex-col gap-2.5 px-1 pb-2 pt-3 sm:flex-row short:flex-row short:pt-2">
              <ArcadeButton tone="gold" size="lg" className="sm:flex-[1.4] short:flex-[1.4]" full onClick={onQuickStart}>QUICK START</ArcadeButton>
              <ArcadeButton tone="purple" size="lg" className="sm:flex-1 short:flex-1" full onClick={onSetup}>SETUP</ArcadeButton>
            </div>
          </motion.section>

          {/* WITH FRIENDS — host or join, grouped */}
          <div className="flex min-w-0 flex-col gap-3 md:gap-4 short:gap-2">
            <div className="flex items-center gap-2 px-1">
              <span className="grid h-9 w-9 shrink-0 place-items-center rounded-full border-[3px] border-ink bg-cream shadow-[0_3px_0_#21182E] short:h-7 short:w-7">
                <IconMultiplayer size={22} />
              </span>
              <div className="min-w-0">
                <h2 className="stroke-ink font-display text-2xl italic leading-none text-white short:text-lg" style={{ transform: 'skewX(-6deg)' }}>WITH FRIENDS</h2>
                <p className="truncate text-xs font-extrabold text-cream/85 short:hidden">Same Wi‑Fi or phone hotspot · up to 4 players</p>
              </div>
            </div>

            <LanCard
              index={1}
              color="#42E0B1"
              rim="#0B7356"
              title="HOST A ROOM"
              desc="Get a code and QR to share. Empty slots fill with bots."
              action={<ArcadeButton tone="mint" full onClick={onHost}>CREATE ROOM</ArcadeButton>}
            >
              <div className="absolute inset-0 bg-[#1BB88A]" />
              <div className="absolute inset-0 opacity-30" style={{ backgroundImage: 'radial-gradient(#0B7356 2px, transparent 2px)', backgroundSize: '16px 16px' }} />
              <div className="absolute inset-0 grid grid-cols-2 place-items-center gap-1 p-[12%]">
                {CHARACTERS.map((c) => (
                  <CharacterFrame key={c.id} char={c} size="100%" className="!h-auto aspect-square w-full" />
                ))}
              </div>
            </LanCard>

            <LanCard
              index={2}
              color="#00BFFF"
              rim="#005391"
              title="JOIN A ROOM"
              desc="Type the 5-letter code from the host, or scan their QR."
              action={<ArcadeButton tone="blue" full onClick={onJoin}>ENTER CODE</ArcadeButton>}
            >
              <img src={tiki.art} alt="" className="absolute inset-0 h-full w-full object-cover" style={{ objectPosition: 'center 25%' }} />
              <div className="absolute inset-x-0 bottom-0 flex justify-center gap-0.5 bg-ink/80 py-1">
                {['?', '?', '?', '?', '?'].map((ch, i) => (
                  <span key={i} className="grid h-4 w-3.5 place-items-center rounded-sm bg-cream font-display text-[10px] leading-none text-ink">{ch}</span>
                ))}
              </div>
            </LanCard>
          </div>
        </div>
      </div>
    </TropicalBackground>
  )
}

/** A horizontal card for a Wi‑Fi option: square art on the left, title, line and one action on the right. */
function LanCard({ index, color, rim, title, desc, action, children }: {
  index: number; color: string; rim: string; title: string; desc: string; action: React.ReactNode; children: React.ReactNode
}) {
  return (
    <motion.section
      initial={{ opacity: 0, y: 14 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.26, delay: index * 0.05, ease: EASE }}
      className="grid min-h-0 flex-1 grid-cols-[auto_minmax(0,1fr)] items-stretch gap-3 rounded-[24px] border-4 border-ink p-2 short:gap-2 short:p-1.5"
      style={{ background: color, boxShadow: `inset 0 -6px 0 ${rim}, 0 6px 0 #21182E` }}
    >
      <div className="relative aspect-square h-full max-h-[200px] min-h-[104px] overflow-hidden rounded-[16px] border-[3px] border-ink short:min-h-[64px]">
        {children}
      </div>
      <div className="flex min-w-0 flex-col py-1 pr-1">
        <h3 className="stroke-ink font-display text-[24px] italic leading-none text-white sm:text-[28px] short:text-lg" style={{ transform: 'skewX(-6deg)' }}>{title}</h3>
        <p className="mt-1 text-sm font-black leading-snug text-ink short:hidden">{desc}</p>
        <div className="mt-auto pt-2 short:pt-1 [&>button]:short:h-9 [&>button]:short:text-sm">{action}</div>
      </div>
    </motion.section>
  )
}

function Chip({ bg, children }: { bg: string; children: React.ReactNode }) {
  return (
    <span className="whitespace-nowrap rounded-lg border-[3px] border-ink px-2 py-0.5 font-display text-xs tracking-wide text-ink shadow-[0_3px_0_#21182E] short:px-1.5 short:text-[10px]" style={{ background: bg }}>
      {children}
    </span>
  )
}

export const args = {
  charId: 'mango',
  mode: 'tag-rush',
  mapId: 'seaside-market',
}

export const argTypes = {
  charId: { control: 'select', options: ['mango', 'tiki', 'miso', 'ube'] },
  mode: { control: 'select', options: ['tag-rush', 'last-splash', 'duo-dash', 'one-pop'] },
  mapId: { control: 'select', options: ['seaside-market', 'barangay-plaza', 'bamboo-forest', 'volcanic-island', 'midnight-fiesta', 'pirate-harbor', 'crystal-cavern', 'rice-terrace', 'coconut-beach', 'water-park'] },
}
