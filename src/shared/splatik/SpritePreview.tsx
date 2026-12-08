import React, { useEffect, useRef } from 'react'
import type { Character } from './data'
import { getAtlas, drawFrame, ANIM_SPEC } from './spriteAtlas'
import type { AnimName } from './spriteAtlas'
import { useSettings, prefersReducedMotion } from './settings'

/** The loop the preview plays: the same HD frames the arena uses, sequence by sequence. */
const LOOP: { anim: AnimName; secs: number }[] = [
  { anim: 'idle', secs: 1.2 },
  { anim: 'run', secs: 1.4 },
  { anim: 'aim', secs: 0.4 },
  { anim: 'spray', secs: 0.6 },
  { anim: 'roll', secs: 0.5 },
  { anim: 'lob', secs: 0.6 },
  { anim: 'victory', secs: 1.4 },
]

/** The character's in-match sprite on a little patch of ground, cycling its gameplay animations. */
export function SpritePreview({ char, className = '' }: { char: Character; className?: string }) {
  const ref = useRef<HTMLCanvasElement>(null)
  const still = prefersReducedMotion(useSettings())

  useEffect(() => {
    const canvas = ref.current
    if (!canvas) return
    const ctx = canvas.getContext('2d')!
    let raf = 0
    const start = performance.now()
    const total = LOOP.reduce((s, l) => s + l.secs, 0)
    const frame = (now: number) => {
      const w = canvas.clientWidth, h = canvas.clientHeight
      const dpr = Math.min(2, window.devicePixelRatio || 1)
      if (canvas.width !== Math.round(w * dpr)) { canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr) }
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
      ctx.clearRect(0, 0, w, h)
      const atlas = getAtlas(char.id)
      if (atlas) {
        let k = still ? 0 : ((now - start) / 1000) % total
        let step = LOOP[0]
        for (const l of LOOP) { if (k < l.secs) { step = l; break } k -= l.secs }
        const { count } = atlas.anims[step.anim]
        const spec = ANIM_SPEC[step.anim]
        const n = step.anim === 'roll' ? Math.floor((k / step.secs) * count) : Math.floor(k * spec.fps)
        const f = spec.loop ? n % count : Math.min(count - 1, n)
        const s = Math.min(w / (atlas.cellW * 0.85), h / (atlas.ay + 12))
        ctx.translate(w / 2 - 6 * s, h - 8)
        drawFrame(ctx, atlas, step.anim, f, { face: 1, scale: s })
      }
      if (!still || !atlas) raf = requestAnimationFrame(frame)
    }
    raf = requestAnimationFrame(frame)
    return () => cancelAnimationFrame(raf)
  }, [char, still])

  return <canvas ref={ref} className={`block h-full w-full ${className}`} aria-label={`${char.name} in the arena`} role="img" />
}
