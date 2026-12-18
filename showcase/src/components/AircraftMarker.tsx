type Props = {
  x: number
  y: number
  headingDeg: number
  phiRad?: number
  scale?: number
}

/** Top-down UAV; nose toward local -Y before rotate. */
export function AircraftMarker({ x, y, headingDeg, phiRad = 0, scale = 1 }: Props) {
  const s = 1.35 * scale
  const bankDeg = (phiRad * 180) / Math.PI
  const flatten = 0.58 + 0.42 * Math.cos(phiRad)
  const skew = (-bankDeg * 0.4).toFixed(2)
  const shadowX = Math.sin(phiRad) * 4

  return (
    <g transform={`translate(${x} ${y}) rotate(${headingDeg})`} aria-hidden="true">
      <ellipse
        className="aircraft-trail"
        cx="0"
        cy="0"
        rx={18 * s}
        ry={10 * s}
        fill="rgba(224, 160, 69, 0.18)"
      />
      <ellipse cx={shadowX} cy="4" rx="12" ry="5" fill="rgba(0,0,0,0.35)" />
      <g transform={`scale(${s * flatten}, ${s}) skewX(${skew})`}>
        <path
          d="M0 -15 L2.8 -1.5 L13 3.5 L13 6 L2.8 3 L1.8 13 L5.5 16 L5.5 17.5 L0 15 L-5.5 17.5 L-5.5 16 L-1.8 13 L-2.8 3 L-13 6 L-13 3.5 L-2.8 -1.5 Z"
          fill="#e6edf5"
          stroke="#0b1017"
          strokeWidth="1.1"
          strokeLinejoin="round"
        />
        <path d="M0 -12 L1.2 -3 L0 -4 L-1.2 -3 Z" fill="#e0a045" />
        <circle cx="0" cy="-5.5" r="1.2" fill="#0b1017" opacity="0.85" />
      </g>
    </g>
  )
}
