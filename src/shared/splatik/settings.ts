import { useSyncExternalStore } from 'react'
import type { CharId } from './data'

export type Graphics = 'auto' | 'high' | 'balanced' | 'battery'

export interface Settings {
  nickname: string
  favoriteChar: CharId
  graphics: Graphics
  showFps: boolean
  master: number
  music: number
  sfx: number
  muted: boolean
  joystickSize: number
  buttonSize: number
  controlOpacity: number
  leftHanded: boolean
  reducedMotion: boolean
  readableText: boolean
  highContrast: boolean
  shapeMarkers: boolean
}

export const DEFAULT_SETTINGS: Settings = {
  nickname: 'IslandAce',
  favoriteChar: 'mango',
  graphics: 'auto',
  showFps: false,
  master: 0.8,
  music: 0.5,
  sfx: 0.8,
  muted: false,
  joystickSize: 1,
  buttonSize: 1,
  controlOpacity: 0.85,
  leftHanded: false,
  reducedMotion: false,
  readableText: false,
  highContrast: false,
  shapeMarkers: true,
}

const KEY = 'splatik.settings.v1'
let state: Settings = load()
const listeners = new Set<() => void>()

function load(): Settings {
  try {
    const raw = typeof localStorage !== 'undefined' ? localStorage.getItem(KEY) : null
    return raw ? { ...DEFAULT_SETTINGS, ...JSON.parse(raw) } : { ...DEFAULT_SETTINGS }
  } catch {
    return { ...DEFAULT_SETTINGS }
  }
}

export function getSettings() {
  return state
}

export function updateSettings(patch: Partial<Settings>) {
  state = { ...state, ...patch }
  try {
    localStorage.setItem(KEY, JSON.stringify(state))
  } catch {
    /* storage unavailable: settings last for this session */
  }
  listeners.forEach((l) => l())
}

export function resetSettings() {
  updateSettings({ ...DEFAULT_SETTINGS })
}

function subscribe(l: () => void) {
  listeners.add(l)
  return () => listeners.delete(l)
}

export function useSettings() {
  return useSyncExternalStore(subscribe, getSettings, getSettings)
}

export function prefersReducedMotion(s: Settings = state) {
  if (s.reducedMotion) return true
  if (typeof window === 'undefined' || !window.matchMedia) return false
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches
}
