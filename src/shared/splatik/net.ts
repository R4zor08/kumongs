// SPLATIK LAN play: a direct peer-to-peer link between devices on the same Wi-Fi or hotspot.
//
// The host opens a room under a short code. Guests reach it by that code; the only thing that
// goes through the internet is the brief handshake that introduces the two devices, after which
// game traffic flows device to device over the local network.
//
// The session lives here, outside any screen, so it survives moving between lobby, match and results.
import { useSyncExternalStore } from 'react'
import { Peer } from 'peerjs'
import type { DataConnection } from 'peerjs'
import { CHARACTERS, parseDifficulty } from './data'
import type { CharId, MapId, ModeId, Difficulty } from './data'

function normalizeRules(rules: RoomRules): RoomRules {
  return { ...rules, difficulty: parseDifficulty(rules.difficulty) }
}

export const MAX_PLAYERS = 4
const PREFIX = 'splatik-lan-'
const CODE_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
const JOIN_TIMEOUT = 12000

export type Role = 'host' | 'guest'
export type NetStatus = 'idle' | 'opening' | 'open' | 'connecting' | 'connected' | 'error' | 'closed'

export interface RoomPlayer { peer: string; name: string; charId: CharId }
export interface RoomRules { mapId: MapId; mode: ModeId; difficulty: Difficulty; botsFill: boolean }
export interface MatchStart extends RoomRules { id: number; roster: RoomPlayer[] }

export interface RoomState {
  role: Role | null
  code: string
  status: NetStatus
  error: string
  /** Host first, then guests in the order they joined. */
  players: RoomPlayer[]
  rules: RoomRules
  /** This device's peer id: 'host' on the host. */
  me: string
  /** The match the host last started; guests follow it into gameplay. */
  match: MatchStart | null
  /** Bumped when the host sends everyone back to the lobby. */
  lobbyAt: number
  /** Round-trip time to the host, in ms (guests only). */
  ping: number
}

/** Messages between host and guests. Game traffic is opaque here; Gameplay defines it. */
export type NetMsg =
  | { t: 'hello'; name: string; charId: CharId }
  | { t: 'pick'; charId: CharId }
  | { t: 'room'; players: RoomPlayer[]; rules: RoomRules }
  | { t: 'start'; match: MatchStart }
  | { t: 'lobby' }
  | { t: 'kick'; reason: string }
  | { t: 'ping'; at: number }
  | { t: 'pong'; at: number }
  | { t: 'game'; d: unknown }

const INITIAL: RoomState = {
  role: null, code: '', status: 'idle', error: '', players: [],
  rules: { mapId: 'seaside-market', mode: 'tag-rush', difficulty: 'normal', botsFill: true },
  me: '', match: null, lobbyAt: 0, ping: 0,
}

let state: RoomState = INITIAL
const listeners = new Set<() => void>()
const gameHandlers = new Set<(d: unknown, from: string) => void>()
let peer: Peer | null = null
let hostConn: DataConnection | null = null
const guests = new Map<string, DataConnection>()
let matchSeq = 0
let pingTimer = 0

function set(patch: Partial<RoomState>) {
  state = { ...state, ...patch }
  listeners.forEach((l) => l())
}

export const getRoom = () => state
export function useRoom() {
  return useSyncExternalStore(subscribe, getRoom, getRoom)
}
function subscribe(l: () => void) {
  listeners.add(l)
  return () => { listeners.delete(l) }
}

export function makeCode() {
  let s = ''
  for (let i = 0; i < 5; i++) s += CODE_CHARS[Math.floor(Math.random() * CODE_CHARS.length)]
  return s
}

/** A link that opens SPLATIK straight on Join with the code filled in. */
export function joinUrl(code: string) {
  if (typeof location === 'undefined') return code
  return `${location.origin}${location.pathname}?join=${code}`
}

/** A code passed in the page address by a scanned QR, if any. */
export function codeFromUrl(): string {
  if (typeof location === 'undefined') return ''
  const c = new URLSearchParams(location.search).get('join') ?? ''
  return c.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 5)
}

/* ───────────── Host ───────────── */

/** Opens a room. Re-opening while already hosting keeps the same room. */
export function hostRoom(me: { name: string; charId: CharId }, rules: RoomRules) {
  if (state.role === 'host' && peer && !peer.destroyed) {
    updateHost(me, rules)
    return
  }
  leaveRoom()
  set({ ...INITIAL, role: 'host', me: 'host', status: 'opening', rules, players: [{ peer: 'host', ...me }] })
  openHostPeer(makeCode(), 0)
}

function openHostPeer(code: string, attempt: number) {
  const p = new Peer(PREFIX + code, { debug: 0 })
  peer = p
  set({ code })
  p.on('open', () => set({ status: 'open', error: '' }))
  p.on('connection', (conn) => acceptGuest(conn))
  p.on('error', (err: { type?: string }) => {
    if (err.type === 'unavailable-id' && attempt < 4) { p.destroy(); openHostPeer(makeCode(), attempt + 1); return }
    if (err.type === 'peer-unavailable') return
    set({ status: 'error', error: describe(err.type) })
  })
  p.on('disconnected', () => { if (!p.destroyed) p.reconnect() })
}

/** The host's own name, character or rules changed: tell everyone. */
export function updateHost(me: Partial<{ name: string; charId: CharId }>, rules?: Partial<RoomRules>) {
  if (state.role !== 'host') return
  let players = state.players.map((pl) => (pl.peer === 'host' ? { ...pl, ...me } : pl))
  // A guest holding the character the host just took moves to a free one.
  if (me.charId) players = players.map((pl) => (pl.peer !== 'host' && pl.charId === me.charId ? { ...pl, charId: freeChar(players, pl.charId, pl.peer) } : pl))
  set({ players, rules: { ...state.rules, ...rules } })
  broadcastRoom()
}

function acceptGuest(conn: DataConnection) {
  conn.on('open', () => {
    if (state.players.length >= MAX_PLAYERS) { conn.send({ t: 'kick', reason: 'That room is full (4 players).' } satisfies NetMsg); setTimeout(() => conn.close(), 400); return }
    guests.set(conn.peer, conn)
  })
  conn.on('data', (raw) => {
    const msg = raw as NetMsg
    if (msg.t === 'hello') {
      if (state.players.some((pl) => pl.peer === conn.peer)) return
      const players = [...state.players]
      players.push({ peer: conn.peer, name: clean(msg.name), charId: freeChar(players, msg.charId, conn.peer) })
      set({ players })
      broadcastRoom()
      if (state.match && state.status === 'open') conn.send({ t: 'kick', reason: 'A match is under way. Join again once it finishes.' } satisfies NetMsg)
    } else if (msg.t === 'pick') {
      const players = state.players.map((pl) => (pl.peer === conn.peer ? { ...pl, charId: freeChar(state.players, msg.charId, conn.peer) } : pl))
      set({ players })
      broadcastRoom()
    } else if (msg.t === 'ping') {
      conn.send({ t: 'pong', at: msg.at } satisfies NetMsg)
    } else if (msg.t === 'game') {
      gameHandlers.forEach((h) => h(msg.d, conn.peer))
    }
  })
  const drop = () => {
    guests.delete(conn.peer)
    if (!state.players.some((pl) => pl.peer === conn.peer)) return
    set({ players: state.players.filter((pl) => pl.peer !== conn.peer) })
    broadcastRoom()
  }
  conn.on('close', drop)
  conn.on('error', drop)
}

function broadcastRoom() {
  send({ t: 'room', players: state.players, rules: state.rules })
}

/** Host only: starts a match for everyone in the room. */
export function startMatch(): MatchStart | null {
  if (state.role !== 'host') return null
  const match: MatchStart = { id: ++matchSeq, roster: state.players, ...state.rules }
  set({ match })
  send({ t: 'start', match })
  return match
}

/** Host only: brings everyone back to the lobby after a match. */
export function backToLobby() {
  if (state.role !== 'host') return
  set({ match: null, lobbyAt: Date.now() })
  send({ t: 'lobby' })
}

/* ───────────── Guest ───────────── */

export function joinRoom(code: string, me: { name: string; charId: CharId }) {
  leaveRoom()
  set({ ...INITIAL, role: 'guest', code, status: 'connecting' })
  const p = new Peer({ debug: 0 })
  peer = p
  const timer = window.setTimeout(() => {
    if (state.status === 'connecting') { set({ status: 'error', error: `Room ${code} isn't answering. Check you're on the same Wi-Fi or hotspot as the host, and that the code is right.` }); p.destroy() }
  }, JOIN_TIMEOUT)
  p.on('open', (id) => {
    set({ me: id })
    const conn = p.connect(PREFIX + code, { serialization: 'json', reliable: true })
    hostConn = conn
    conn.on('open', () => {
      window.clearTimeout(timer)
      set({ status: 'connected', error: '' })
      conn.send({ t: 'hello', name: clean(me.name), charId: me.charId } satisfies NetMsg)
      pingTimer = window.setInterval(() => conn.open && conn.send({ t: 'ping', at: performance.now() } satisfies NetMsg), 2000)
    })
    conn.on('data', (raw) => {
      const msg = raw as NetMsg
      if (msg.t === 'room') set({ players: msg.players, rules: normalizeRules(msg.rules) })
      else if (msg.t === 'start') set({ match: { ...msg.match, ...normalizeRules(msg.match) } })
      else if (msg.t === 'lobby') set({ match: null, lobbyAt: Date.now() })
      else if (msg.t === 'kick') { set({ status: 'error', error: msg.reason }); p.destroy() }
      else if (msg.t === 'pong') set({ ping: Math.round(performance.now() - msg.at) })
      else if (msg.t === 'game') gameHandlers.forEach((h) => h(msg.d, 'host'))
    })
    conn.on('close', () => { if (state.role === 'guest' && state.status === 'connected') set({ status: 'closed', error: 'The host closed the room.' }) })
  })
  p.on('error', (err: { type?: string }) => {
    window.clearTimeout(timer)
    set({ status: 'error', error: err.type === 'peer-unavailable' ? `No room called ${code} on this network. Check the code on the host's screen.` : describe(err.type) })
  })
}

/** Guest only: swap character in the lobby. */
export function pickChar(charId: CharId) {
  if (state.role === 'guest') hostConn?.open && hostConn.send({ t: 'pick', charId } satisfies NetMsg)
  else updateHost({ charId })
}

/* ───────────── Both ───────────── */

/** Game traffic: guests send to the host, the host sends to every guest (or one, by peer id). */
export function sendGame(d: unknown, to?: string) {
  const msg: NetMsg = { t: 'game', d }
  if (state.role === 'guest') { if (hostConn?.open) hostConn.send(msg) }
  else if (to) { const c = guests.get(to); if (c?.open) c.send(msg) }
  else send(msg)
}

export function onGame(h: (d: unknown, from: string) => void) {
  gameHandlers.add(h)
  return () => { gameHandlers.delete(h) }
}

export function leaveRoom() {
  window.clearInterval(pingTimer)
  for (const c of guests.values()) c.close()
  guests.clear()
  hostConn?.close()
  hostConn = null
  peer?.destroy()
  peer = null
  if (state.role) set({ ...INITIAL })
}

function send(msg: NetMsg) {
  for (const c of guests.values()) if (c.open) c.send(msg)
}

function freeChar(players: RoomPlayer[], want: CharId, self: string): CharId {
  const taken = new Set(players.filter((pl) => pl.peer !== self).map((pl) => pl.charId))
  if (!taken.has(want)) return want
  return CHARACTERS.find((c) => !taken.has(c.id))?.id ?? want
}

const clean = (n: string) => (n || 'Splatter').slice(0, 14)

function describe(type?: string) {
  if (type === 'network' || type === 'server-error' || type === 'socket-error' || type === 'socket-closed')
    return 'Couldn\u2019t reach the matchmaking handshake. Devices need internet for a moment to find each other \u2014 a phone hotspot with mobile data works.'
  if (type === 'browser-incompatible' || type === 'webrtc') return 'This browser can\u2019t make direct connections. Try Chrome, Safari or Edge.'
  return 'Something went wrong opening the connection. Try again.'
}
