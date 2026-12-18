# Showcase Portfolio Mission Brief — Design Spec

**Date:** 2026-12-17  
**Status:** Approved in conversation; awaiting final review of this written spec  
**Parent:** Builds on `2026-12-17-aer1202-showcase-design.md` and `2026-12-17-showcase-hud-visual-redesign.md`  
**Approach:** Portfolio mission brief (Approach 2) — branded story + compact fold + noticeable motion, still course-credible

## Goal

Make the AER1202 showcase land as a **portfolio-grade mission brief** for recruiters: a strong personal/project brand in the first viewport, atmosphere and intentional motion, and **Mission telemetry peeking into the fold** so the interactive demo is obvious without a long scroll.

## Problem (current)

- Hero uses large top padding (`clamp(2rem, 10vh, 4.5rem)`) plus `main` top padding and `min-height: min(72vh, 36rem)`, creating empty space at the top and pushing telemetry mostly below the fold.
- Visual language is solid aerospace HUD, but the first impression is more “tall case study header” than “portfolio piece that wows in 5 seconds.”

## Non-goals

- No changes to mission playback math, interpolation, waypoints, or `mission.json`
- No new sections, no section reorder beyond tightening vertical rhythm
- No new npm UI libraries
- No full autoplay mission intro on page load
- No 3D / WebGL
- No purple glow, cream-serif, or broadsheet aesthetics
- No Portfolio-Rough edits; no Simulink/MATLAB export changes

## Direction (chosen)

| Decision | Choice |
|----------|--------|
| Audience | Portfolio / recruiters — atmosphere and wow, stay credible |
| First impression | Strong branded story (name + project), then mission |
| Fold strategy | Compact branded hero so **brand + start of telemetry** share the first viewport |
| Motion level | Noticeable presence (path draw-in, aircraft intent, readout feedback) with `prefers-reduced-motion` fallback |

## First viewport (hero)

### Layout

- Remove / sharply reduce top dead space:
  - Lower `main` `padding-block` top
  - Replace hero top padding `clamp(2rem, 10vh, 4.5rem)` with a tight value (e.g. `var(--space-4)`–`var(--space-5)`)
  - Drop or greatly reduce hero `min-height` so the hero no longer consumes ~72vh
- Keep two-column desktop composition: copy left, mission concept right; stack on mobile with concept after copy
- Gap between hero and mission section tightened so telemetry heading + meta chips are visible on a typical laptop viewport (~900–1080px tall) after load

### Content hierarchy

1. **Brand signal (hero-level):** Two-line or single-line brand block at display weight: **Vraj Patel** and **AER1202 · Path & approach autopilot** (project name stays the page brand; personal name is equally visible — not a tiny eyebrow)
2. **One headline:** Keep “LQT guidance that flies the mission” unless a denser fold needs a slightly shorter variant with the same meaning
3. **One short lede**
4. **CTA group:** Play mission (amber) · Report (PDF) · GitHub — keep icon + label pattern
5. **Mission concept preview** (right): smaller vertical budget than today; path draws in on load; click still plays mission

### Branding rule

After removing nav (there is none), the first viewport must still read as **this project / this person** — not a generic aerospace template. Brand text stays large; headline must not overpower the brand line.

## Mission telemetry

- Keep scrubber, ground track, altitude panel, phase caption, readouts — same data wiring
- Tighten vertical spacing from hero into the mission section (section gap / section-head margin)
- Meta chips remain a compact flight-card row (samples, duration, plant, exported)
- Move `id="mission"` from the scrubber container onto the **mission `<section>`** so Play scrolls to the heading + meta, not mid-scrubber
- Hero **Play mission** keeps `scrollIntoView({ behavior: 'smooth', block: 'start' })` on `#mission` then `playback.play()`

## Motion inventory (noticeable presence)

| Motion | Trigger | Behavior |
|--------|---------|----------|
| Hero enter | Load | Existing short enter fade; keep subtle |
| Concept path draw-in | Load | SVG path stroke draws / fades onto mission concept; reduced-motion → static final state |
| Aircraft trail | Playback | Keep / refine short fading trail on marker |
| Phase crossfade | Phase change | Keep phase label animate-in |
| Readout pulse | Meaningful value change during play | Light opacity/brightness pulse on changed readout cells — not constant flicker |
| How-it-works reveal | Scroll | Keep staggered fade-up |
| Telemetry section enter | Load / scroll | Slight enter polish only; do not delay interactivity |

All gated behind `prefers-reduced-motion: reduce` (disable or snap to end state).

## Lower page

- **How it works:** Same three beats; tighten spacing; keep scroll reveal
- **Results gallery:** Keep lightbox; slightly stronger hover/zoom cue; quieter frames so plots read as evidence
- **Footer:** Keep identity + Portfolio / GitHub / email + colophon; density polish only

## Visual system

- Keep existing dark slate + amber `--signal` tokens, Bricolage + IBM Plex, sharp `--radius`
- Atmosphere: deepen existing radial washes + grid/noise; no new color theme
- Cards only where they already wrap interactive panels (scrubber, track, altitude); no new card farm in the hero

## File touch list (expected)

| Path | Change |
|------|--------|
| `showcase/src/styles/global.css` | Fold padding/min-height, section gaps, motion CSS |
| `showcase/src/styles/tokens.css` | Only if new spacing/motion tokens needed |
| `showcase/src/components/Hero.tsx` | Brand hierarchy copy structure |
| `showcase/src/components/MissionConcept.tsx` | Path draw-in animation hooks |
| `showcase/src/App.tsx` | Mission `id`, spacing structure if needed; scroll/play polish |
| `showcase/src/components/MissionScrubber.tsx` | Readout pulse hooks if not CSS-only |
| `showcase/src/components/HowItWorks.tsx` / `ResultsGallery.tsx` / `SiteFooter.tsx` | Light polish only |

## Success criteria

1. On a ~1080p laptop viewport at default zoom, **no large empty band** above brand text on load
2. On a ~1080p laptop at default zoom, **Mission telemetry** heading and meta chips are visible in the first viewport without scrolling
3. First viewport reads as a branded portfolio mission brief, then demo
4. Motion is noticeable and intentional; reduced-motion users get a static but complete UI
5. Mission play/seek/panels still work; no data-layer regressions

## Out of scope follow-ups

- Autoplay full mission on load
- Sticky mini HUD / live status strip
- Rewriting PDF or regenerating MATLAB figures
- Hosting / deploy pipeline changes
