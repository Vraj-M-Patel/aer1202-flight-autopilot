import { useCallback, useEffect, useRef, useState } from 'react'
import { Lightbox, type LightboxItem } from './Lightbox'

type Figure = {
  src: string
  caption: string
  missingNote: string
}

type FigureGroup = {
  id: string
  label: string
  figures: Figure[]
}

const FIGURE_GROUPS: FigureGroup[] = [
  {
    id: 'q2c',
    label: 'Q2c mission',
    figures: [
      {
        src: '/figures/mission-ground-track.png?v=style3',
        caption: 'Nonlinear mission ground track (Q2c)',
        missingNote: 'Export PNG from MATLAB mission plot',
      },
      {
        src: '/figures/altitude-tracking.png?v=style3',
        caption: 'Altitude tracking vs reference',
        missingNote: 'Export PNG: h vs time / distance',
      },
      {
        src: '/figures/cross-track-bank.png?v=style3',
        caption: 'Cross-track error and bank during mission',
        missingNote: 'Export PNG: y and φ time history',
      },
    ],
  },
  {
    id: 'q3',
    label: 'Q3 B777 lateral & faults',
    figures: [
      {
        src: '/figures/b777-lateral.png?v=pad1',
        caption: 'Dutch roll with and without yaw damper (Q3a)',
        missingNote: 'Run export_q3_figure.m',
      },
      {
        src: '/figures/b777-ftc.png?v=pad1',
        caption: 'Aileron-only reconfiguration under hunting (Q3d)',
        missingNote: 'Export PNG from Project_Q3 Q3(d) figure',
      },
    ],
  },
]

function FigureSlot({
  figure,
  onOpen,
}: {
  figure: Figure
  onOpen: (el: HTMLElement) => void
}) {
  const [loaded, setLoaded] = useState(false)
  const [failed, setFailed] = useState(false)
  const btnRef = useRef<HTMLButtonElement>(null)

  if (failed) {
    return (
      <figure className="gallery-item">
        <div className="gallery-frame">
          <div className="gallery-placeholder">
            <span className="mono">Figure pending</span>
            <span className="gallery-hint">{figure.missingNote}</span>
          </div>
        </div>
        <figcaption>{figure.caption}</figcaption>
      </figure>
    )
  }

  return (
    <figure className="gallery-item">
      {/* Outer div owns aspect-ratio — Chrome can ignore it on <button> when an img has intrinsic size */}
      <div className={`gallery-frame${loaded ? '' : ' is-loading'}`}>
        <button
          ref={btnRef}
          type="button"
          className="gallery-hit"
          onClick={() => {
            if (!loaded || !btnRef.current) return
            onOpen(btnRef.current)
          }}
          disabled={!loaded}
          aria-label={loaded ? `Enlarge figure: ${figure.caption}` : `Loading figure: ${figure.caption}`}
        >
          <img
            src={figure.src}
            alt={figure.caption}
            loading="lazy"
            decoding="async"
            onLoad={() => setLoaded(true)}
            onError={() => {
              setFailed(true)
              setLoaded(false)
            }}
            style={{ opacity: loaded ? 1 : 0 }}
          />
          {!loaded ? (
            <div className="gallery-placeholder">
              <span className="mono">Loading…</span>
            </div>
          ) : (
            <span className="gallery-zoom-hint mono">Click to enlarge</span>
          )}
        </button>
      </div>
      <figcaption>{figure.caption}</figcaption>
    </figure>
  )
}

export function ResultsGallery() {
  const [openIndex, setOpenIndex] = useState<number | null>(null)
  const triggerRef = useRef<HTMLElement | null>(null)

  // Flatten all figures from all groups for the shared lightbox
  const allFigures: Figure[] = FIGURE_GROUPS.flatMap((g) => g.figures)
  const lightboxItems: LightboxItem[] = allFigures.map(({ src, caption }) => ({ src, caption }))

  const close = useCallback(() => {
    setOpenIndex(null)
    triggerRef.current?.focus()
    triggerRef.current = null
  }, [])

  useEffect(() => {
    if (openIndex == null) return
    const onFocus = (e: FocusEvent) => {
      const root = document.querySelector('.lightbox')
      if (!root || !(e.target instanceof Node)) return
      if (!root.contains(e.target)) {
        root.querySelector<HTMLElement>('.lightbox-close')?.focus()
      }
    }
    document.addEventListener('focusin', onFocus)
    return () => document.removeEventListener('focusin', onFocus)
  }, [openIndex])

  // Track flat index offset per group for lightbox global index
  let flatOffset = 0

  return (
    <section className="results-section" aria-labelledby="results-h">
      <div className="section-head">
        <h2 id="results-h">Results</h2>
        <p className="section-kicker">Nonlinear 6-DOF run (Q2c) · B777 lateral &amp; FTC (Q3)</p>
      </div>
      {FIGURE_GROUPS.map((group) => {
        const groupOffset = flatOffset
        flatOffset += group.figures.length
        return (
          <div key={group.id} className="gallery-group">
            <h3 className="gallery-group-label">{group.label}</h3>
            <div className="gallery-grid">
              {group.figures.map((figure, i) => (
                <FigureSlot
                  key={figure.src}
                  figure={figure}
                  onOpen={(el) => {
                    triggerRef.current = el
                    setOpenIndex(groupOffset + i)
                  }}
                />
              ))}
            </div>
          </div>
        )
      })}
      {openIndex != null ? (
        <Lightbox
          items={lightboxItems}
          index={openIndex}
          onClose={close}
          onIndexChange={setOpenIndex}
        />
      ) : null}
    </section>
  )
}
