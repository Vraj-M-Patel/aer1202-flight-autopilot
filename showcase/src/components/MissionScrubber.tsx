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

  return (
    <div className="scrubber" id="mission">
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
        <div className="readout">
          <span>Cross-track y</span>
          <strong>{fmt(sample.y, 2)} m</strong>
        </div>
        <div className="readout">
          <span>Altitude</span>
          <strong>{fmt(sample.h, 1)} m</strong>
        </div>
        <div className="readout">
          <span>Bank φ</span>
          <strong>{fmt((sample.phi * 180) / Math.PI, 1)}°</strong>
        </div>
        <div className="readout">
          <span>Segment</span>
          <strong>
            {sample.k} / {Math.max(data.waypoints.length - 1, 1)}
          </strong>
        </div>
        <div className="readout">
          <span>Distance</span>
          <strong>{fmt(sample.dist, 0)} m</strong>
        </div>
      </div>
    </div>
  )
}
