import { useId, useMemo } from 'react'
import type { MissionData, MissionSample } from '../data/missionTypes'
import { screenHeadingDeg } from '../lib/heading'
import { altitudeColor, downsample, equalBounds } from '../lib/mapScale'
import { litWaypointIndices } from '../lib/waypoints'
import { AircraftMarker } from './AircraftMarker'

type Props = {
  data: MissionData
  sample: MissionSample
}

export function GroundTrack({ data, sample }: Props) {
  const uid = useId().replace(/:/g, '')
  const w = 760
  const h = 460
  const b = equalBounds(data, w, h)
  const sx = (e: number) => ((e - b.minE) / (b.maxE - b.minE)) * w
  const sy = (n: number) => h - ((n - b.minN) / (b.maxN - b.minN)) * h

  const desired = data.waypoints.map((p) => `${sx(p.e)},${sy(p.n)}`).join(' ')
  const boxFill = [
    ...data.waypoints.map((p) => `${sx(p.e)},${sy(p.n)}`),
    `${sx(data.waypoints[0].e)},${sy(data.waypoints[0].n)}`,
  ].join(' ')

  const flown = useMemo(() => {
    const raw = data.samples.filter((s) => s.t <= sample.t)
    const trimmed = downsample(raw, 280)
    if (trimmed.length === 0 || trimmed[trimmed.length - 1].t < sample.t) {
      return [...trimmed, sample]
    }
    return trimmed
  }, [data.samples, sample])

  let hMin = Infinity
  let hMax = -Infinity
  for (const s of data.samples) {
    hMin = Math.min(hMin, s.h)
    hMax = Math.max(hMax, s.h)
  }

  const heading = screenHeadingDeg(data, sample, sx, sy)
  const lit = litWaypointIndices(data, sample)

  const scaleM = 2000
  const scalePx = scaleM / b.mPerPx
  const scaleX0 = 28
  const scaleY = h - 28

  return (
    <div className="panel panel-track">
      <div className="panel-label">Ground track · NED · equal scale · altitude-coloured trail</div>
      <svg className="track-svg" viewBox={`0 0 ${w} ${h}`} role="img" aria-label="Mission ground track">
        <defs>
          <radialGradient id={`wash-${uid}`} cx="35%" cy="30%" r="75%">
            <stop offset="0%" stopColor="#1a2433" />
            <stop offset="55%" stopColor="#141c28" />
            <stop offset="100%" stopColor="#0f1620" />
          </radialGradient>
          <pattern id={`grid-${uid}`} width="40" height="40" patternUnits="userSpaceOnUse">
            <path d="M 40 0 L 0 0 0 40" fill="none" stroke="#2a3a4e" strokeWidth="0.6" opacity="0.7" />
          </pattern>
          <filter id={`soft-${uid}`} x="-10%" y="-10%" width="120%" height="120%">
            <feGaussianBlur stdDeviation="1.4" result="b" />
            <feMerge>
              <feMergeNode in="b" />
              <feMergeNode in="SourceGraphic" />
            </feMerge>
          </filter>
          <linearGradient id={`legend-${uid}`} x1="0" y1="0" x2="1" y2="0">
            <stop offset="0%" stopColor={altitudeColor(hMin, hMin, hMax)} />
            <stop offset="50%" stopColor={altitudeColor((hMin + hMax) / 2, hMin, hMax)} />
            <stop offset="100%" stopColor={altitudeColor(hMax, hMin, hMax)} />
          </linearGradient>
        </defs>

        <rect width={w} height={h} fill={`url(#wash-${uid})`} />
        <rect width={w} height={h} fill={`url(#grid-${uid})`} />

        <rect x="10" y="10" width={w - 20} height={h - 20} fill="none" stroke="#3a4d63" strokeWidth="1" />
        {[0, 1, 2, 3].map((i) => (
          <g key={i}>
            <line x1={10 + i * ((w - 20) / 3)} y1={10} x2={10 + i * ((w - 20) / 3)} y2={16} stroke="#7d8fa3" />
            <line
              x1={10 + i * ((w - 20) / 3)}
              y1={h - 10}
              x2={10 + i * ((w - 20) / 3)}
              y2={h - 16}
              stroke="#7d8fa3"
            />
          </g>
        ))}

        <polygon points={boxFill} fill="rgba(111,151,179,0.06)" stroke="none" />

        <polyline
          fill="none"
          stroke="#8fa3b8"
          strokeWidth="1.5"
          strokeDasharray="5 5"
          strokeOpacity="0.55"
          points={desired}
        />

        {flown.length > 1
          ? flown.slice(0, -1).map((a, i) => {
              const bpt = flown[i + 1]
              return (
                <line
                  key={`seg-${i}`}
                  x1={sx(a.e)}
                  y1={sy(a.n)}
                  x2={sx(bpt.e)}
                  y2={sy(bpt.n)}
                  stroke={altitudeColor(a.h, hMin, hMax)}
                  strokeWidth="3.2"
                  strokeLinecap="round"
                  opacity="0.92"
                />
              )
            })
          : null}

        {flown.length > 2 ? (
          <polyline
            fill="none"
            stroke="rgba(224,160,69,0.28)"
            strokeWidth="9"
            strokeLinecap="round"
            strokeLinejoin="round"
            filter={`url(#soft-${uid})`}
            points={flown
              .slice(-18)
              .map((s) => `${sx(s.e)},${sy(s.n)}`)
              .join(' ')}
          />
        ) : null}

        {data.waypoints.map((p, i) => {
          const on = lit[i]
          const cx = sx(p.e)
          const cy = sy(p.n)
          const label =
            i === 0
              ? { x: cx - 14, y: cy + 24, anchor: 'end' as const }
              : i === 1
                ? { x: cx - 14, y: cy - 16, anchor: 'end' as const }
                : i === 2
                  ? { x: cx + 14, y: cy - 16, anchor: 'start' as const }
                  : { x: cx + 14, y: cy + 24, anchor: 'start' as const }
          return (
            <g key={`${p.n}-${p.e}-${i}`}>
              {on ? <circle cx={cx} cy={cy} r="16" fill="none" stroke="#e0a045" strokeWidth="1" opacity="0.4" /> : null}
              <circle
                cx={cx}
                cy={cy}
                r="6.5"
                fill={on ? '#e0a045' : '#121925'}
                stroke={on ? '#c4852e' : '#8fa3b8'}
                strokeWidth="1.6"
              />
              <text
                x={label.x}
                y={label.y}
                textAnchor={label.anchor}
                fill={on ? '#e0a045' : '#a8b6c7'}
                fontSize="11"
                fontFamily="IBM Plex Mono, monospace"
                fontWeight={on ? 600 : 500}
              >
                WP{i + 1}
              </text>
            </g>
          )
        })}

        <AircraftMarker
          x={sx(sample.e)}
          y={sy(sample.n)}
          headingDeg={heading}
          phiRad={sample.phi}
          scale={1.1}
        />

        <g transform={`translate(${w - 42} 42)`}>
          <circle r="16" fill="#121925" stroke="#3a4d63" strokeWidth="1" />
          <polygon points="0,-11 3.5,-1 -3.5,-1" fill="#e0a045" />
          <polygon points="0,11 3.5,1 -3.5,1" fill="#8fa3b8" />
          <text
            y="-18"
            textAnchor="middle"
            fill="#e6edf5"
            fontSize="9"
            fontFamily="IBM Plex Mono, monospace"
            fontWeight="600"
          >
            N
          </text>
        </g>

        <g>
          <line x1={scaleX0} y1={scaleY} x2={scaleX0 + scalePx} y2={scaleY} stroke="#e6edf5" strokeWidth="2" />
          <line x1={scaleX0} y1={scaleY - 4} x2={scaleX0} y2={scaleY + 4} stroke="#e6edf5" strokeWidth="2" />
          <line
            x1={scaleX0 + scalePx}
            y1={scaleY - 4}
            x2={scaleX0 + scalePx}
            y2={scaleY + 4}
            stroke="#e6edf5"
            strokeWidth="2"
          />
          <text
            x={scaleX0 + scalePx / 2}
            y={scaleY - 8}
            textAnchor="middle"
            fill="#a8b6c7"
            fontSize="10"
            fontFamily="IBM Plex Mono, monospace"
          >
            {scaleM} m
          </text>
        </g>

        <g transform={`translate(${w - 168} ${h - 36})`}>
          <text x="0" y="-6" fill="#7d8fa3" fontSize="9" fontFamily="IBM Plex Mono, monospace">
            h low → high
          </text>
          <rect x="0" y="0" width="120" height="6" fill={`url(#legend-${uid})`} stroke="#3a4d63" strokeWidth="0.5" />
        </g>
      </svg>
    </div>
  )
}
