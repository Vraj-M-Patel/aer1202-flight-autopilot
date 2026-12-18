import { useEffect, useMemo, useRef, useState } from 'react'
import type { CSSProperties } from 'react'
import type { MissionData, MissionSample } from '../data/missionTypes'
import { missionPhase } from '../lib/missionPhase'
import { IconPause, IconPlay } from './icons'

type Props = {
  data: MissionData
  sample: MissionSample
  t: number
  duration: number
  playing: boolean
  onSeek: (t: number) => void
  onToggle: () => void
}

function fmt(n: number, digits = 1): string {
  return n.toFixed(digits)
}

export function MissionScrubber({
  data,
  sample,
  t,
  duration,
  playing,
  onSeek,
  onToggle,
}: Props) {
  const phase = missionPhase(sample)
  const progress = duration > 0 ? (t / duration) * 100 : 0
  const rangeStyle = { '--progress': `${progress}%` } as CSSProperties
  const segmentCount = Math.max(data.waypoints.length - 1, 1)
  const readouts = useMemo(
    () =>
      [
        { id: 'y', label: 'Cross-track y', value: `${fmt(sample.y, 2)} m` },
        { id: 'h', label: 'Altitude', value: `${fmt(sample.h, 1)} m` },
        { id: 'phi', label: 'Bank φ', value: `${fmt((sample.phi * 180) / Math.PI, 1)}°` },
        { id: 'k', label: 'Segment', value: `${sample.k} / ${segmentCount}` },
        { id: 'dist', label: 'Distance', value: `${fmt(sample.dist, 0)} m` },
      ] as const,
    [sample.y, sample.h, sample.phi, sample.k, sample.dist, segmentCount],
  )
  const seen = useRef<Record<string, string> | null>(null)
  const [pulse, setPulse] = useState<Record<string, { gen: number; on: boolean }>>({})
  const timers = useRef<Record<string, number>>({})

  useEffect(() => {
    const current = Object.fromEntries(readouts.map((r) => [r.id, r.value]))
    if (seen.current === null) {
      seen.current = current
      return
    }
    const prevSeen = seen.current
    const starting: { id: string; gen: number }[] = []
    for (const r of readouts) {
      if (prevSeen[r.id] === r.value || pulse[r.id]?.on || timers.current[r.id] != null) continue
      const gen = (pulse[r.id]?.gen ?? 0) + 1
      starting.push({ id: r.id, gen })
      timers.current[r.id] = window.setTimeout(() => {
        delete timers.current[r.id]
        setPulse((prev) => {
          const cur = prev[r.id]
          if (!cur?.on) return prev
          return { ...prev, [r.id]: { ...cur, on: false } }
        })
      }, 280)
    }
    seen.current = current
    if (starting.length === 0) return
    setPulse((prev) => {
      const next = { ...prev }
      let changed = false
      for (const item of starting) {
        if (prev[item.id]?.on) continue
        next[item.id] = { gen: item.gen, on: true }
        changed = true
      }
      return changed ? next : prev
    })
  }, [readouts, pulse])

  useEffect(() => {
    const bag = timers.current
    return () => {
      for (const id of Object.keys(bag)) {
        window.clearTimeout(bag[id])
        delete bag[id]
      }
    }
  }, [])

  return (
    <div className="scrubber">
      <div className="phase-caption" aria-live="polite">
        <span className="phase-kicker">Phase</span>
        <strong key={phase}>{phase}</strong>
      </div>
      <div className="scrubber-controls">
        <button type="button" className="btn btn-amber" onClick={onToggle}>
          {playing ? <IconPause /> : <IconPlay />}
          {playing ? 'Pause' : 'Play mission'}
        </button>
        <input
          type="range"
          min={0}
          max={duration || 1}
          step={0.1}
          value={t}
          style={rangeStyle}
          aria-label="Mission time"
          onChange={(e) => onSeek(Number(e.target.value))}
        />
        <span className="time-chip mono">
          {fmt(t, 1)} / {fmt(duration, 1)} s · {fmt(progress, 0)}%
        </span>
      </div>
      <div className="readouts">
        {readouts.map((r) => (
          <div key={r.id} className={`readout${pulse[r.id]?.on ? ' readout--pulse' : ''}`}>
            <span>{r.label}</span>
            <strong key={pulse[r.id]?.gen ?? 0}>{r.value}</strong>
          </div>
        ))}
      </div>
    </div>
  )
}
