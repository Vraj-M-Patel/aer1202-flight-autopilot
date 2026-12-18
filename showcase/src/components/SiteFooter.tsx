import { LINKS } from '../data/links'
import { IconExternal, IconGitHub, IconMail } from './icons'

export function SiteFooter() {
  return (
    <footer className="site-footer">
      <div className="footer-band">
        <div className="footer-identity">
          <strong>Vraj Patel</strong>
          <span>University of Toronto · MEng Aerospace</span>
        </div>
        <nav className="footer-links" aria-label="Author links">
          <a
            className="footer-link"
            href={LINKS.portfolio}
            target="_blank"
            rel="noopener noreferrer"
          >
            <IconExternal />
            Portfolio
          </a>
          <a
            className="footer-link"
            href={LINKS.githubProfile}
            target="_blank"
            rel="noopener noreferrer"
          >
            <IconGitHub />
            GitHub
          </a>
          <a className="footer-link footer-link--email" href={LINKS.email}>
            <IconMail />
            <span>{LINKS.emailLabel}</span>
          </a>
        </nav>
      </div>
      <p className="footer-colophon mono">AER1202 · LQT autopilot · 2026</p>
    </footer>
  )
}
