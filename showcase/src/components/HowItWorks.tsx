import { useEffect, useRef } from 'react'
import { LINKS } from '../data/links'

const BEATS = [
  {
    title: 'Model',
    body: 'Linearize longitudinal and lateral UAV dynamics; augment actuators for design.',
  },
  {
    title: 'Control',
    body: 'LQT / LQR with Bryson-rule weights for path following and approach guidance.',
  },
  {
    title: 'Validate',
    body: 'Close the loop in nonlinear 6-DOF Simulink across the full waypoint mission.',
  },
] as const

export function HowItWorks() {
  const listRef = useRef<HTMLOListElement>(null)

  useEffect(() => {
    const root = listRef.current
    if (!root) return
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches
    if (reduce) {
      root.querySelectorAll('.how-beat').forEach((el) => el.classList.add('is-visible'))
      return
    }

    const io = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible')
            io.unobserve(entry.target)
          }
        }
      },
      { threshold: 0.2, rootMargin: '0px 0px -8% 0px' },
    )

    root.querySelectorAll('.how-beat').forEach((el) => io.observe(el))
    return () => io.disconnect()
  }, [])

  return (
    <section className="how-section" aria-labelledby="how-h">
      <div className="section-head">
        <h2 id="how-h">How it works</h2>
        <a className="section-link" href={LINKS.pdf} target="_blank" rel="noopener noreferrer">
          Full report →
        </a>
      </div>
      <ol className="how-grid" ref={listRef}>
        {BEATS.map((beat, i) => (
          <li key={beat.title} className="how-beat" style={{ transitionDelay: `${i * 90}ms` }}>
            <span className="how-index mono">{String(i + 1).padStart(2, '0')}</span>
            <h3>{beat.title}</h3>
            <p>{beat.body}</p>
          </li>
        ))}
      </ol>
    </section>
  )
}
