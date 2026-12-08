import React, { useEffect, useState } from 'react'

import MainMenu from '../vrFyfaY7w3dXdfSpUtLwh7.frame'
import ChooseHowToPlay from '../oBCpPZqTAvg5aNxvQiJ6qn.frame'
import MatchSetup from '../u5AAR8gewULcHi14kTX15P.frame'
import CharacterSelect from '../v6xEixRnbyGHAvzaqczZyZ.frame'
import MapSelect from '../gLBBZH6NcKunao4NcM6WBC.frame'
import Gameplay from '../gRU3roHWgVfMrcrvkhRAxb.frame'
import Results from '../s5rF3wfuysqAed5SWYrAdb.frame'
import MultiplayerLobby from '../x18LzbrhjGRaH94ZY6FYQ7.frame'
import JoinRoom from '../i5t7uJCTg9JEsfdZXr8raK.frame'
import SplatikCup from '../pPJz9M5ySXrdYx7ADtbsqo.frame'
import Settings from '../qHJgEpaKpYcC8mpJDMCB3S.frame'

import type { CharId, MapId, ModeId, Difficulty, Competition, MatchResult } from '../shared/splatik/data'
import { getSettings, updateSettings } from '../shared/splatik/settings'

import { startMusic, unlockAudio } from '../shared/splatik/audio'
import { useRoom, hostRoom, updateHost, startMatch, backToLobby, leaveRoom, pickChar, codeFromUrl } from '../shared/splatik/net'
import { loadAtlas } from '../shared/splatik/spriteAtlas'
import { CHARACTERS } from '../shared/splatik/data'

const MENU = 'vrFyfaY7w3dXdfSpUtLwh7'
const MODE = 'oBCpPZqTAvg5aNxvQiJ6qn'
const SETUP = 'u5AAR8gewULcHi14kTX15P'
const CHARS = 'v6xEixRnbyGHAvzaqczZyZ'
const MAPS = 'gLBBZH6NcKunao4NcM6WBC'
const GAME = 'gRU3roHWgVfMrcrvkhRAxb'
const RESULTS = 's5rF3wfuysqAed5SWYrAdb'
const LOBBY = 'x18LzbrhjGRaH94ZY6FYQ7'
const JOIN = 'i5t7uJCTg9JEsfdZXr8raK'
const CUP = 'pPJz9M5ySXrdYx7ADtbsqo'
const SETTINGS = 'qHJgEpaKpYcC8mpJDMCB3S'

/** Landscape-first: designed at 1280 × 720 and reflows to phones. */
export const viewport = { width: 1280, height: 720 }

export const folders = [
  { id: 'menus', name: 'Menus', frames: [MENU, MODE, SETTINGS] },
  { id: 'setup', name: 'Match setup', frames: [SETUP, CHARS, MAPS] },
  { id: 'match', name: 'Match', frames: [GAME, RESULTS, CUP] },
  { id: 'multiplayer', name: 'Multiplayer', frames: [LOBBY, JOIN] },
]

type Props = { start?: string }
type Context = 'solo' | 'host' | 'guest'
export type CupRound = { winners: CharId[]; label: string; mapId: MapId; mode: ModeId }

export default function Splatik({ start }: Props) {
  // A scanned room QR opens the game straight onto Join with its code filled in.
  const [qrCode] = useState(() => (start ? '' : codeFromUrl()))
  const [screen, setScreen] = useState(() => start ?? (qrCode ? JOIN : MENU))
  const [charId, setCharId] = useState<CharId>(() => getSettings().favoriteChar)
  const [mapId, setMapId] = useState<MapId>('seaside-market')
  const [mode, setMode] = useState<ModeId>('tag-rush')
  const [difficulty, setDifficulty] = useState<Difficulty>('standard')
  const [competition, setCompetition] = useState<Competition>('single')
  const [context, setContext] = useState<Context>('solo')
  const [returnTo, setReturnTo] = useState(MENU)
  const [matchKey, setMatchKey] = useState(0)
  const [result, setResult] = useState<MatchResult | null>(null)
  const [cup, setCup] = useState<CupRound[]>([])
  const room = useRoom()
  const lan = room.role === 'host' && context === 'host' ? 'host' : room.role === 'guest' ? 'guest' : null

  useEffect(() => {
    const kick = () => { unlockAudio(); startMusic() }
    window.addEventListener('pointerdown', kick, { once: true })
    window.addEventListener('keydown', kick, { once: true })
    return () => { window.removeEventListener('pointerdown', kick); window.removeEventListener('keydown', kick) }
  }, [])

  // Warm sprite atlases on the menu so fighters are ready (or nearly ready) when a match starts.
  useEffect(() => {
    for (const c of CHARACTERS) loadAtlas(c.id).catch(() => {})
  }, [])

  // The host's rules follow whatever is picked in setup.
  useEffect(() => { if (room.role === 'host') updateHost({}, { mapId, mode, difficulty }) }, [room.role, mapId, mode, difficulty])
  // Guests follow the host: into each match it starts, and back to the lobby after.
  useEffect(() => { if (room.role === 'guest' && room.match) { setContext('guest'); setResult(null); setMatchKey((k) => k + 1); setScreen(GAME) } }, [room.match?.id])
  useEffect(() => { if (room.role === 'guest' && room.lobbyAt && (screen === GAME || screen === RESULTS)) setScreen(LOBBY) }, [room.lobbyAt])
  // A guest who loses the room while waiting goes back to Join, which says why.
  useEffect(() => { if (room.role === 'guest' && (room.status === 'error' || room.status === 'closed') && screen === LOBBY) setScreen(JOIN) }, [room.status])

  const go = (to: string, back?: string) => { if (back) setReturnTo(back); setScreen(to) }
  const play = () => { setMatchKey((k) => k + 1); setScreen(GAME) }
  const cupChampion = championOf(cup)

  const selectChar = (id: CharId) => { setCharId(id); updateSettings({ favoriteChar: id }); if (room.role) pickChar(id) }
  const openRoom = () => {
    setContext('host')
    hostRoom({ name: getSettings().nickname, charId }, { mapId, mode, difficulty, botsFill: room.rules.botsFill })
    go(LOBBY, SETUP)
  }
  const leaveLan = () => { leaveRoom(); setContext('solo'); setScreen(MENU) }
  const startLan = () => {
    // Outside a live room (a lobby opened on its own) the match plays against bots.
    if (!startMatch()) setContext('solo')
    setResult(null)
    play()
  }

  if (screen === MODE)
    return (
      <ChooseHowToPlay
        charId={charId}
        mode={mode}
        mapId={mapId}
        onBack={() => setScreen(MENU)}
        onQuickStart={() => { setContext('solo'); setCompetition('single'); play() }}
        onSetup={() => { setContext('solo'); setScreen(SETUP) }}
        onHost={() => { setContext('host'); setCompetition('single'); setScreen(SETUP) }}
        onJoin={() => setScreen(JOIN)}
      />
    )

  if (screen === SETUP)
    return (
      <MatchSetup
        context={context}
        competition={competition}
        mode={mode}
        difficulty={difficulty}
        mapId={mapId}
        charId={charId}
        onCompetition={setCompetition}
        onMode={setMode}
        onDifficulty={setDifficulty}
        onBack={() => setScreen(context === 'host' && returnTo === LOBBY ? LOBBY : MODE)}
        onChangeMap={() => go(MAPS, SETUP)}
        onChangeCharacter={() => go(CHARS, SETUP)}
        onStart={() => {
          if (context === 'host') return openRoom()
          if (competition === 'cup') { if (cupChampion) setCup([]); return setScreen(CUP) }
          play()
        }}
      />
    )

  if (screen === CHARS)
    return <CharacterSelect charId={charId} onBack={() => setScreen(returnTo)} onConfirm={(id: CharId) => { selectChar(id); setScreen(returnTo) }} />

  if (screen === MAPS)
    return <MapSelect mapId={mapId} onBack={() => setScreen(returnTo)} onConfirm={(id: MapId) => { setMapId(id); setScreen(returnTo) }} />

  if (screen === GAME)
    return (
      <Gameplay
        key={matchKey}
        charId={charId}
        mapId={mapId}
        mode={mode}
        difficulty={difficulty}
        session={lan ?? 'solo'}
        roundLabel={competition === 'cup' ? `CUP ROUND ${cup.length + 1}` : ''}
        onFinish={(r: MatchResult) => {
          setResult(r)
          if (competition === 'cup') setCup((c) => [...c, { winners: r.winnerIds, label: r.winnerLabel, mapId: r.mapId, mode: r.mode }])
          setScreen(RESULTS)
        }}
        onLeave={() => {
          if (lan === 'host') { backToLobby(); return setScreen(LOBBY) }
          if (lan === 'guest') return leaveLan()
          setScreen(MENU)
        }}
      />
    )

  if (screen === RESULTS)
    return (
      <Results
        result={result ?? undefined}
        inCup={competition === 'cup'}
        hasLobby={!!lan}
        onRematch={lan === 'host' ? startLan : lan === 'guest' ? () => setScreen(LOBBY) : play}
        onLobby={() => {
          if (lan === 'host') { backToLobby(); return setScreen(LOBBY) }
          setScreen(lan === 'guest' ? LOBBY : SETUP)
        }}
        onMenu={() => (lan ? leaveLan() : setScreen(MENU))}
        onCup={() => setScreen(CUP)}
      />
    )

  if (screen === LOBBY)
    return (
      <MultiplayerLobby
        charId={charId}
        mapId={mapId}
        mode={mode}
        difficulty={difficulty}
        onSetup={() => { setContext('host'); go(SETUP, LOBBY) }}
        onChangeCharacter={() => go(CHARS, LOBBY)}
        onStart={() => { setContext('host'); setCompetition('single'); startLan() }}
        onLeave={leaveLan}
      />
    )

  if (screen === JOIN)
    return (
      <JoinRoom
        code={qrCode}
        autoJoin={!!qrCode}
        onBack={() => setScreen(MODE)}
        onJoined={() => { setContext('guest'); setScreen(LOBBY) }}
        onHost={() => { setContext('host'); setCompetition('single'); setScreen(SETUP) }}
      />
    )

  if (screen === CUP)
    return (
      <SplatikCup
        charId={charId}
        mapId={mapId}
        mode={mode}
        difficulty={difficulty}
        rounds={cup}
        onPlayRound={() => { setCompetition('cup'); setContext('solo'); play() }}
        onSetup={() => { setCompetition('cup'); setContext('solo'); setScreen(SETUP) }}
        onNewCup={() => setCup([])}
        onMenu={() => setScreen(MENU)}
      />
    )

  if (screen === SETTINGS) return <Settings onBack={() => setScreen(returnTo)} />

  return (
    <MainMenu
      charId={charId}
      onPlay={() => setScreen(MODE)}
      onNav={(to) => {
        if (to === 'characters') go(CHARS, MENU)
        if (to === 'maps') go(MAPS, MENU)
        if (to === 'multiplayer') setScreen(MODE)
        if (to === 'cup') { setCompetition('cup'); setContext('solo'); setScreen(CUP) }
        if (to === 'settings') go(SETTINGS, MENU)
      }}
    />
  )
}

function championOf(rounds: CupRound[]): CharId | null {
  const wins: Record<string, number> = {}
  for (const r of rounds) for (const w of r.winners) { wins[w] = (wins[w] ?? 0) + 1; if (wins[w] >= 2) return w }
  return null
}
