// showcase/src/components/RudderHunting.tsx
import { useState } from 'react'
import type { HuntingCase, HuntingCaseId, HuntingData } from '../data/huntingTypes'
import { LINKS } from '../data/links'
import { casePeaks } from '../lib/huntingPeaks'

// ── Series colors (inline; CSS task will add class-based overrides) ────────────
// no_yd  → --sea  (#6f97b3 steel blue)
// yd     → --ok   (#4a9b72 green)
// yd_pilot → --signal (#e0a045 amber)
const SERIES_COLOR: Record<HuntingCaseId, string> = {
  no_yd: '#6f97b3',
  yd: '#4a9b72',
  yd_pilot: '#e0a045',
}

// ── Stride-based downsample (keeps matching indices for t + series) ─────────
function downsamplePair(
  t: number[],
  s: number[],
  maxPts: number,
): [number[], number[]] {
  if (t.length <= maxPts) return [t, s]
  const step = Math.ceil(t.length / maxPts)
  const tD: number[] = []
  const sD: number[] = []
  for (let i = 0; i < t.length; i += step) {
    tD.push(t[i])
    sD.push(s[i])
  }
  return [tD, sD]
}

// ── SVG plot constants ─────────────────────────────────────────────────────────
const W = 640
const H = 220
const PX = 48 // left pad  — y-axis labels
const PY = 20 // top pad
const PR = 20 // right pad
const PB = 42 // bottom pad — room for tick values + unit label (avoid overlap)
const PLOT_W = W - PX - PR // 572
const PLOT_H = H - PY - PB // 164

type PlotProps = {
  cases: HuntingCase[]
  seriesKey: 'beta_deg' | 'ny'
  axisLabel: string
  unit: string
}

function HuntingPlot({ cases, seriesKey, axisLabel, unit }: PlotProps) {
  if (cases.length === 0) return null

  // Compute axis extents across all visible cases
  let tMin = Infinity,
    tMax = -Infinity
  let vMin = Infinity,
    vMax = -Infinity

  for (const c of cases) {
    for (const t of c.t) {
      if (t < tMin) tMin = t
      if (t > tMax) tMax = t
    }
    for (const v of c[seriesKey]) {
      if (v < vMin) vMin = v
      if (v > vMax) vMax = v
    }
  }

  // Add 10 % headroom
  const vRange = vMax - vMin || 1
  vMin = vMin - vRange * 0.1
  vMax = vMax + vRange * 0.1

  const tRange = tMax - tMin || 1
  const xFn = (t: number) => PX + ((t - tMin) / tRange) * PLOT_W
  const yFn = (v: number) => PY + (1 - (v - vMin) / (vMax - vMin)) * PLOT_H

  const nTicks = 4
  const vTicks = Array.from(
    { length: nTicks + 1 },
    (_, i) => vMin + ((vMax - vMin) * i) / nTicks,
  )
  const tTicks = Array.from({ length: 5 }, (_, i) => tMin + (tRange * i) / 4)

  return (
    <svg
      viewBox={`0 0 ${W} ${H}`}
      role="img"
      aria-label={`${axisLabel} vs time`}
      style={{ width: '100%', display: 'block' }}
    >
      {/* Horizontal grid + y-axis labels — matches AltitudePanel grid colour #243042 */}
      {vTicks.map((v) => (
        <g key={v}>
          <line
            x1={PX}
            y1={yFn(v)}
            x2={W - PR}
            y2={yFn(v)}
            stroke="#243042"
            strokeWidth="1"
          />
          <text
            x={PX - 6}
            y={yFn(v) + 3}
            textAnchor="end"
            fill="#7d8fa3"
            fontSize="10"
            fontFamily="IBM Plex Mono, monospace"
          >
            {v.toFixed(1)}
          </text>
        </g>
      ))}

      {/* Axes */}
      <line x1={PX} y1={PY} x2={PX} y2={H - PB} stroke="#3a4d63" />
      <line x1={PX} y1={H - PB} x2={W - PR} y2={H - PB} stroke="#3a4d63" />

      {/* X-axis time labels */}
      {tTicks.map((t) => (
        <text
          key={t}
          x={xFn(t)}
          y={H - PB + 14}
          textAnchor="middle"
          fill="#7d8fa3"
          fontSize="10"
          fontFamily="IBM Plex Mono, monospace"
        >
          {t.toFixed(0)}
        </text>
      ))}

      {/* Axis unit labels */}
      <text
        x={PX}
        y={PY - 6}
        fill="#7d8fa3"
        fontSize="10"
        fontFamily="IBM Plex Mono, monospace"
      >
        {axisLabel} ({unit})
      </text>
      <text
        x={W - PR}
        y={H - 8}
        textAnchor="end"
        fill="#7d8fa3"
        fontSize="10"
        fontFamily="IBM Plex Mono, monospace"
      >
        t (s)
      </text>

      {/* Series — downsample if needed */}
      {cases.map((c) => {
        const [tDs, sDs] = downsamplePair(c.t, c[seriesKey], 400)
        const pts = tDs
          .map((t, i) => `${xFn(t).toFixed(2)},${yFn(sDs[i]).toFixed(2)}`)
          .join(' ')
        return (
          <polyline
            key={c.id}
            fill="none"
            stroke={SERIES_COLOR[c.id]}
            strokeWidth="1.75"
            strokeLinejoin="round"
            strokeLinecap="round"
            points={pts}
          />
        )
      })}
    </svg>
  )
}

// ── Main exported section component ───────────────────────────────────────────
type Props = { data: HuntingData }

export function RudderHunting({ data }: Props) {
  const allIds = data.cases.map((c) => c.id)
  const [selected, setSelected] = useState<Set<HuntingCaseId>>(new Set(allIds))

  function toggleCase(id: HuntingCaseId) {
    setSelected((prev) => {
      // Guard inside updater so rapid clicks cannot race past a stale size===1 check
      if (prev.has(id) && prev.size === 1) return prev
      const next = new Set(prev)
      if (next.has(id)) next.delete(id)
      else next.add(id)
      return next
    })
  }

  const visibleCases = data.cases.filter((c) => selected.has(c.id))

  return (
    <section id="hunting" className="hunting-section" aria-labelledby="hunting-h">
      <div className="hunting-head">
        <div className="hunting-copy">
          <h2 id="hunting-h">Rudder hunting · B777</h2>
          <p>
            In 2013, a KC-135R tanker suffered a series yaw-damper (SYD) fault; an unrecognised
            dutch-roll oscillation developed and crew rudder inputs during the oscillation
            overstressed the vertical tail. On the project&rsquo;s B777 6-DOF model, hunting
            excitation is tied to the <em>engaged</em> yaw damper — disconnecting the YD removes
            the oscillation entirely (peak |β|&nbsp;≈&nbsp;0°), while a faulty engaged YD sustains
            &asymp;&nbsp;2.1° sideslip and 0.14&thinsp;g lateral load. Adding a pilot-in-the-loop
            amplifies both to &asymp;&nbsp;28° and 1.3&thinsp;g, illustrating the KC-135 lesson:
            turn off the SYD.
          </p>
          <p className="hunting-footnote mono">
            Simulation on B777 plant — not a reconstruction of the KC-135R flight.{' '}
            <a href={LINKS.pdf} target="_blank" rel="noopener noreferrer">
              Full report →
            </a>
          </p>
        </div>
        <figure className="hunting-still">
          <img
            src="/media/kc135r-refuel.jpg"
            alt="U.S. Air Force KC-135R Stratotanker refueling an F-15 over Alaska"
            width={1280}
            height={756}
          />
          <figcaption className="mono">
            Context for the tanker role. U.S. Air Force photo, 1996.
          </figcaption>
        </figure>
      </div>

      {/* ── Case chips ─────────────────────────────────────────────────────── */}
      <div className="hunting-chips" role="group" aria-label="Select cases">
        {data.cases.map((c) => (
          <button
            key={c.id}
            type="button"
            className={`hunting-chip hunting-chip--${c.id}`}
            aria-pressed={selected.has(c.id)}
            onClick={() => toggleCase(c.id)}
          >
            {c.label}
          </button>
        ))}
      </div>

      {/* ── Stacked SVG plots ──────────────────────────────────────────────── */}
      <div className="hunting-plots">
        <HuntingPlot
          cases={visibleCases}
          seriesKey="beta_deg"
          axisLabel="β"
          unit="deg"
        />
        <HuntingPlot
          cases={visibleCases}
          seriesKey="ny"
          axisLabel="n_y"
          unit="g"
        />
      </div>

      {/* ── Peak row ─────────────────────────────────────────────────────────
           Mono readouts for each visible case; uses casePeaks() from lib.    */}
      <dl className="hunting-peaks" data-testid="hunting-peaks">
        {visibleCases.map((c) => {
          const { peakBetaDeg, peakNy } = casePeaks(c)
          return (
            <div key={c.id} className="peak-entry">
              <dt className="peak-label mono">{c.label}</dt>
              <dd>
                peak |β|{' '}
                <span className="peak-val mono">{peakBetaDeg.toFixed(2)}°</span>
              </dd>
              <dd>
                peak |n_y|{' '}
                <span className="peak-val mono">{peakNy.toFixed(3)} g</span>
              </dd>
            </div>
          )
        })}
      </dl>
    </section>
  )
}
