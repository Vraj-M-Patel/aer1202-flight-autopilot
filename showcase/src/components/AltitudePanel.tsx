import type { MissionData, MissionSample } from '../data/missionTypes'
import { altitudeColor, downsample } from '../lib/mapScale'

type Props = {
  data: MissionData
  sample: MissionSample
}

export function AltitudePanel({ data, sample }: Props) {
  const w = 640
  const h = 360
  const padX = 48
  const padY = 28

  let maxDist = 1
  let minH = Infinity
  let maxH = -Infinity
  for (const s of data.samples) {
    maxDist = Math.max(maxDist, s.dist)
    minH = Math.min(minH, s.h)
    maxH = Math.max(maxH, s.h)
  }
  minH = Math.min(0, Math.floor(minH / 25) * 25)
  maxH = Math.ceil(maxH / 25) * 25
  if (maxH <= minH) maxH = minH + 100

  const x = (d: number) => padX + (d / maxDist) * (w - padX - 28)
  const y = (alt: number) => padY + (1 - (alt - minH) / (maxH - minH)) * (h - padY - 32)

  const profile = downsample(data.samples, 220)
  const flownRaw = data.samples.filter((s) => s.t <= sample.t)
  const flown = [...downsample(flownRaw, 180), sample]

  const ticks = 4
  const hTicks = Array.from({ length: ticks + 1 }, (_, i) => minH + ((maxH - minH) * i) / ticks)

  return (
    <div className="panel">
      <div className="panel-label">Altitude · vs distance</div>
      <svg className="alt-svg" viewBox={`0 0 ${w} ${h}`} role="img" aria-label="Altitude versus distance">
        {hTicks.map((alt) => (
          <g key={alt}>
            <line x1={padX} y1={y(alt)} x2={w - 28} y2={y(alt)} stroke="#243042" strokeWidth="1" />
            <text
              x={padX - 8}
              y={y(alt) + 3}
              textAnchor="end"
              fill="#7d8fa3"
              fontSize="10"
              fontFamily="IBM Plex Mono, monospace"
            >
              {Math.round(alt)}
            </text>
          </g>
        ))}

        <line x1={padX} y1={h - 32} x2={w - 28} y2={h - 32} stroke="#3a4d63" />
        <line x1={padX} y1={padY} x2={padX} y2={h - 32} stroke="#3a4d63" />

        <polyline
          fill="none"
          stroke="#3a4d63"
          strokeWidth="1.75"
          strokeLinejoin="round"
          points={profile.map((s) => `${x(s.dist)},${y(s.h)}`).join(' ')}
        />

        {flown.length > 1
          ? flown.slice(0, -1).map((a, i) => {
              const bpt = flown[i + 1]
              return (
                <line
                  key={`a-${i}`}
                  x1={x(a.dist)}
                  y1={y(a.h)}
                  x2={x(bpt.dist)}
                  y2={y(bpt.h)}
                  stroke={altitudeColor(a.h, minH, maxH)}
                  strokeWidth="2.6"
                  strokeLinecap="round"
                />
              )
            })
          : null}

        <g transform={`translate(${x(sample.dist)} ${y(sample.h)})`}>
          <circle r="8" fill="#e0a045" opacity="0.2" />
          <path
            d="M-9 2 L0 -4 L11 0 L0 2.5 Z"
            fill="#e6edf5"
            stroke="#121925"
            strokeWidth="1"
            strokeLinejoin="round"
          />
        </g>

        <text x={padX} y={18} fill="#7d8fa3" fontSize="10" fontFamily="IBM Plex Mono, monospace">
          h (m)
        </text>
        <text
          x={w - 28}
          y={h - 10}
          textAnchor="end"
          fill="#7d8fa3"
          fontSize="10"
          fontFamily="IBM Plex Mono, monospace"
        >
          distance (m)
        </text>
      </svg>
    </div>
  )
}
