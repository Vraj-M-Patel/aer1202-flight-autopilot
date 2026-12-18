import { LINKS } from '../data/links'
import { IconGitHub, IconPdf, IconPlay } from './icons'
import { MissionConcept } from './MissionConcept'

type Props = {
  onPlayMission: () => void
  playDisabled?: boolean
}

export function Hero({ onPlayMission, playDisabled }: Props) {
  return (
    <header className="hero">
      <div className="hero-copy">
        <p className="brand">AER1202 · Path &amp; approach autopilot</p>
        <h1>LQT guidance that flies the mission</h1>
        <p className="hero-lede">
          UAV flight-path and approach autopilot — waypoint following, glide-path descent, and
          nonlinear 6-DOF Simulink validation.
        </p>
        <div className="hero-actions">
          <button
            type="button"
            className="btn btn-amber"
            onClick={onPlayMission}
            disabled={playDisabled}
          >
            <IconPlay />
            Play mission
          </button>
          <a className="btn btn-ghost" href={LINKS.pdf} target="_blank" rel="noopener noreferrer">
            <IconPdf />
            Report (PDF)
          </a>
          <a
            className="btn btn-ghost"
            href={LINKS.githubRepo}
            target="_blank"
            rel="noopener noreferrer"
          >
            <IconGitHub />
            GitHub
          </a>
        </div>
      </div>

      <button
        type="button"
        className="hero-visual hero-visual--concept hud-frame"
        onClick={onPlayMission}
        disabled={playDisabled}
        aria-label="Play mission"
      >
        <MissionConcept />
        <span className="hero-visual-caption mono">Mission concept · click to play</span>
      </button>
    </header>
  )
}
