import React, { useEffect, useRef, useState } from 'react'
import { charById } from '../shared/splatik/data'
import type { CharId } from '../shared/splatik/data'
import { sfx } from '../shared/splatik/audio'
import { getSettings, useSettings } from '../shared/splatik/settings'
import { useRoom, joinRoom, leaveRoom } from '../shared/splatik/net'
import { TropicalBackground, ScreenHeader, ArcadeButton, CharacterFrame } from '../shared/splatik/ui'
import { IconMultiplayer } from '../shared/splatik/icons'

type Props = Partial<typeof args> & { onBack?: () => void; onJoined?: () => void; onHost?: () => void }

export default function JoinRoom(props: Props) {
  const { state, code: initialCode, autoJoin, onBack, onJoined, onHost } = { ...args, ...props }
  const room = useRoom()
  const [code, setCode] = useState(initialCode)
  const inputRef = useRef<HTMLInputElement>(null)
  const tiki = charById('tiki')
  const s = useSettings()
  const me = charById(s.favoriteChar)

  // A live attempt wins over the stand-in state set from the controls.
  const trying = room.role === 'guest'
  const phase = trying ? (room.status === 'connected' ? 'joined' : room.status === 'connecting' ? 'connecting' : room.status === 'error' || room.status === 'closed' ? 'error' : 'idle') : state
  const error = trying ? room.error : `Room ${code || 'K7MPX'} isn't answering. Check you're on the same Wi-Fi or hotspot as the host.`

  useEffect(() => setCode(initialCode), [initialCode])
  useEffect(() => { if (trying && room.status === 'connected') onJoined?.() }, [trying, room.status])
  // A scanned QR arrives with the code filled in: join straight away.
  useEffect(() => { if (autoJoin && initialCode.length === 5) join(initialCode) }, [])

  function join(c = code) {
    if (c.length < 5) { inputRef.current?.focus(); return }
    sfx.click()
    const s = getSettings()
    joinRoom(c, { name: s.nickname, charId: s.favoriteChar as CharId })
  }

  const back = () => { if (trying) leaveRoom(); onBack?.() }
  const busy = phase === 'connecting' || phase === 'joined'

  return (
    <TropicalBackground image={tiki.art} tint="linear-gradient(rgba(10,40,80,.72), rgba(20,24,52,.86))" particles={false} className="[&>img]:blur-sm">
      <div className="flex h-full flex-col">
        <ScreenHeader title="JOIN A ROOM" subtitle="Get the code from the host's screen, or scan their QR." onBack={back} />

        <div className="no-scrollbar grid min-h-0 flex-1 grid-cols-1 content-center items-center gap-5 overflow-y-auto px-3 pb-4 pt-2 sm:px-6 md:grid-cols-[minmax(0,7fr)_minmax(0,4fr)] md:gap-8 lg:px-12 short:grid-cols-[minmax(0,7fr)_minmax(0,4fr)] short:content-stretch short:gap-3 short:pb-2">
          {/* Code entry — the primary path, in Join's blue */}
          <section
            className="rounded-[28px] border-4 border-ink p-2 short:rounded-[22px] short:p-1.5"
            style={{ background: '#00BFFF', boxShadow: 'inset 0 -7px 0 #005391, 0 7px 0 #21182E' }}
          >
            <div className="flex flex-col gap-4 rounded-[20px] border-[3px] border-ink bg-ink-2 p-4 sm:p-6 short:gap-2 short:p-3">
            <div className="flex items-center gap-3">
              <span className="grid h-12 w-12 shrink-0 place-items-center rounded-full border-[3px] border-ink bg-cream shadow-[0_3px_0_#21182E] short:h-9 short:w-9">
                <IconMultiplayer size={28} />
              </span>
              <div className="min-w-0">
                <label htmlFor="room-code" className="stroke-ink block font-display text-2xl italic leading-none text-white sm:text-3xl short:text-lg" style={{ transform: 'skewX(-6deg)' }}>ROOM CODE</label>
                <p className="mt-1 text-xs font-extrabold text-cream/75 short:hidden">5 letters or numbers · not case-sensitive</p>
              </div>
            </div>
            <div className="relative cursor-text" onClick={() => inputRef.current?.focus()}>
              <input
                id="room-code"
                ref={inputRef}
                value={code}
                disabled={busy}
                onChange={(e) => { setCode(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 5)); if (trying && room.status === 'error') leaveRoom() }}
                onKeyDown={(e) => { if (e.key === 'Enter') join() }}
                autoComplete="off"
                autoCapitalize="characters"
                spellCheck={false}
                className="absolute inset-0 opacity-0"
                aria-describedby="code-status"
              />
              <div className="flex justify-between gap-2 sm:gap-3">
                {Array.from({ length: 5 }).map((_, i) => {
                  const ch = code[i]
                  const cursor = i === code.length && !busy
                  return (
                    <span
                      key={i}
                      className="relative grid aspect-[4/5] min-w-0 flex-1 place-items-center rounded-2xl border-[3px] border-ink font-display text-4xl text-ink sm:text-6xl short:aspect-[5/4] short:text-3xl"
                      style={{
                        background: ch ? '#FFF1D6' : '#3D2C55',
                        boxShadow: cursor
                          ? '0 0 0 3px #00BFFF, inset 0 -5px 0 rgba(0,0,0,.18), 0 5px 0 #21182E'
                          : ch ? 'inset 0 -5px 0 #E3C99A, inset 0 2px 0 #fff, 0 5px 0 #21182E' : 'inset 0 -5px 0 rgba(0,0,0,.2), 0 5px 0 #21182E',
                      }}
                    >
                      {ch ?? ''}
                      {cursor && <span className="anim-shimmer absolute bottom-[18%] h-1 w-[40%] rounded-full bg-ocean" />}
                    </span>
                  )
                })}
              </div>
            </div>
            <div id="code-status" className="min-h-[40px] short:min-h-[28px]" aria-live="polite">
              {phase === 'error' && (
                <p className="rounded-xl border-[3px] border-ink bg-danger/90 px-3 py-2 text-sm font-black text-white short:py-1 short:text-xs">{error}</p>
              )}
              {phase === 'connecting' && (
                <p className="flex items-center gap-2 text-sm font-black text-cream/85">
                  <span className="anim-shimmer h-2.5 w-2.5 rounded-full bg-ocean" />
                  Finding room {code} on this network…
                </p>
              )}
              {phase === 'idle' && code.length < 5 && (
                <p className="text-sm font-extrabold text-cream/60 short:text-xs">{5 - code.length} to go</p>
              )}
              {phase === 'idle' && code.length === 5 && (
                <p className="text-sm font-extrabold text-mint short:text-xs">Ready. Press Join or Enter.</p>
              )}
            </div>
            <ArcadeButton tone="blue" size="lg" full disabled={code.length < 5 || busy} onClick={() => join()}>
              {phase === 'connecting' ? 'CONNECTING…' : 'JOIN ROOM'}
            </ArcadeButton>
            </div>

            {/* Who the host will see arrive */}
            <div className="flex items-center gap-2 px-2 pb-1 pt-2 short:pt-1">
              <CharacterFrame char={me} size={32} />
              <p className="min-w-0 truncate text-sm font-black text-ink short:text-xs">
                Joining as <span className="font-display tracking-wide">{s.nickname}</span> · {me.name}
              </p>
            </div>
          </section>

          {/* How it works: the steps a first-timer needs, once */}
          <aside className="flex flex-col gap-4 rounded-3xl bg-ink/60 p-5 short:gap-2 short:p-3">
            <h2 className="stroke-ink font-display text-xl italic text-gold short:text-base" style={{ transform: 'skewX(-6deg)' }}>HOW TO CONNECT</h2>
            <ol className="relative flex flex-col gap-4 short:gap-1.5">
              <span aria-hidden className="absolute bottom-3 left-[13px] top-3 w-0.5 bg-cream/20 short:hidden" />
              {STEPS.map((step, i) => (
                <li key={step} className="relative flex gap-3 text-sm font-extrabold leading-snug text-cream/90 short:text-xs">
                  <span className="grid h-7 w-7 shrink-0 place-items-center rounded-full border-[3px] border-ink bg-gold font-display text-xs text-ink short:h-5 short:w-5 short:border-2 short:text-[10px]">{i + 1}</span>
                  <span className="pt-1 short:pt-0">{step}</span>
                </li>
              ))}
            </ol>
            <p className="border-t border-cream/15 pt-3 text-xs font-bold leading-relaxed text-cream/65 short:hidden">
              Game traffic stays between your devices. They only need internet for a second to find each other, so a phone hotspot with data works.
            </p>
            <div className="mt-1 flex flex-wrap items-center gap-3 short:mt-0">
              <ArcadeButton tone="mint" size="sm" onClick={onHost}>HOST INSTEAD</ArcadeButton>
              <span className="text-xs font-extrabold text-cream/60 short:hidden">No code? Start a room yourself.</span>
            </div>
          </aside>
        </div>
      </div>
    </TropicalBackground>
  )
}

const STEPS = [
  'Put every device on the same Wi-Fi, or join one phone’s hotspot.',
  'On one device, choose Host a Room and press Create Room.',
  'Scan its QR with your camera, or type its 5-letter code here.',
]

export const args = {
  state: 'idle',
  code: '',
  autoJoin: false,
}

export const argTypes = {
  state: { control: 'radio', options: ['idle', 'connecting', 'error'] },
  code: { control: 'text' },
}
