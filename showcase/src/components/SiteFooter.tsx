import { LINKS } from '../data/links'

export function SiteFooter() {
  return (
    <footer className="site-footer">
      <div className="footer-identity">
        <strong>Vraj Patel</strong>
        <span>University of Toronto · MEng Aerospace</span>
      </div>
      <nav className="footer-links" aria-label="Author links">
        <a href={LINKS.portfolio} target="_blank" rel="noopener noreferrer">
          Portfolio
        </a>
        <a href={LINKS.githubProfile} target="_blank" rel="noopener noreferrer">
          GitHub
        </a>
        <a href={LINKS.email}>{LINKS.emailLabel}</a>
      </nav>
    </footer>
  )
}
