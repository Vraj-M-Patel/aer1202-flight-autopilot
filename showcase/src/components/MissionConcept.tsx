import { useId } from 'react'

/** Conceptual mission diagram for the hero — not a results plot. */
export function MissionConcept() {
  const uid = useId().replace(/:/g, '')

  const wp1 = { x: 120, y: 255 }
  const wp2 = { x: 120, y: 115 }
  const wp3 = { x: 310, y: 115 }
  const wp4 = { x: 310, y: 255 }
  const r = 34
  // Short rollout onto runway past WP4
  const land = { x: 310, y: 292 }

  const boxPath = `M${wp1.x},${wp1.y}
    L${wp2.x},${wp2.y + r}
    Q${wp2.x},${wp2.y} ${wp2.x + r},${wp2.y}
    L${wp3.x - r},${wp3.y}
    Q${wp3.x},${wp3.y} ${wp3.x},${wp3.y + r}
    L${wp4.x},${wp4.y}`

  return (
    <svg
      className="mission-concept"
      viewBox="0 0 640 400"
      role="img"
      aria-label="Concept diagram: waypoint path following and glide-path approach to runway"
    >
      <defs>
        <linearGradient id={`sky-${uid}`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#172033" />
          <stop offset="100%" stopColor="#0e141e" />
        </linearGradient>
        <linearGradient id={`glide-${uid}`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#e0a045" stopOpacity="0.42" />
          <stop offset="100%" stopColor="#e0a045" stopOpacity="0.04" />
        </linearGradient>
        <linearGradient id={`leg-${uid}`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#9ec0dc" />
          <stop offset="100%" stopColor="#e0a045" />
        </linearGradient>
      </defs>

      <rect width="640" height="400" fill={`url(#sky-${uid})`} />
      <rect x="24" y="24" width="592" height="352" fill="none" stroke="#243042" strokeWidth="1" />

      <text
        x="215"
        y="52"
        textAnchor="middle"
        fill="#e0a045"
        fontSize="12"
        fontFamily="IBM Plex Mono, monospace"
        fontWeight="600"
        letterSpacing="0.14em"
      >
        PATH FOLLOW
      </text>

      {/* Desired route — fades in after the flown path draws */}
      <path
        className="mission-concept-path--guide"
        d={boxPath}
        fill="none"
        stroke="#4d627a"
        strokeWidth="1.75"
        strokeDasharray="5 5"
        strokeLinejoin="round"
        strokeLinecap="round"
      />

      {/* Flown path through WP4 */}
      <path
        className="mission-concept-path--draw"
        d={boxPath}
        pathLength={1}
        fill="none"
        stroke="#9ec0dc"
        strokeWidth="3.75"
        strokeLinejoin="round"
        strokeLinecap="round"
      />

      {/* Final leg highlighted as approach (same geometry — not a side spur) */}
      <line
        className="mission-concept-approach"
        x1={wp4.x}
        y1={wp3.y + r + 8}
        x2={wp4.x}
        y2={wp4.y}
        stroke={`url(#leg-${uid})`}
        strokeWidth="3.25"
        strokeLinecap="round"
      />
      <line
        className="mission-concept-approach"
        x1={wp4.x}
        y1={wp4.y}
        x2={land.x}
        y2={land.y}
        stroke="#e0a045"
        strokeWidth="2.5"
        strokeLinecap="round"
      />

      {/* Runway — path lands on centerline */}
      <g>
        <rect x={land.x - 52} y={land.y - 7} width="104" height="14" rx="1" fill="#2a3a4e" />
        <rect
          x={land.x - 52}
          y={land.y - 7}
          width="104"
          height="14"
          rx="1"
          fill="none"
          stroke="#5c7390"
          strokeWidth="1"
        />
        {[-36, -18, 0, 18, 36].map((dx) => (
          <rect
            key={dx}
            x={land.x + dx - 5}
            y={land.y - 2}
            width="10"
            height="4"
            fill="#e6edf5"
            opacity="0.8"
          />
        ))}
        <rect x={land.x - 48} y={land.y - 5} width="3" height="10" fill="#e0a045" />
        <rect x={land.x - 43} y={land.y - 5} width="3" height="10" fill="#e0a045" />
        <text
          x={land.x}
          y={land.y + 26}
          textAnchor="middle"
          fill="#a8b6c7"
          fontSize="10"
          fontFamily="IBM Plex Mono, monospace"
          letterSpacing="0.1em"
        >
          RUNWAY
        </text>
      </g>

      {/* Approach callout — clear of geometry */}
      <text
        x={wp4.x + 18}
        y={(wp3.y + r + wp4.y) / 2}
        fill="#e0a045"
        fontSize="11"
        fontFamily="IBM Plex Mono, monospace"
        fontWeight="600"
        letterSpacing="0.06em"
      >
        APPROACH
      </text>

      <text
        x="215"
        y="188"
        textAnchor="middle"
        fill="#7d8fa3"
        fontSize="12"
        fontFamily="IBM Plex Sans, sans-serif"
      >
        LQT cross-track guidance
      </text>

      <g transform={`translate(215 115) rotate(90)`}>
        <ellipse cx="1" cy="5" rx="11" ry="4" fill="rgba(0,0,0,0.45)" />
        <path
          d="M0 -11 L2.2 -1 L11 3 L11 5.5 L2.2 3 L1.4 11 L4.5 13.5 L0 12 L-4.5 13.5 L-1.4 11 L-2.2 3 L-11 5.5 L-11 3 L-2.2 -1 Z"
          fill="#e6edf5"
          stroke="#0b1017"
          strokeWidth="1"
        />
        <path d="M0 -8.5 L1 -2.5 L0 -3.2 L-1 -2.5 Z" fill="#e0a045" />
      </g>

      <Waypoint cx={wp1.x} cy={wp1.y} label="WP1" lx={wp1.x - 16} ly={wp1.y + 4} anchor="end" />
      <Waypoint cx={wp2.x} cy={wp2.y} label="WP2" lx={wp2.x} ly={wp2.y - 18} anchor="middle" />
      <Waypoint cx={wp3.x} cy={wp3.y} label="WP3" lx={wp3.x} ly={wp3.y - 18} anchor="middle" />
      <Waypoint cx={wp4.x} cy={wp4.y} label="WP4" lx={wp4.x - 16} ly={wp4.y - 2} anchor="end" />

      {/* —— Approach altitude card —— */}
      <g transform="translate(420 48)">
        <rect width="176" height="300" fill="#121925" stroke="#2a3a4e" strokeWidth="1" />
        <text
          x="88"
          y="32"
          textAnchor="middle"
          fill="#e0a045"
          fontSize="12"
          fontFamily="IBM Plex Mono, monospace"
          fontWeight="600"
          letterSpacing="0.14em"
        >
          ALTITUDE
        </text>
        <text
          x="88"
          y="52"
          textAnchor="middle"
          fill="#7d8fa3"
          fontSize="12"
          fontFamily="IBM Plex Sans, sans-serif"
        >
          Glide-path profile
        </text>

        <line x1="36" y1="84" x2="36" y2="230" stroke="#3a4d63" strokeWidth="1" />
        <line x1="36" y1="230" x2="148" y2="230" stroke="#3a4d63" strokeWidth="1" />
        <text x="28" y="78" textAnchor="end" fill="#5c7390" fontSize="10" fontFamily="IBM Plex Mono, monospace">
          h
        </text>

        <path d="M48 100 L78 100 L130 214 L130 230 L48 230 Z" fill={`url(#glide-${uid})`} />
        <path
          d="M48 100 L78 100 L130 214"
          fill="none"
          stroke="#e0a045"
          strokeWidth="2.5"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
        <circle cx="48" cy="100" r="4.5" fill="#e6edf5" stroke="#e0a045" strokeWidth="1.5" />
        <circle cx="130" cy="214" r="4.5" fill="#121925" stroke="#e0a045" strokeWidth="1.5" />

        <rect x="108" y="222" width="40" height="8" rx="0.5" fill="#2a3a4e" stroke="#5c7390" strokeWidth="0.8" />
        <rect x="112" y="224" width="5" height="4" fill="#e0a045" />
        <rect x="120" y="224" width="6" height="4" fill="#e6edf5" opacity="0.75" />
        <rect x="129" y="224" width="5" height="4" fill="#e0a045" />

        <text x="56" y="92" fill="#c5d0dc" fontSize="11" fontFamily="IBM Plex Sans, sans-serif">
          Cruise
        </text>
        <text x="88" y="262" textAnchor="middle" fill="#c5d0dc" fontSize="11" fontFamily="IBM Plex Sans, sans-serif">
          Descend · land
        </text>
        <text
          x="88"
          y="282"
          textAnchor="middle"
          fill="#7d8fa3"
          fontSize="10"
          fontFamily="IBM Plex Mono, monospace"
        >
          (side view)
        </text>
      </g>

      <text
        x="320"
        y="390"
        textAnchor="middle"
        fill="#6a7c90"
        fontSize="10"
        fontFamily="IBM Plex Mono, monospace"
        letterSpacing="0.1em"
      >
        UAV · PATH + APPROACH · 6-DOF CLOSED LOOP
      </text>
    </svg>
  )
}

function Waypoint({
  cx,
  cy,
  label,
  lx,
  ly,
  anchor,
}: {
  cx: number
  cy: number
  label: string
  lx: number
  ly: number
  anchor: 'start' | 'middle' | 'end'
}) {
  return (
    <g>
      <circle cx={cx} cy={cy} r="7" fill="#0e141e" stroke="#e0a045" strokeWidth="2" />
      <circle cx={cx} cy={cy} r="2.25" fill="#e0a045" />
      <text
        x={lx}
        y={ly}
        dominantBaseline="middle"
        textAnchor={anchor}
        fill="#d5dde6"
        fontSize="12"
        fontFamily="IBM Plex Mono, monospace"
        fontWeight="500"
      >
        {label}
      </text>
    </g>
  )
}
