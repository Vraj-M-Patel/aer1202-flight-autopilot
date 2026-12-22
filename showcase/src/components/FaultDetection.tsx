// showcase/src/components/FaultDetection.tsx
import { useEffect, useRef, useState } from 'react'
import type { CSSProperties } from 'react'
import type { DetectionData } from '../data/detectionTypes'
import { LINKS } from '../data/links'
import { endIndexAtTime } from '../lib/detectionReveal'
import { IconPause, IconPlay } from './icons'

// ── SVG constants — matches RudderHunting / AltitudePanel ─────────────────────
const W = 640
const H = 220
const PX = 48 // left pad — y-axis labels
const PY = 20 // top pad
const PR = 20 // right pad
const PB = 42 // bottom pad — room for tick values + unit label (avoid overlap)
const PLOT_W = W - PX - PR // 572
const PLOT_H = H - PY - PB

// Compact flag strip
const W_F = 640
const H_F = 80
const PX_F = 48
const PY_F = 10
const PR_F = 20
const PB_F = 24
const PLOT_H_F = H_F - PY_F - PB_F // 46

// Animation wall-clock duration (ms) for the reveal wipe
const ANIM_MS = 2500

// ── Colour tokens (match RudderHunting inline palette) ────────────────────────
const C_GRID = '#243042'
const C_AXIS = '#3a4d63'
const C_LABEL = '#7d8fa3'
const C_RESIDUAL = '#6f97b3' // --sea
const C_THRESHOLD = '#e0a045' // --signal (amber)
const C_ONSET = '#4a9b72' // --ok (green)
const C_DECLARE = '#4a9b72' // --ok, matches Figure 46 detection marker
const C_FLAG = '#6f97b3' // --sea

type Props = { data: DetectionData }

function fmtSec(n: number): string {
  return `${Number.isInteger(n) ? n : n.toFixed(2)} s`
}

export function FaultDetection({ data }: Props) {
  const { meta, t, residual_deg, fault_flag } = data

  // null = idle or finished, show full series; number = reveal up to that time
  const [tReveal, setTReveal] = useState<number | null>(null)
  const [playing, setPlaying] = useState(false)

  const rafRef = useRef<number | null>(null)
  const startMsRef = useRef<number | null>(null)
  const playFromRef = useRef(0)

  const tStart = t.length > 0 ? t[0] : 0
  const tFull = t.length > 0 ? t[t.length - 1] : 0
  // Match MATLAB Q3(c) xlim: zoom around onset/declare so a 0–90 s export stays readable
  const tMin = Math.max(tStart, meta.t0_s - 1)
  const tMax = Math.min(tFull, Math.max(meta.t_detect_s + 4, meta.t0_s + 5))
  const tSpan = tMax - tMin || 1
  const tNow = tReveal ?? tMax
  const progress = ((tNow - tMin) / tSpan) * 100
  const rangeStyle = { '--progress': `${progress}%` } as CSSProperties

  function cancelRaf() {
    if (rafRef.current !== null) {
      cancelAnimationFrame(rafRef.current)
      rafRef.current = null
    }
    startMsRef.current = null
  }

  function finishReveal() {
    cancelRaf()
    setTReveal(null)
    setPlaying(false)
  }

  function startPlay(from: number) {
    cancelRaf()

    // Respect prefers-reduced-motion — instant final reveal
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches
    if (reduced) {
      finishReveal()
      return
    }

    const start = Math.min(Math.max(from, tMin), tMax)
    playFromRef.current = start
    setPlaying(true)
    setTReveal(start)

    function step(ts: number) {
      if (startMsRef.current === null) startMsRef.current = ts
      const elapsed = ts - startMsRef.current
      const startFrac = (playFromRef.current - tMin) / tSpan
      const frac = Math.min(startFrac + elapsed / ANIM_MS, 1)
      const tCurrent = tMin + frac * tSpan
      setTReveal(tCurrent)

      if (frac < 1) {
        rafRef.current = requestAnimationFrame(step)
      } else {
        finishReveal()
      }
    }

    rafRef.current = requestAnimationFrame(step)
  }

  function togglePlay() {
    if (playing) {
      cancelRaf()
      setPlaying(false)
      return
    }
    const atEnd = tReveal === null || tReveal >= tMax - 1e-6
    startPlay(atEnd ? tMin : tReveal)
  }

  function seek(next: number) {
    const clamped = Math.min(Math.max(next, tMin), tMax)
    if (playing) {
      startPlay(clamped)
      return
    }
    setTReveal(clamped >= tMax - 1e-6 ? null : clamped)
  }

  // Cleanup rAF on unmount
  useEffect(() => cancelRaf, [])

  // Reset reveal when data identity changes (new dataset loaded)
  useEffect(() => {
    if (rafRef.current !== null) {
      cancelAnimationFrame(rafRef.current)
      rafRef.current = null
    }
    setTReveal(null)
    setPlaying(false)
  }, [data])

  // ── Slice data to revealed range ───────────────────────────────────────────
  const revealIdx = tReveal === null ? t.length - 1 : endIndexAtTime(t, tReveal)
  const tSlice = t.slice(0, revealIdx + 1)
  const rSlice = residual_deg.slice(0, revealIdx + 1)
  const fSlice = fault_flag.slice(0, revealIdx + 1)

  // ── Axes for residual plot ─────────────────────────────────────────────────
  const tRange = tMax - tMin || 1

  // y-axis: windowed peak (full 90 s residual can dwarf the threshold crossing)
  let rPeakWin = meta.threshold_deg
  for (let i = 0; i < t.length; i++) {
    if (t[i] >= tMin && t[i] <= tMax) rPeakWin = Math.max(rPeakWin, residual_deg[i])
  }
  const rPeak = rPeakWin
  // Figure 46 uses Absolute residual 0–2.5 deg
  const rMax = Math.max(2.5, rPeak * 1.05)
  const rMin = 0
  const rRange = rMax - rMin || 1

  const xFn = (tv: number) => PX + ((tv - tMin) / tRange) * PLOT_W
  const yFn = (v: number) => PY + (1 - (v - rMin) / rRange) * PLOT_H

  // Build y-ticks (5 steps)
  const rTicks =
    rMax <= 2.5 + 1e-9
      ? [0, 0.5, 1, 1.5, 2, 2.5]
      : Array.from({ length: 5 }, (_, i) => rMin + (rRange * i) / 4)
  const tTickN = tRange <= 8 ? 6 : 4
  const tTicks = Array.from({ length: tTickN + 1 }, (_, i) => tMin + (tRange * i) / tTickN)

  // Build residual polyline points
  const residualPts = tSlice
    .map((tv, i) => `${xFn(tv).toFixed(2)},${yFn(rSlice[i]).toFixed(2)}`)
    .join(' ')

  // ── Axes for flag strip ────────────────────────────────────────────────────
  const xFnF = (tv: number) => PX_F + ((tv - tMin) / tRange) * (W_F - PX_F - PR_F)
  // flag is 0 or 1
  const yFnF = (v: number) => PY_F + (1 - v) * PLOT_H_F

  // Build flag stairs polyline (step-after)
  let flagPts = ''
  if (tSlice.length > 0) {
    const pts: string[] = []
    for (let i = 0; i < tSlice.length; i++) {
      const x = xFnF(tSlice[i])
      const y = yFnF(fSlice[i])
      if (i === 0) {
        pts.push(`${x.toFixed(2)},${y.toFixed(2)}`)
      } else {
        // step: horizontal then vertical
        pts.push(`${x.toFixed(2)},${yFnF(fSlice[i - 1]).toFixed(2)}`)
        pts.push(`${x.toFixed(2)},${y.toFixed(2)}`)
      }
    }
    flagPts = pts.join(' ')
  }

  // ── Meta row ──────────────────────────────────────────────────────────────
  const showFaLine = meta.false_alarm_fault_free !== undefined
  // false_alarm_fault_free is MATLAB `false_alarm` (true = monitor tripped on fault-free run)
  const faText =
    meta.false_alarm_fault_free === true
      ? 'Fault-free run: false alarm present'
      : 'Fault-free run: no false alarm'

  return (
    <section id="detection" className="detection-section" aria-labelledby="detection-h">
      {/* ── Head ──────────────────────────────────────────────────────────── */}
      <div className="detection-head">
        <div className="detection-copy">
          <h2 id="detection-h">Fault detection · B777</h2>
          <p>
            A residual monitor compares measured and predicted rudder position. When the absolute
            residual stays above the threshold, the monitor declares a hunting fault. The key metric
            is detection delay — the time from fault onset to declaration. Simulation uses the B777
            6-DOF plant from Q3(c).
          </p>
          <p className="detection-footnote mono">
            Simulation on B777 plant — not a reconstruction of the KC-135R flight.{' '}
            <a href={LINKS.pdf} target="_blank" rel="noopener noreferrer">
              Full report →
            </a>
          </p>
        </div>
      </div>

      {/* ── Controls — same play / scrub / time pattern as mission telemetry ── */}
      <div className="scrubber detection-scrubber">
        <div className="scrubber-controls">
          <button type="button" className="btn btn-amber" onClick={togglePlay}>
            {playing ? <IconPause /> : <IconPlay />}
            {playing ? 'Pause' : 'Play detection'}
          </button>
          <input
            type="range"
            min={tMin}
            max={tMax || 1}
            step={0.01}
            value={tNow}
            style={rangeStyle}
            aria-label="Detection time"
            onChange={(e) => seek(Number(e.target.value))}
          />
          <span className="time-chip mono">
            {tNow.toFixed(2)} / {tMax.toFixed(2)} s · {progress.toFixed(0)}%
          </span>
        </div>
      </div>

      {/* ── Plots ─────────────────────────────────────────────────────────── */}
      <div className="detection-plots">
        {/* Primary: residual vs threshold */}
        <svg
          viewBox={`0 0 ${W} ${H}`}
          role="img"
          aria-label="Residual (deg) vs time"
          style={{ width: '100%', display: 'block' }}
        >
          <defs>
            <clipPath id="detection-residual-clip">
              <rect x={PX} y={PY} width={PLOT_W} height={PLOT_H} />
            </clipPath>
          </defs>
          {/* Grid + y-axis labels */}
          {rTicks.map((v) => (
            <g key={v}>
              <line
                x1={PX}
                y1={yFn(v)}
                x2={W - PR}
                y2={yFn(v)}
                stroke={C_GRID}
                strokeWidth="1"
              />
              <text
                x={PX - 6}
                y={yFn(v) + 3}
                textAnchor="end"
                fill={C_LABEL}
                fontSize="10"
                fontFamily="IBM Plex Mono, monospace"
              >
                {v.toFixed(2)}
              </text>
            </g>
          ))}

          {/* Axes */}
          <line x1={PX} y1={PY} x2={PX} y2={H - PB} stroke={C_AXIS} />
          <line x1={PX} y1={H - PB} x2={W - PR} y2={H - PB} stroke={C_AXIS} />

          {/* x-axis tick values (row above unit label) */}
          {tTicks.map((tv) => (
            <text
              key={tv}
              x={xFn(tv)}
              y={H - PB + 14}
              textAnchor="middle"
              fill={C_LABEL}
              fontSize="10"
              fontFamily="IBM Plex Mono, monospace"
            >
              {tRange <= 10 ? tv.toFixed(1) : tv.toFixed(0)}
            </text>
          ))}

          {/* Axis unit labels — unit on its own row so it never collides with the last tick */}
          <text x={PX} y={PY - 6} fill={C_LABEL} fontSize="10" fontFamily="IBM Plex Mono, monospace">
            Absolute residual (deg)
          </text>
          <text
            x={W - PR}
            y={H - 8}
            textAnchor="end"
            fill={C_LABEL}
            fontSize="10"
            fontFamily="IBM Plex Mono, monospace"
          >
            t (s)
          </text>

          {/* Threshold guide */}
          <line
            x1={PX}
            y1={yFn(meta.threshold_deg)}
            x2={W - PR}
            y2={yFn(meta.threshold_deg)}
            stroke={C_THRESHOLD}
            strokeWidth="1.25"
            strokeDasharray="6 4"
            aria-label={`Threshold ${meta.threshold_deg} deg`}
          />
          <text
            x={PX + 4}
            y={yFn(meta.threshold_deg) - 4}
            fill={C_THRESHOLD}
            fontSize="9"
            fontFamily="IBM Plex Mono, monospace"
          >
            threshold
          </text>

          {/* Fault onset vertical guide */}
          <line
            x1={xFn(meta.t0_s)}
            y1={PY}
            x2={xFn(meta.t0_s)}
            y2={H - PB}
            stroke={C_ONSET}
            strokeWidth="1"
            strokeDasharray="4 3"
            aria-label={`Fault onset t0 = ${meta.t0_s} s`}
          />
          <text
            x={xFn(meta.t0_s) + 3}
            y={PY + 12}
            fill={C_ONSET}
            fontSize="9"
            fontFamily="IBM Plex Mono, monospace"
          >
            onset
          </text>

          {/* Declaration vertical guide */}
          <line
            x1={xFn(meta.t_detect_s)}
            y1={PY}
            x2={xFn(meta.t_detect_s)}
            y2={H - PB}
            stroke={C_DECLARE}
            strokeWidth="1.25"
            strokeDasharray="4 3"
            aria-label={`Declaration t_detect = ${meta.t_detect_s} s`}
          />
          <text
            x={xFn(meta.t_detect_s) + 3}
            y={PY + 12}
            fill={C_DECLARE}
            fontSize="9"
            fontFamily="IBM Plex Mono, monospace"
          >
            declare
          </text>

          {/* Residual series */}
          {residualPts.length > 0 && (
            <polyline
              data-testid="detection-residual-polyline"
              fill="none"
              stroke={C_RESIDUAL}
              strokeWidth="1.75"
              strokeLinejoin="round"
              strokeLinecap="round"
              points={residualPts}
              clipPath="url(#detection-residual-clip)"
            />
          )}
        </svg>

        {/* Flag strip */}
        <svg
          viewBox={`0 0 ${W_F} ${H_F}`}
          role="img"
          aria-label="Fault flag vs time"
          style={{ width: '100%', display: 'block' }}
        >
          <defs>
            <clipPath id="detection-flag-clip">
              <rect x={PX_F} y={PY_F} width={W_F - PX_F - PR_F} height={PLOT_H_F} />
            </clipPath>
          </defs>
          {/* Grid line at y=0 and y=1 */}
          {[0, 1].map((v) => (
            <line
              key={v}
              x1={PX_F}
              y1={yFnF(v)}
              x2={W_F - PR_F}
              y2={yFnF(v)}
              stroke={C_GRID}
              strokeWidth="1"
            />
          ))}
          {/* y labels */}
          {[0, 1].map((v) => (
            <text
              key={v}
              x={PX_F - 6}
              y={yFnF(v) + 3}
              textAnchor="end"
              fill={C_LABEL}
              fontSize="10"
              fontFamily="IBM Plex Mono, monospace"
            >
              {v}
            </text>
          ))}

          {/* Axes */}
          <line x1={PX_F} y1={PY_F} x2={PX_F} y2={H_F - PB_F} stroke={C_AXIS} />
          <line x1={PX_F} y1={H_F - PB_F} x2={W_F - PR_F} y2={H_F - PB_F} stroke={C_AXIS} />

          {/* x-axis labels */}
          {tTicks.map((tv) => (
            <text
              key={tv}
              x={xFnF(tv)}
              y={H_F - PB_F + 14}
              textAnchor="middle"
              fill={C_LABEL}
              fontSize="10"
              fontFamily="IBM Plex Mono, monospace"
            >
              {tRange <= 10 ? tv.toFixed(1) : tv.toFixed(0)}
            </text>
          ))}

          {/* Axis unit label */}
          <text
            x={PX_F}
            y={PY_F - 2}
            fill={C_LABEL}
            fontSize="10"
            fontFamily="IBM Plex Mono, monospace"
          >
            fault flag
          </text>

          {/* Flag stairs */}
          {flagPts.length > 0 && (
            <polyline
              fill="none"
              stroke={C_FLAG}
              strokeWidth="1.75"
              strokeLinejoin="round"
              points={flagPts}
              clipPath="url(#detection-flag-clip)"
            />
          )}
        </svg>
      </div>

      {/* ── Meta row ──────────────────────────────────────────────────────── */}
      <dl className="detection-meta">
        <div className="detection-meta-entry">
          <dt className="mono">t₀</dt>
          <dd className="mono">{fmtSec(meta.t0_s)}</dd>
        </div>
        <div className="detection-meta-entry">
          <dt className="mono">t_detect</dt>
          <dd className="mono">{fmtSec(meta.t_detect_s)}</dd>
        </div>
        <div className="detection-meta-entry">
          <dt className="mono">delay</dt>
          <dd className="mono">{fmtSec(meta.detection_delay_s)}</dd>
        </div>
        {showFaLine && (
          <div className="detection-meta-entry detection-meta-fa">
            <dt className="mono">fault-free test</dt>
            <dd className="mono">{faText}</dd>
          </div>
        )}
      </dl>
    </section>
  )
}
