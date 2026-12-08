// Lightweight synthesized audio (no audio files needed). Respects the saved volume settings.
import { getSettings } from './settings'

let ctx: AudioContext | null = null
let musicTimer: number | null = null
let step = 0

function ac() {
  if (typeof window === 'undefined') return null
  if (!ctx) {
    const C = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext
    if (!C) return null
    ctx = new C()
  }
  if (ctx.state === 'suspended') ctx.resume()
  return ctx
}

function vol(kind: 'sfx' | 'music') {
  const s = getSettings()
  if (s.muted) return 0
  return s.master * (kind === 'sfx' ? s.sfx : s.music)
}

function tone(freq: number, dur: number, type: OscillatorType, gain: number, kind: 'sfx' | 'music' = 'sfx', slideTo?: number) {
  const c = ac()
  const v = vol(kind) * gain
  if (!c || v <= 0.001) return
  const o = c.createOscillator()
  const g = c.createGain()
  o.type = type
  o.frequency.setValueAtTime(freq, c.currentTime)
  if (slideTo) o.frequency.exponentialRampToValueAtTime(slideTo, c.currentTime + dur)
  g.gain.setValueAtTime(v, c.currentTime)
  g.gain.exponentialRampToValueAtTime(0.0001, c.currentTime + dur)
  o.connect(g).connect(c.destination)
  o.start()
  o.stop(c.currentTime + dur + 0.02)
}

export const sfx = {
  click: () => tone(660, 0.08, 'triangle', 0.25, 'sfx', 880),
  confirm: () => { tone(523, 0.1, 'triangle', 0.25); setTimeout(() => tone(784, 0.14, 'triangle', 0.25), 70) },
  shoot: () => tone(420, 0.07, 'square', 0.05, 'sfx', 220),
  splat: () => tone(180, 0.12, 'sawtooth', 0.08, 'sfx', 70),
  lob: () => tone(300, 0.25, 'triangle', 0.15, 'sfx', 700),
  roll: () => tone(200, 0.18, 'triangle', 0.12, 'sfx', 420),
  refill: () => tone(500, 0.3, 'sine', 0.12, 'sfx', 900),
  tag: () => { tone(784, 0.1, 'square', 0.1); setTimeout(() => tone(1047, 0.18, 'square', 0.1), 80) },
  countdown: (go = false) => tone(go ? 988 : 659, go ? 0.3 : 0.12, 'square', 0.12),
  win: () => [523, 659, 784, 1047].forEach((f, i) => setTimeout(() => tone(f, 0.25, 'triangle', 0.25), i * 120)),
}

// A gentle marimba-like island loop.
const SCALE = [392, 440, 523, 587, 659, 784, 880]
const PATTERN = [0, 2, 4, 2, 5, 4, 2, 1, 0, 2, 4, 6, 5, 4, 2, 4]

export function startMusic() {
  if (musicTimer !== null || typeof window === 'undefined') return
  musicTimer = window.setInterval(() => {
    const n = PATTERN[step % PATTERN.length]
    tone(SCALE[n], 0.35, 'sine', 0.16, 'music')
    if (step % 4 === 0) tone(SCALE[n] / 2, 0.5, 'triangle', 0.12, 'music')
    step++
  }, 240)
}

export function stopMusic() {
  if (musicTimer !== null) window.clearInterval(musicTimer)
  musicTimer = null
}

export function unlockAudio() {
  ac()
}
