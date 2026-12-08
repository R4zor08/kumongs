import React, { useRef, useState } from 'react'
import type { Input } from './engine'
import { IconRoll, IconLob, IconHeart } from '../../shared/splatik/icons'

type Props = {
  inputRef: React.MutableRefObject<Input>
  touchRef: React.MutableRefObject<{ move: { x: number; y: number }; aiming: boolean }>
  rollReady: boolean; lobReady: boolean; hp: number; maxHp: number
  size: number; buttonSize: number; opacity: number; leftHanded: boolean
}

/** Twin-stick touch layout: move on one side, aim-and-spray on the other, actions beside it. */
export function TouchControls({ inputRef, touchRef, rollReady, lobReady, hp, maxHp, size, buttonSize, opacity, leftHanded }: Props) {
  const stick = Math.round(128 * size)
  const btn = Math.round(58 * buttonSize)
  return (
    <div className="touch-none-all pointer-events-none absolute inset-0 z-10" style={{ opacity }}>
      {/* Status strip */}
      <div className="absolute left-1/2 top-[86px] flex -translate-x-1/2 items-center gap-2 rounded-xl border-[3px] border-ink bg-ink-2/90 px-2 py-1">
        <div className="flex gap-0.5">
          {Array.from({ length: Math.round(maxHp / 25) }).map((_, i) => <IconHeart key={i} size={16} empty={hp <= i * 25} />)}
        </div>
      </div>

      <div className={`absolute inset-x-0 bottom-0 flex items-end justify-between p-4 ${leftHanded ? 'flex-row-reverse' : ''}`}>
        <Stick
          size={stick}
          tone="#42E0B1"
          onChange={(x, y) => { touchRef.current.move = { x, y } }}
        />
        <div className={`flex items-end gap-3 ${leftHanded ? 'flex-row-reverse' : ''}`}>
          <div className="flex flex-col gap-3">
            <ActionButton size={btn} label="Lob" ready={lobReady} tone="#FF529C" onPress={() => { inputRef.current.lob = true }}><IconLob size={btn * 0.55} /></ActionButton>
            <ActionButton size={btn} label="Roll" ready={rollReady} tone="#42E0B1" onPress={() => { inputRef.current.roll = true }}><IconRoll size={btn * 0.55} /></ActionButton>
          </div>
          <Stick
            size={stick}
            tone="#FFB800"
            label="SPRAY"
            onChange={(x, y, active) => {
              const mag = Math.hypot(x, y)
              touchRef.current.aiming = active && mag > 0.25
              if (touchRef.current.aiming) {
                inputRef.current.aim = Math.atan2(y, x)
                inputRef.current.aimDist = null
              }
              inputRef.current.firing = touchRef.current.aiming
            }}
          />
        </div>
      </div>
    </div>
  )
}

function Stick({ size, tone, label, onChange }: { size: number; tone: string; label?: string; onChange: (x: number, y: number, active: boolean) => void }) {
  const ref = useRef<HTMLDivElement>(null)
  const [knob, setKnob] = useState({ x: 0, y: 0 })
  const id = useRef<number | null>(null)
  const update = (e: React.PointerEvent) => {
    const r = ref.current!.getBoundingClientRect()
    const max = r.width / 2
    let x = e.clientX - (r.left + max)
    let y = e.clientY - (r.top + max)
    const d = Math.hypot(x, y)
    if (d > max) { x = (x / d) * max; y = (y / d) * max }
    setKnob({ x, y })
    onChange(x / max, y / max, true)
  }
  const end = () => { id.current = null; setKnob({ x: 0, y: 0 }); onChange(0, 0, false) }
  return (
    <div
      ref={ref}
      className="pointer-events-auto relative shrink-0 rounded-full border-[3px] border-ink"
      style={{ width: size, height: size, background: 'rgba(46,33,64,.7)', boxShadow: `inset 0 0 0 4px ${tone}55` }}
      onPointerDown={(e) => { id.current = e.pointerId; e.currentTarget.setPointerCapture(e.pointerId); update(e) }}
      onPointerMove={(e) => { if (id.current === e.pointerId) update(e) }}
      onPointerUp={end}
      onPointerCancel={end}
    >
      <div
        className="absolute left-1/2 top-1/2 grid place-items-center rounded-full border-[3px] border-ink"
        style={{ width: size * 0.44, height: size * 0.44, background: tone, boxShadow: 'inset 0 -4px 0 rgba(0,0,0,.25), 0 3px 0 #21182E', transform: `translate(calc(-50% + ${knob.x}px), calc(-50% + ${knob.y}px))` }}
      >
        {label && <span className="font-display text-[10px] tracking-wide text-ink">{label}</span>}
      </div>
    </div>
  )
}

function ActionButton({ size, label, ready, tone, onPress, onRelease, children }: {
  size: number; label: string; ready: boolean; tone: string; onPress: () => void; onRelease?: () => void; children: React.ReactNode
}) {
  return (
    <button
      type="button"
      aria-label={label}
      className={`pointer-events-auto grid place-items-center rounded-full border-[3px] border-ink transition-[transform,opacity] duration-[120ms] ease-out active:translate-y-[3px] ${ready ? '' : 'opacity-50'}`}
      style={{ width: size, height: size, background: tone, boxShadow: 'inset 0 -5px 0 rgba(0,0,0,.25), 0 4px 0 #21182E' }}
      onPointerDown={(e) => { e.preventDefault(); onPress() }}
      onPointerUp={() => onRelease?.()}
      onPointerLeave={() => onRelease?.()}
      onPointerCancel={() => onRelease?.()}
    >
      {children}
    </button>
  )
}
