import React, { useEffect, useRef, useState } from 'react'
import { AnimatePresence, motion } from 'framer-motion'
import { CHARACTERS, charById, modeById, mapById } from '../shared/splatik/data'
import type { CharId, MapId, ModeId, Difficulty, MatchResult } from '../shared/splatik/data'
import { useSettings, getSettings, prefersReducedMotion } from '../shared/splatik/settings'
import { sfx } from '../shared/splatik/audio'
import { ArcadeButton, RoundButton, CharacterFrame, Panel, EASE } from '../shared/splatik/ui'
import { IconPause, IconSun, IconWave, IconCrown, IconHeart } from '../shared/splatik/icons'
import { createGame, step, buildResult, countdownValue, timeLeft, myFighter, W, H } from './components/engine'
import type { Game, Input, GameEvent, RosterEntry, NetEvent } from './components/engine'
import { makeSnapshot, RemoteInputs, GuestSync, SNAP_HZ } from './components/netsync'
import type { Snapshot, InputMsg } from './components/netsync'
import { getRoom, useRoom, sendGame, onGame } from '../shared/splatik/net'
import { createRenderer, draw } from './components/render'
import type { Renderer, Camera } from './components/render'
import { TouchControls } from './components/TouchControls'

type Props = Partial<typeof args> & { onFinish?: (r: MatchResult) => void; onLeave?: () => void }

export default function Gameplay(props: Props) {
  const p = { ...args, ...props }
  const charId = p.charId as CharId
  const mapId = p.mapId as MapId
  const mode = p.mode as ModeId
  const difficulty = p.difficulty as Difficulty
  const settings = useSettings()
  const still = prefersReducedMotion(settings)
  const room = useRoom()
  const net = p.session === 'host' || p.session === 'guest' ? (p.session as 'host' | 'guest') : null
  const hostGone = net === 'guest' && room.role === 'guest' && (room.status === 'closed' || room.status === 'error')

  const canvasRef = useRef<HTMLCanvasElement>(null)
  const gameRef = useRef<Game | null>(null)
  const inputRef = useRef<Input>({ moveX: 0, moveY: 0, aim: null, aimDist: null, firing: false, roll: false, lob: false, refill: false })
  const touchRef = useRef({ move: { x: 0, y: 0 }, aiming: false })
  const mouseRef = useRef({ x: 0, y: 0, active: false })
  const camRef = useRef<Camera>({ x: W / 2, y: H / 2, zoom: 0.8 })
  const pausedRef = useRef(p.state === 'paused')
  const onFinishRef = useRef(props.onFinish)
  onFinishRef.current = props.onFinish

  const [paused, setPausedState] = useState(p.state === 'paused')
  const [runId, setRunId] = useState(0)
  const [hud, setHud] = useState<Hud | null>(null)
  const [done, setDone] = useState<MatchResult | null>(null)
  const [touchMode, setTouchMode] = useState(false)

  const setPaused = (v: boolean) => {
    pausedRef.current = v
    setPausedState(v)
    const i = inputRef.current
    i.firing = false; i.refill = false
  }
  useEffect(() => setPaused(p.state === 'paused'), [p.state])

  useEffect(() => {
    if (typeof window !== 'undefined' && window.matchMedia?.('(pointer: coarse)').matches) setTouchMode(true)
  }, [])

  /* ───── Game loop ───── */
  useEffect(() => {
    const canvas = canvasRef.current
    if (!canvas) return
    const ctx = canvas.getContext('2d', { alpha: false, desynchronized: true }) as CanvasRenderingContext2D
    const lite = getSettings().graphics === 'battery'

    // LAN: everyone in the room's roster, in join order, with bots in the open slots.
    const match = net ? getRoom().match : null
    const meId = getRoom().me
    let roster: RosterEntry[] | undefined
    if (net && match) {
      roster = match.roster.map((pl) => ({ charId: pl.charId, name: pl.name, ctrl: pl.peer === meId ? 'local' : 'remote' }))
      if (match.botsFill || match.mode === 'duo-dash') {
        for (const c of CHARACTERS) if (roster.length < 4 && !roster.some((e) => e.charId === c.id)) roster.push({ charId: c.id, name: c.name, ctrl: 'bot' })
      }
    }
    const g = createGame({
      charId, nickname: getSettings().nickname, lite, roster, host: net === 'host',
      mapId: (match?.mapId ?? mapId) as MapId, mode: (match?.mode ?? mode) as ModeId, difficulty: (match?.difficulty ?? difficulty) as Difficulty,
    })
    const r: Renderer = createRenderer(g.map)
    gameRef.current = g
    // Start looking at the local fighter — corner spawns are easy to miss while the camera
    // is still sitting in the middle of the arena.
    const spawn = myFighter(g)
    camRef.current = { ...camRef.current, x: spawn.x, y: spawn.y }
    setDone(null)
    const keys = new Set<string>()
    let raf = 0
    let last = performance.now()
    let hudAt = 0
    let hudKey = ''
    let lastCount = 99
    let finished = false
    let frames = 0, fpsAt = last, fps = 60

    // Canvas size is read from a ResizeObserver, never mid-frame, so drawing never forces a layout.
    let vw = canvas.clientWidth, vh = canvas.clientHeight
    const ro = new ResizeObserver(([e]) => { vw = e.contentRect.width; vh = e.contentRect.height })
    ro.observe(canvas)
    // Auto graphics drops resolution step by step while a device can't keep up, and wins it back when it can.
    const coarse = window.matchMedia?.('(pointer: coarse)').matches
    let autoScale = 1
    let slowFor = 0, fastFor = 0

    // LAN plumbing
    const remote = new RemoteInputs()
    const guest = net === 'guest' ? new GuestSync(g) : null
    let snapAt = 0, sentAt = 0
    let rolled = false, lobbed = false
    const byPeer = new Map((match?.roster ?? []).map((pl) => [pl.peer, pl.charId]))
    const offGame = net
      ? onGame((d, from) => {
          const msg = d as Snapshot | InputMsg
          if (net === 'host' && msg.k === 'i') { const id = byPeer.get(from); if (id) remote.receive(id, msg) }
          if (guest && msg.k === 's') {
            guest.rtt = Math.max(0.005, getRoom().ping / 1000)
            guest.apply(msg, (e) => guestEvent(g, e))
          }
        })
      : () => undefined

    const onKeyDown = (e: KeyboardEvent) => {
      const k = e.key.toLowerCase()
      if ([' ', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].includes(k)) e.preventDefault()
      if (k === 'escape' || k === 'p') { setPaused(!pausedRef.current); return }
      if (e.repeat) return
      keys.add(k)
      if (k === ' ') { inputRef.current.roll = true; rolled = true }
      if (k === 'q') { inputRef.current.lob = true; lobbed = true }
    }
    const onKeyUp = (e: KeyboardEvent) => keys.delete(e.key.toLowerCase())
    window.addEventListener('keydown', onKeyDown)
    window.addEventListener('keyup', onKeyUp)

    const frame = (now: number) => {
      const dt = Math.min(0.033, (now - last) / 1000)
      last = now
      const s = getSettings()
      const cap = s.graphics === 'battery' ? 1 : s.graphics === 'high' ? 2.5 : s.graphics === 'balanced' ? 1.5 : coarse ? 1.75 : 2
      const dpr = Math.max(1, Math.min(window.devicePixelRatio || 1, cap) * (s.graphics === 'auto' ? autoScale : 1))
      if (vw < 2 || vh < 2) { raf = requestAnimationFrame(frame); return }
      const bw = Math.round(vw * dpr), bh = Math.round(vh * dpr)
      if (canvas.width !== bw || canvas.height !== bh) { canvas.width = bw; canvas.height = bh }

      const cam = camRef.current
      const base = Math.min(vw / 1300, vh / 820)
      cam.zoom = Math.min(1.1, Math.max(base, (Math.min(vw, vh) / 720) * 0.8))
      const me = myFighter(g)

      // A LAN match never stops for one player's pause menu.
      if (!pausedRef.current || net) {
        const inp = inputRef.current
        const t = touchRef.current
        const kx = (keys.has('d') || keys.has('arrowright') ? 1 : 0) - (keys.has('a') || keys.has('arrowleft') ? 1 : 0)
        const ky = (keys.has('s') || keys.has('arrowdown') ? 1 : 0) - (keys.has('w') || keys.has('arrowup') ? 1 : 0)
        inp.moveX = kx || t.move.x
        inp.moveY = ky || t.move.y
        inp.refill = false
        if (mouseRef.current.active && !t.aiming) {
          const wx = cam.x + (mouseRef.current.x - vw / 2) / cam.zoom
          const wy = cam.y + (mouseRef.current.y - vh / 2) / cam.zoom
          inp.aim = Math.atan2(wy - me.y, wx - me.x)
          inp.aimDist = Math.hypot(wx - me.x, wy - me.y)
        } else if (!t.aiming && (t.move.x || t.move.y)) {
          inp.aim = Math.atan2(t.move.y, t.move.x)
          inp.aimDist = null
        }

        const live = !pausedRef.current
        const local: Input = live ? inp : { ...inp, moveX: 0, moveY: 0, firing: false, roll: false, lob: false, refill: false }
        if (guest) {
          // Touch and mouse set roll and lob straight on the input: count those taps too.
          if (inp.roll) rolled = true
          if (inp.lob) lobbed = true
          guest.frame(dt, me, local)
          if (now - sentAt > 1000 / 40 || rolled || lobbed) {
            sendGame(guest.input(local, rolled && live, lobbed && live))
            sentAt = now; rolled = false; lobbed = false
          }
        } else {
          step(g, dt, local, remote.inputs)
          remote.consumed()
          if (net === 'host' && now - snapAt >= 1000 / SNAP_HZ) { snapAt = now; sendGame(makeSnapshot(g)) }
        }
        inp.roll = false
        inp.lob = false
        playEvents(g.events)
        g.events.length = 0

        const c = countdownValue(g)
        if (c !== lastCount && c >= 0) { if (c > 0) sfx.countdown(false); lastCount = c }
        if (lastCount > 0 && g.time >= 0) { sfx.countdown(true); lastCount = 0 }

        if (g.phase === 'over' && !finished && g.time - g.overAt > 1.8) {
          finished = true
          // The host keeps streaming briefly so every guest sees the final whistle.
          if (net === 'host') sendGame(makeSnapshot(g))
          const result = buildResult(g)
          if (onFinishRef.current) onFinishRef.current(result)
          else setDone(result)
        }
      }

      // Camera follows the player (or the action once they are out).
      const focus = me.alive ? me : g.fighters.find((f) => f.alive) ?? me
      const halfW = vw / 2 / cam.zoom, halfH = vh / 2 / cam.zoom
      const tx = halfW * 2 >= W + 160 ? W / 2 : clamp(focus.x, halfW - 80, W - halfW + 80)
      const ty = halfH * 2 >= H + 160 ? H / 2 : clamp(focus.y, halfH - 80, H - halfH + 80)
      const k = Math.min(1, dt * 6)
      cam.x += (tx - cam.x) * k
      cam.y += (ty - cam.y) * k

      ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
      if (still) g.shake = 0
      draw(ctx, g, r, cam, vw, vh, { shapeMarkers: s.shapeMarkers, highContrast: s.highContrast, aimLine: mouseRef.current.active || touchRef.current.aiming })

      frames++
      if (now - fpsAt > 500) {
        fps = Math.round((frames * 1000) / (now - fpsAt)); frames = 0; fpsAt = now
        if (fps < 48) { slowFor += 0.5; fastFor = 0 } else if (fps >= 58) { fastFor += 0.5; slowFor = 0 }
        if (slowFor >= 1.5 && autoScale > 0.55) { autoScale = Math.max(0.55, autoScale - 0.15); slowFor = 0 }
        if (fastFor >= 6 && autoScale < 1) { autoScale = Math.min(1, autoScale + 0.15); fastFor = 0 }
      }
      // The HUD re-renders only when something on it actually changed.
      if (now - hudAt > 100) {
        hudAt = now
        const h = snapshot(g, fps)
        const key = JSON.stringify(h)
        if (key !== hudKey) { hudKey = key; setHud(h) }
      }
      raf = requestAnimationFrame(frame)
    }
    raf = requestAnimationFrame(frame)
    return () => {
      cancelAnimationFrame(raf)
      ro.disconnect()
      offGame()
      window.removeEventListener('keydown', onKeyDown)
      window.removeEventListener('keyup', onKeyUp)
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [runId, charId, mapId, mode, difficulty, net])

  /* ───── Pointer input on the arena ───── */
  const onPointerMove = (e: React.PointerEvent) => {
    if (e.pointerType !== 'mouse') return
    const rect = canvasRef.current!.getBoundingClientRect()
    mouseRef.current = { x: e.clientX - rect.left, y: e.clientY - rect.top, active: true }
  }
  const onPointerDown = (e: React.PointerEvent) => {
    if (e.pointerType !== 'mouse') { setTouchMode(true); return }
    onPointerMove(e)
    if (pausedRef.current) return
    if (e.button === 0) inputRef.current.firing = true
    if (e.button === 2) inputRef.current.lob = true
  }
  const onPointerUp = (e: React.PointerEvent) => { if (e.pointerType === 'mouse' && e.button === 0) inputRef.current.firing = false }

  const restart = () => { setPaused(false); setRunId((n) => n + 1) }
  const modeInfo = modeById(mode)
  const me = hud?.fighters.find((f) => f.isPlayer)

  return (
    <div className={`relative h-screen w-full select-none overflow-hidden bg-ink font-body text-cream ${still ? 'reduce-motion' : ''}`}>
      <canvas
        ref={canvasRef}
        className="absolute inset-0 h-full w-full touch-none"
        onPointerMove={onPointerMove}
        onPointerDown={onPointerDown}
        onPointerUp={onPointerUp}
        onPointerLeave={() => { inputRef.current.firing = false }}
        onContextMenu={(e) => e.preventDefault()}
      />

      {/* ───── Top HUD ───── */}
      <div className="pointer-events-none absolute inset-x-0 top-0 flex items-start justify-between gap-2 p-2 sm:p-3">
        <div className="pointer-events-auto flex items-center gap-2">
          <RoundButton label="Pause" onClick={() => setPaused(true)} size={44}>
            <IconPause size={22} />
          </RoundButton>
          {net && <Chip>LAN · {room.code}{net === 'guest' && room.ping ? ` · ${room.ping}MS` : ''}</Chip>}
          {p.roundLabel && <Chip tone="gold">{p.roundLabel}</Chip>}
        </div>

        {hud && (
          <div className="flex min-w-0 flex-col items-center gap-1">
            <div className="flex items-center gap-2">
              <span className="rounded-xl border-[3px] border-ink bg-ink-2 px-2.5 py-0.5 font-display text-lg tabular-nums text-cream shadow-[0_3px_0_#21182E] sm:text-xl">
                {fmtTime(hud.timeLeft)}
              </span>
              <span className="hidden rounded-lg border-[3px] border-ink px-2 py-0.5 font-display text-xs tracking-wide text-ink sm:inline" style={{ background: modeInfo.color }}>
                {modeInfo.name.toUpperCase()} · {mode === 'last-splash' ? 'LAST ONE STANDING' : `FIRST TO ${hud.target}`}
              </span>
            </div>
            {mode === 'duo-dash' ? (
              <div className="flex items-center gap-2 rounded-2xl border-[3px] border-ink bg-ink-2/90 px-2 py-1 shadow-[0_3px_0_#21182E]">
                <IconSun size={26} />
                <span className="stroke-ink font-display text-3xl leading-none text-gold tabular-nums">{hud.teamScore.sun}</span>
                <span className="font-display text-sm text-cream/60">vs</span>
                <span className="stroke-ink font-display text-3xl leading-none text-ocean tabular-nums">{hud.teamScore.surf}</span>
                <IconWave size={26} />
              </div>
            ) : (
              <div className="flex gap-1.5 sm:gap-2">
                {hud.fighters.map((f) => (
                  <div key={f.id} className={`relative transition-opacity duration-200 ${f.eliminated || !f.alive ? 'opacity-45' : ''}`}>
                    <CharacterFrame char={charById(f.id)} size={40} className={f.isPlayer ? 'ring-[3px] ring-gold rounded-[22%]' : ''} />
                    <span className="absolute -bottom-1.5 left-1/2 min-w-6 -translate-x-1/2 rounded-md border-2 border-ink bg-cream px-1 text-center font-display text-xs leading-tight text-ink tabular-nums">
                      {mode === 'last-splash' ? (f.eliminated ? 'OUT' : f.tags) : f.tags}
                    </span>
                    {hud.leaderId === f.id && f.tags > 0 && <IconCrown size={18} className="absolute -right-1.5 -top-2.5 rotate-12" />}
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        <div className="flex w-[88px] justify-end sm:w-[140px]">
          {settings.showFps && hud && <Chip>{hud.fps} FPS</Chip>}
        </div>
      </div>

      {/* ───── Player status (mouse & keyboard) ───── */}
      {hud && me && !touchMode && (
        <div className="pointer-events-none absolute bottom-3 left-3 flex items-end gap-3">
          <Panel className="flex items-center gap-3 !rounded-2xl px-2 py-2">
            <CharacterFrame char={charById(me.id)} size={52} />
            <div className="flex flex-col gap-1">
              <span className="font-display text-xs tracking-wide text-cream/70">HEALTH</span>
              <div className="flex items-center gap-1">
                {Array.from({ length: Math.round(me.maxHp / 25) }).map((_, i) => (
                  <IconHeart key={i} size={22} empty={me.hp <= i * 25} />
                ))}
              </div>
            </div>
          </Panel>
          <div className="mb-1 hidden gap-1.5 sm:flex">
            <KeyHint k="SPACE" label="ROLL" ready={hud.me.rollReady} />
            <KeyHint k="Q" label="LOB" ready={hud.me.lobReady} />
          </div>
        </div>
      )}

      {touchMode && !paused && !done && (
        <TouchControls
          inputRef={inputRef}
          touchRef={touchRef}
          rollReady={hud?.me.rollReady ?? true}
          lobReady={hud?.me.lobReady ?? true}
          hp={hud?.me.hp ?? 100}
          maxHp={hud?.me.maxHp ?? 100}
          size={settings.joystickSize}
          buttonSize={settings.buttonSize}
          opacity={settings.controlOpacity}
          leftHanded={settings.leftHanded}
        />
      )}

      {/* ───── Map title card: ties the arena back to the postcard you picked ───── */}
      <AnimatePresence>
        {hud && hud.count > 0 && (
          <motion.div
            key="map-card"
            initial={{ opacity: 0, y: 16 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: 16 }}
            transition={{ duration: 0.24, ease: EASE }}
            className="pointer-events-none absolute bottom-[14%] left-1/2 z-20 flex -translate-x-1/2 items-center gap-3 rounded-2xl border-[3px] border-ink p-1.5 pr-4"
            style={{ background: mapById(mapId).frame.main, boxShadow: `inset 0 0 0 3px ${mapById(mapId).frame.trim}, 0 5px 0 #21182E` }}
          >
            <img src={mapById(mapId).art} alt="" className="h-12 w-16 rounded-xl border-2 border-ink object-cover sm:h-14 sm:w-20" />
            <span className="whitespace-nowrap">
              <span className="stroke-ink block font-display text-lg italic leading-none text-white sm:text-2xl">{mapById(mapId).name.toUpperCase()}</span>
              <span className="stroke-ink block font-display text-[11px] tracking-wide text-cream sm:text-xs">{mapById(mapId).landmarks.join(' · ')}</span>
            </span>
          </motion.div>
        )}
      </AnimatePresence>

      {/* ───── Centre announcements ───── */}
      <AnimatePresence>
        {hud && hud.count > 0 && (
          <Announce key={`c${hud.count}`} text={String(hud.count)} color="#FFF1D6" />
        )}
        {hud && hud.go && <Announce key="go" text="SPLAT!" color="#FFB800" />}
        {hud && hud.phase === 'over' && hud.winnerLabel && (
          <Announce key="win" text={hud.winnerLabel} color={hud.playerWon ? '#FFB800' : '#FF529C'} sub={hud.playerWon ? 'SPLAT-TACULAR!' : 'SO CLOSE!'} />
        )}
        {hud && hud.phase === 'play' && !hud.me.alive && (
          <motion.div
            key="out"
            initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0 }}
            transition={{ duration: 0.2, ease: EASE }}
            className="pointer-events-none absolute inset-x-0 bottom-[28%] flex flex-col items-center"
          >
            <span className="stroke-ink font-display text-4xl italic text-pink">SPLATTED!</span>
            <span className="stroke-ink font-display text-lg text-cream">
              {hud.me.eliminated ? 'Spectating the last splatters…' : `Back in ${Math.max(1, Math.ceil(hud.me.respawnIn))}`}
            </span>
          </motion.div>
        )}
      </AnimatePresence>

      {/* ───── Pause ───── */}
      <AnimatePresence>
        {paused && (
          <motion.div
            className="absolute inset-0 z-30 grid place-items-center bg-ink/75 p-4"
            initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.18 }}
          >
            <motion.div initial={{ scale: 0.96, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} exit={{ scale: 0.96, opacity: 0 }} transition={{ duration: 0.22, ease: EASE }} className="w-full max-w-sm">
              <Panel tone="gold" className="flex flex-col gap-3 p-5">
                <h2 className="stroke-ink text-center font-display text-4xl italic text-gold">PAUSED</h2>
                <p className="text-center text-sm font-extrabold text-cream/85">{net ? 'The match keeps going for everyone else.' : `${modeInfo.name} · ${modeInfo.rule}`}</p>
                <ArcadeButton tone="gold" size="lg" full onClick={() => setPaused(false)}>RESUME</ArcadeButton>
                {net ? (
                  <ArcadeButton tone="red" full onClick={() => { setPaused(false); p.onLeave?.() }}>{net === 'host' ? 'END FOR EVERYONE' : 'LEAVE ROOM'}</ArcadeButton>
                ) : (
                  <div className="grid grid-cols-2 gap-2.5">
                    <ArcadeButton tone="blue" full onClick={restart}>RESTART</ArcadeButton>
                    <ArcadeButton tone="red" full onClick={() => { setPaused(false); p.onLeave?.() }}>LEAVE</ArcadeButton>
                  </div>
                )}
                {!touchMode && <p className="text-center text-xs font-bold text-cream/70">WASD move · Mouse aim · Click spray · Space roll · Q lob</p>}
              </Panel>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>

      {/* The host closed the room mid-match. */}
      {hostGone && (
        <div className="absolute inset-0 z-40 grid place-items-center bg-ink/80 p-4">
          <Panel tone="gold" className="flex w-full max-w-sm flex-col items-center gap-3 p-5 text-center">
            <h2 className="stroke-ink font-display text-3xl italic text-gold">HOST LEFT</h2>
            <p className="text-sm font-extrabold text-cream/85">{room.error || 'The connection to the host dropped.'}</p>
            <ArcadeButton tone="gold" size="lg" full onClick={() => p.onLeave?.()}>BACK TO MENU</ArcadeButton>
          </Panel>
        </div>
      )}

      {/* Played alone (no prototype), the frame offers its own rematch. */}
      {done && (
        <div className="absolute inset-0 z-30 grid place-items-center bg-ink/75 p-4">
          <Panel tone="gold" className="flex w-full max-w-sm flex-col items-center gap-3 p-5">
            <h2 className="stroke-ink text-center font-display text-3xl italic text-gold">{done.winnerLabel}</h2>
            <ArcadeButton tone="gold" size="lg" full onClick={restart}>PLAY AGAIN</ArcadeButton>
          </Panel>
        </div>
      )}
    </div>
  )
}

/* ───── HUD bits ───── */
type Hud = ReturnType<typeof snapshot>

function snapshot(g: Game, fps: number) {
  const me = myFighter(g)
  const leader = [...g.fighters].sort((a, b) => b.tags - a.tags)[0]
  return {
    phase: g.phase,
    count: countdownValue(g),
    go: g.time >= 0 && g.time < 0.8,
    timeLeft: timeLeft(g),
    target: g.target,
    teamScore: { ...g.teamScore },
    leaderId: leader.id,
    winnerLabel: g.winner?.label ?? '',
    playerWon: !!g.winner?.ids.includes(me.id),
    fps,
    fighters: g.fighters.map((f) => ({ id: f.id, isPlayer: f.isPlayer, tags: f.tags, alive: f.alive, eliminated: f.eliminated, hp: f.hp, maxHp: f.maxHp })),
    me: {
      hp: me.hp, maxHp: me.maxHp, alive: me.alive, eliminated: me.eliminated,
      respawnIn: me.respawnAt - g.time,
      rollReady: g.time >= me.rollCdUntil, lobReady: g.time >= me.lobCdUntil,
    },
  }
}

function Announce({ text, color, sub }: { text: string; color: string; sub?: string }) {
  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.96 }}
      animate={{ opacity: 1, scale: 1 }}
      exit={{ opacity: 0, scale: 1.04 }}
      transition={{ duration: 0.22, ease: EASE }}
      className="pointer-events-none absolute inset-0 z-20 flex flex-col items-center justify-center"
    >
      <span className="stroke-ink px-4 text-center font-display text-[64px] italic leading-none sm:text-[110px]" style={{ color, transform: 'skewX(-8deg)' }}>{text}</span>
      {sub && <span className="stroke-ink mt-2 font-display text-2xl text-cream sm:text-3xl">{sub}</span>}
    </motion.div>
  )
}

function Chip({ children, tone }: { children: React.ReactNode; tone?: 'gold' }) {
  return (
    <span className={`whitespace-nowrap rounded-lg border-[3px] border-ink px-2 py-0.5 font-display text-xs tracking-wide shadow-[0_3px_0_#21182E] ${tone === 'gold' ? 'bg-gold text-ink' : 'bg-ink-2 text-cream'}`}>
      {children}
    </span>
  )
}

function KeyHint({ k, label, ready, active }: { k: string; label: string; ready: boolean; active?: boolean }) {
  return (
    <div className={`flex flex-col items-center rounded-xl border-[3px] border-ink px-2 py-1 transition-opacity duration-150 ${ready ? '' : 'opacity-45'}`} style={{ background: active ? '#00BFFF' : '#2E2140', boxShadow: '0 3px 0 #21182E' }}>
      <span className="rounded border-2 border-ink bg-cream px-1 font-display text-[10px] leading-tight text-ink">{k}</span>
      <span className="mt-0.5 font-display text-[11px] tracking-wide text-cream">{label}</span>
    </div>
  )
}

/** A guest hears the host's events from its own side: its own hits, tags and knockouts. */
function guestEvent(g: Game, e: NetEvent) {
  const me = myFighter(g)
  if (e.e === 'splat' || e.e === 'win') return playEvents([e.e])
  if (e.e === 'tag') {
    if (e.id === me.id) { playEvents(['tag']); g.shake = 12 }
    else { playEvents(['ko']); if (e.victim === me.id) g.shake = 12 }
    return
  }
  if (e.id !== me.id) return
  // Rolls were already heard when predicted locally.
  if (e.e === 'roll') return
  if (e.e === 'hurt') g.shake = Math.max(g.shake, 6)
  playEvents([e.e])
}

function playEvents(events: GameEvent[]) {
  let shot = false
  for (const e of events) {
    if (e === 'shoot') { if (!shot) sfx.shoot(); shot = true }
    else if (e === 'splat' || e === 'ko' || e === 'hurt') sfx.splat()
    else if (e === 'lob') sfx.lob()
    else if (e === 'roll') sfx.roll()
    else if (e === 'refill') sfx.refill()
    else if (e === 'tag') sfx.tag()
    else if (e === 'win') sfx.win()
  }
}

const fmtTime = (s: number) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`
const clamp = (v: number, a: number, b: number) => (a > b ? (a + b) / 2 : Math.max(a, Math.min(b, v)))

export const args = {
  charId: 'mango',
  mapId: 'seaside-market',
  mode: 'tag-rush',
  difficulty: 'standard',
  session: 'solo',
  roundLabel: '',
  state: 'playing',
}

export const argTypes = {
  charId: { control: 'select', options: ['mango', 'tiki', 'miso', 'ube'] },
  mapId: { control: 'select', options: ['seaside-market', 'barangay-plaza', 'bamboo-forest', 'volcanic-island', 'midnight-fiesta', 'pirate-harbor', 'crystal-cavern', 'rice-terrace', 'coconut-beach', 'water-park'] },
  mode: { control: 'select', options: ['tag-rush', 'last-splash', 'duo-dash', 'one-pop'] },
  difficulty: { control: 'radio', options: ['chill', 'standard', 'challenge'] },
  state: { control: 'radio', options: ['playing', 'paused'] },
}
