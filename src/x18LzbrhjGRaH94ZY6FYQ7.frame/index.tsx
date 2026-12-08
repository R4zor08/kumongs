import React, { useEffect, useState } from 'react'
import { motion } from 'framer-motion'
import QRCode from 'qrcode'
import { CHARACTERS, DIFFICULTIES, charById, mapById, modeById } from '../shared/splatik/data'
import type { CharId, MapId, ModeId } from '../shared/splatik/data'
import { useSettings } from '../shared/splatik/settings'
import { sfx } from '../shared/splatik/audio'
import { useRoom, joinUrl, updateHost, MAX_PLAYERS } from '../shared/splatik/net'
import type { RoomPlayer, NetStatus } from '../shared/splatik/net'
import { TropicalBackground, ScreenHeader, ArcadeButton, CharacterFrame, EASE } from '../shared/splatik/ui'
import { IconCopy, IconBot, IconCheck, IconCrown, IconSignal } from '../shared/splatik/icons'

type Props = Partial<typeof args> & {
  onSetup?: () => void; onChangeCharacter?: () => void; onStart?: () => void; onLeave?: () => void
}

export default function MultiplayerLobby(props: Props) {
  const a = { ...args, ...props }
  const s = useSettings()
  const room = useRoom()
  // Out of a live room (viewed on its own), the lobby shows the args as a stand-in room.
  const live = room.role !== null
  const role = live ? room.role : (a.role as 'host' | 'guest')
  const isHost = role === 'host'
  const code = live ? room.code : a.roomCode
  const status: NetStatus = live ? room.status : (a.status as NetStatus)
  const players: RoomPlayer[] = live ? room.players : demoPlayers(a.charId as CharId, s.nickname, a.guests)
  const mapId = (live ? room.rules.mapId : a.mapId) as MapId
  const mode = (live ? room.rules.mode : a.mode) as ModeId
  const difficulty = live ? room.rules.difficulty : a.difficulty
  const botsFill = live ? room.rules.botsFill : a.botsFill
  const me = live ? room.me : 'host'

  const [localFill, setLocalFill] = useState(botsFill)
  useEffect(() => setLocalFill(botsFill), [botsFill])
  const fill = localFill || mode === 'duo-dash'

  const map = mapById(mapId)
  const m = modeById(mode)
  const diff = DIFFICULTIES.find((d) => d.id === difficulty) ?? DIFFICULTIES[1]
  const taken = new Set(players.map((pl) => pl.charId))
  const bots = fill ? CHARACTERS.filter((c) => !taken.has(c.id)).slice(0, MAX_PLAYERS - players.length) : []
  const waiting = MAX_PLAYERS - players.length - bots.length
  // Bots alone are always playable, even if the room couldn't open for others.
  const canStart = isHost && players.length + bots.length >= 2 && (status !== 'opening' || bots.length > 0)

  const toggleFill = (v: boolean) => {
    sfx.click()
    setLocalFill(v)
    updateHost({}, { botsFill: v })
  }

  return (
    <TropicalBackground image={map.art} tint="rgba(33,24,46,.82)" particles={false}>
      <div className="flex h-full flex-col">
        <ScreenHeader
          title={isHost ? 'YOUR ROOM' : `ROOM ${code}`}
          subtitle={isHost ? 'Friends on the same Wi-Fi or hotspot join with the code.' : 'Connected. The host starts the match.'}
          onBack={onLeaveWith(a.onLeave)}
          right={!isHost && live ? <PingChip ping={room.ping} /> : undefined}
        />

        <div className="no-scrollbar grid min-h-0 flex-1 grid-cols-1 gap-3 overflow-y-auto px-3 pb-3 pt-3 sm:px-6 md:grid-cols-[minmax(0,5fr)_minmax(0,8fr)] md:gap-5 short:grid-cols-[minmax(0,5fr)_minmax(0,8fr)] short:gap-2 short:pt-1">
          {isHost ? <JoinCard code={code} status={status} error={live ? room.error : ''} /> : <GuestCard code={code} hostName={players[0]?.name ?? 'Host'} />}

          <ul className="grid grid-cols-2 content-start gap-3 short:gap-2">
            {players.map((pl, i) => (
              <Slot key={pl.peer} index={i}>
                <PlayerSlot player={pl} isMe={pl.peer === me} isHost={pl.peer === 'host'} onSwap={pl.peer === me ? a.onChangeCharacter : undefined} />
              </Slot>
            ))}
            {bots.map((c, i) => (
              <Slot key={c.id} index={players.length + i}>
                <div className="flex h-full items-center gap-3 short:gap-2">
                  <div className="relative shrink-0">
                    <CharacterFrame char={c} size={64} className="short:!h-12 short:!w-12" />
                    <span className="absolute -right-2 -top-2 grid h-7 w-7 place-items-center rounded-full border-[3px] border-ink bg-ink-3"><IconBot size={18} /></span>
                  </div>
                  <div className="min-w-0">
                    <p className="stroke-ink truncate font-display text-lg text-cream">{c.name}</p>
                    <span className="whitespace-nowrap rounded-md border-2 border-ink bg-cream px-1.5 font-display text-[11px] tracking-wide text-ink">BOT · {diff.name.toUpperCase()}</span>
                  </div>
                </div>
              </Slot>
            ))}
            {Array.from({ length: waiting }).map((_, i) => (
              <Slot key={`w${i}`} index={players.length + bots.length + i} empty>
                <div className="flex h-full items-center gap-3 short:gap-2">
                  <span className="anim-shimmer shrink-0"><IconSignal size={34} strength={(i % 3) + 1} /></span>
                  <div className="min-w-0">
                    <p className="font-display text-base text-cream/85">OPEN SLOT</p>
                    <p className="truncate text-[11px] font-black text-cream/60">Waiting for a player…</p>
                  </div>
                </div>
              </Slot>
            ))}
          </ul>
        </div>

        {/* Rules + start */}
        <div className="px-3 pb-3 sm:px-6 short:pb-2">
          <div className="flex flex-col gap-3 rounded-3xl border-[3px] border-ink bg-ink-2/95 p-3 shadow-[0_6px_0_#21182E] md:flex-row md:items-center md:gap-4 short:flex-row short:items-center short:gap-2 short:p-2">
            <img src={map.art} alt="" className="hidden h-14 w-20 shrink-0 rounded-xl border-[3px] border-ink object-cover sm:block short:h-10 short:w-14" />
            <div className="min-w-0 flex-1">
              <p className="truncate font-display text-lg leading-tight text-cream short:text-base">
                <span style={{ color: m.color }}>{m.name}</span> · {map.name}
              </p>
              <p className="truncate text-xs font-extrabold text-cream/70">{m.rule}</p>
            </div>
            {isHost ? (
              <div className="flex flex-wrap items-center gap-2">
                <label className={`flex items-center gap-2 rounded-xl border-[3px] border-ink bg-ink-3 px-2.5 py-1.5 ${mode === 'duo-dash' ? 'opacity-60' : 'cursor-pointer'}`} title={mode === 'duo-dash' ? 'Duo Dash needs four splatters, so bots fill the teams.' : undefined}>
                  <input type="checkbox" checked={fill} disabled={mode === 'duo-dash'} onChange={(e) => toggleFill(e.target.checked)} className="h-4 w-4 accent-[#42E0B1]" />
                  <span className="whitespace-nowrap font-display text-sm tracking-wide text-cream">FILL WITH BOTS</span>
                </label>
                <ArcadeButton tone="purple" onClick={a.onSetup}>RULES</ArcadeButton>
                <ArcadeButton tone="gold" size="lg" disabled={!canStart} onClick={a.onStart} title={canStart ? undefined : 'Need at least one more splatter'}>START</ArcadeButton>
              </div>
            ) : (
              <p className="flex items-center gap-2 whitespace-nowrap rounded-xl border-[3px] border-ink bg-ink-3 px-3 py-2 font-display text-sm tracking-wide text-cream">
                <span className="anim-shimmer h-2.5 w-2.5 rounded-full bg-mint" />
                WAITING FOR {(players[0]?.name ?? 'HOST').toUpperCase()}
              </p>
            )}
          </div>
        </div>
      </div>
    </TropicalBackground>
  )
}

/** Big code and QR: the one thing a host needs to hand to friends. */
function JoinCard({ code, status, error }: { code: string; status: NetStatus; error: string }) {
  const [qr, setQr] = useState('')
  const [copied, setCopied] = useState(false)
  const ready = status === 'open'

  useEffect(() => {
    if (!code) return
    let cancelled = false
    QRCode.toDataURL(joinUrl(code), { margin: 1, width: 280, color: { dark: '#21182E', light: '#FFF1D6' } })
      .then((url) => { if (!cancelled) setQr(url) })
      .catch(() => undefined)
    return () => { cancelled = true }
  }, [code])

  const copy = () => {
    sfx.click()
    navigator.clipboard?.writeText(code).catch(() => undefined)
    setCopied(true)
    setTimeout(() => setCopied(false), 1400)
  }

  return (
    <section className="flex flex-col items-center gap-3 rounded-3xl border-[3px] border-ink bg-ink-2/95 p-4 text-center shadow-[0_6px_0_#21182E] sm:flex-row md:flex-col short:flex-col short:gap-1.5 short:p-2">
      <div className="relative grid aspect-square w-36 shrink-0 place-items-center overflow-hidden rounded-2xl border-[3px] border-ink bg-cream sm:w-40 lg:w-48 short:w-24">
        {qr && ready ? (
          <motion.img key={qr} src={qr} alt={`QR code to join room ${code}`} className="h-full w-full" initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ duration: 0.2, ease: EASE }} />
        ) : (
          <span className="anim-shimmer font-display text-sm text-ink/70">{status === 'error' ? 'OFFLINE' : 'OPENING…'}</span>
        )}
      </div>
      <div className="flex min-w-0 flex-col items-center gap-2 short:gap-1">
        <button
          type="button"
          onClick={copy}
          disabled={!code}
          className="flex items-center gap-2 rounded-2xl border-[3px] border-ink bg-cream py-1 pl-3 pr-2 transition-transform duration-[120ms] ease-out active:translate-y-[2px]"
          style={{ boxShadow: 'inset 0 -4px 0 #E8C48A, 0 4px 0 #21182E' }}
          aria-label={`Copy room code ${code}`}
        >
          <span className="font-display text-3xl tracking-[0.18em] text-ink lg:text-4xl short:text-2xl">{code || '·····'}</span>
          <span className="grid h-8 w-8 place-items-center rounded-lg border-2 border-ink bg-ink-3">
            {copied ? <IconCheck size={20} /> : <IconCopy size={20} />}
          </span>
        </button>
        <div aria-live="polite" className="max-w-[260px]">
          {status === 'error' ? (
            <p className="rounded-xl border-[3px] border-ink bg-danger/90 px-3 py-1.5 text-xs font-black text-white">{error}</p>
          ) : (
            <p className="text-xs font-extrabold text-cream/75 short:text-[11px]">
              {ready ? 'Scan with a phone camera, or tap JOIN LAN on another device and type the code.' : 'Opening your room on this network…'}
            </p>
          )}
        </div>
      </div>
    </section>
  )
}

function GuestCard({ code, hostName }: { code: string; hostName: string }) {
  return (
    <section className="flex flex-col items-center justify-center gap-2 rounded-3xl border-[3px] border-ink bg-ink-2/95 p-4 text-center shadow-[0_6px_0_#21182E] short:p-2">
      <span className="grid h-14 w-14 place-items-center rounded-full border-[3px] border-ink bg-mint short:h-10 short:w-10"><IconCheck size={30} /></span>
      <p className="stroke-ink font-display text-2xl text-cream short:text-lg">YOU&apos;RE IN!</p>
      <p className="max-w-[240px] text-xs font-extrabold text-cream/75">Joined {hostName}&apos;s room <span className="font-display tracking-[0.15em] text-gold">{code}</span>. Pick your splatter while you wait.</p>
    </section>
  )
}

function PlayerSlot({ player, isMe, isHost, onSwap }: { player: RoomPlayer; isMe: boolean; isHost: boolean; onSwap?: () => void }) {
  const c = charById(player.charId)
  const body = (
    <>
      <div className="relative shrink-0">
        <CharacterFrame char={c} size={64} className="short:!h-12 short:!w-12" />
        {isHost && <IconCrown size={24} className="absolute -right-2.5 -top-3 rotate-12" />}
      </div>
      <div className="min-w-0 text-left">
        <p className={`stroke-ink truncate font-display text-lg ${isMe ? 'text-gold' : 'text-cream'}`}>{player.name}</p>
        <span className={`whitespace-nowrap rounded-md border-2 border-ink px-1.5 font-display text-[11px] tracking-wide text-ink ${isMe ? 'bg-gold' : 'bg-mint'}`}>
          {isMe ? 'YOU' : isHost ? 'HOST' : 'PLAYER'} · {c.name.toUpperCase()}
        </span>
        {onSwap && <p className="mt-0.5 truncate text-[11px] font-black text-cream/60 short:hidden">Tap to swap</p>}
      </div>
    </>
  )
  if (!onSwap) return <div className="flex h-full items-center gap-3 short:gap-2">{body}</div>
  return (
    <button type="button" onClick={() => { sfx.click(); onSwap() }} className="flex h-full w-full items-center gap-3 transition-transform duration-[120ms] ease-out active:translate-y-[2px] short:gap-2">
      {body}
    </button>
  )
}

function Slot({ index, empty, children }: { index: number; empty?: boolean; children: React.ReactNode }) {
  return (
    <motion.li
      initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.22, delay: index * 0.04, ease: EASE }}
      className={`min-h-[92px] rounded-3xl border-[3px] border-ink p-3 short:min-h-[64px] short:rounded-2xl short:p-2 ${empty ? 'border-dashed bg-ink/45' : 'bg-ink-2/95 shadow-[0_5px_0_#21182E]'}`}
    >
      {children}
    </motion.li>
  )
}

function PingChip({ ping }: { ping: number }) {
  const strength = ping === 0 ? 2 : ping < 40 ? 3 : ping < 100 ? 2 : 1
  return (
    <span className="flex items-center gap-1.5 rounded-xl border-[3px] border-ink bg-ink-2 px-2 py-1 font-display text-xs tracking-wide text-cream shadow-[0_3px_0_#21182E]">
      <IconSignal size={20} strength={strength} />
      {ping ? `${ping} MS` : 'LAN'}
    </span>
  )
}

const onLeaveWith = (fn?: () => void) => () => { sfx.click(); fn?.() }

function demoPlayers(charId: CharId, nickname: string, guests: number): RoomPlayer[] {
  const others = CHARACTERS.filter((c) => c.id !== charId)
  const names = ['Kai', 'Lani']
  return [
    { peer: 'host', name: nickname, charId },
    ...others.slice(0, Math.max(0, Math.min(2, guests))).map((c, i) => ({ peer: `guest-${i}`, name: names[i], charId: c.id })),
  ]
}

export const args = {
  role: 'host',
  status: 'open',
  roomCode: 'K7MPX',
  guests: 1,
  charId: 'mango',
  mapId: 'seaside-market',
  mode: 'tag-rush',
  difficulty: 'standard',
  botsFill: true,
}

export const argTypes = {
  role: { control: 'radio', options: ['host', 'guest'] },
  status: { control: 'select', options: ['opening', 'open', 'error'] },
  guests: { control: 'range', min: 0, max: 2, step: 1 },
  mode: { control: 'select', options: ['tag-rush', 'last-splash', 'duo-dash', 'one-pop'] },
  botsFill: { control: 'boolean' },
}
