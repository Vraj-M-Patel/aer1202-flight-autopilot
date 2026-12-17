import { useState } from 'react'

type Figure = {
  src: string
  caption: string
  missingNote: string
}

/** Q2c mission plots only. */
const FIGURES: Figure[] = [
  {
    src: '/figures/mission-ground-track.png',
    caption: 'Nonlinear mission ground track (Q2c)',
    missingNote: 'Export PNG from MATLAB mission plot',
  },
  {
    src: '/figures/altitude-tracking.png',
    caption: 'Altitude tracking vs reference',
    missingNote: 'Export PNG: h vs time / distance',
  },
  {
    src: '/figures/cross-track-bank.png',
    caption: 'Cross-track error and bank during mission',
    missingNote: 'Export PNG: y and φ time history',
  },
]

function FigureSlot({ figure }: { figure: Figure }) {
  const [loaded, setLoaded] = useState(false)
  const [failed, setFailed] = useState(false)
  const showPlaceholder = failed || !loaded

  return (
    <figure className="gallery-item">
      <div className="gallery-frame">
        {!failed ? (
          <img
            src={figure.src}
            alt={figure.caption}
            loading="lazy"
            onLoad={() => setLoaded(true)}
            onError={() => {
              setFailed(true)
              setLoaded(false)
            }}
            style={{ opacity: loaded ? 1 : 0 }}
          />
        ) : null}
        {showPlaceholder ? (
          <div className="gallery-placeholder">
            <span className="mono">Figure pending</span>
            <span className="gallery-hint">{figure.missingNote}</span>
          </div>
        ) : null}
      </div>
      <figcaption>{figure.caption}</figcaption>
    </figure>
  )
}

export function ResultsGallery() {
  return (
    <section className="results-section" aria-labelledby="results-h">
      <div className="section-head">
        <h2 id="results-h">Results</h2>
        <p className="section-kicker">Q2c mission plots from the nonlinear 6-DOF run</p>
      </div>
      <div className="gallery-grid">
        {FIGURES.map((figure) => (
          <FigureSlot key={figure.src} figure={figure} />
        ))}
      </div>
    </section>
  )
}
