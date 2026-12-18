# Showcase Portfolio Mission Brief — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Compact the first viewport so brand + Mission telemetry share the fold, strengthen the portfolio brand hierarchy, and add noticeable (but credible) motion without touching mission math.

**Architecture:** CSS layout/fold fixes + small React markup/animation hooks on the existing Vite showcase. Path draw-in via SVG `pathLength` + CSS; readout pulse via keyed class on display strings; `#mission` moves to the section. No new dependencies.

**Tech Stack:** React 19 · TypeScript · CSS custom properties · Vitest + Testing Library (existing)

## Global Constraints

- Spec: `docs/superpowers/specs/2026-12-17-showcase-portfolio-mission-brief.md`
- Do not change `useMissionPlayback`, interpolate/heading/mapScale/waypoints/`missionPhase` logic, or `mission.json`
- Do not change `links.ts` URLs
- No new npm UI libraries
- Keep dark slate + amber `--signal`; no purple glow / cream-serif / broadsheet looks
- Gate new animations behind `prefers-reduced-motion: reduce`
- Skip `git commit` steps unless the user explicitly asks to commit

## File map

| Path | Responsibility |
|------|----------------|
| `showcase/src/styles/global.css` | Fold padding/min-height, section gaps, path-draw + readout-pulse CSS, reduced-motion, light lower-page polish |
| `showcase/src/styles/tokens.css` | Only if a new spacing token is needed (prefer existing `--space-*`) |
| `showcase/src/components/Hero.tsx` | Brand block: Vraj Patel + AER1202 project at brand weight |
| `showcase/src/App.tsx` | `id="mission"` on mission `<section>` |
| `showcase/src/components/MissionScrubber.tsx` | Remove `id="mission"`; optional readout pulse class |
| `showcase/src/components/MissionConcept.tsx` | Flown-path draw-in classes / `pathLength` |
| `showcase/src/components/HowItWorks.tsx` | No logic change unless spacing class needed |
| `showcase/src/components/ResultsGallery.tsx` | Light hover cue only if CSS class already present |
| `showcase/src/App.test.tsx` | Create: `#mission` on section; brand hierarchy smoke |
| `showcase/src/components/Hero.test.tsx` | Create: brand structure |

---

### Task 1: Move `#mission` to the section + brand hierarchy tests

**Files:**
- Create: `showcase/src/components/Hero.test.tsx`
- Create: `showcase/src/App.test.tsx`
- Modify: `showcase/src/components/Hero.tsx`
- Modify: `showcase/src/App.tsx` (mission section `id`)
- Modify: `showcase/src/components/MissionScrubber.tsx` (remove scrubber `id`)

**Interfaces:**
- Consumes: existing `Hero` props `{ onPlayMission, playDisabled? }`
- Produces: DOM with brand name + project brand; `#mission` on `<section class="mission-section">`

- [ ] **Step 1: Write failing Hero brand test**

```tsx
// showcase/src/components/Hero.test.tsx
import { render, screen } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'
import { Hero } from './Hero'

describe('Hero', () => {
  it('shows personal name and project brand at brand weight', () => {
    render(<Hero onPlayMission={vi.fn()} />)
    expect(screen.getByText(/Vraj Patel/i)).toBeInTheDocument()
    expect(screen.getByText(/AER1202/i)).toBeInTheDocument()
    expect(screen.getByRole('heading', { level: 1, name: /LQT guidance that flies the mission/i })).toBeInTheDocument()
  })
})
```

- [ ] **Step 2: Run Hero test — expect fail**

Run (from `showcase/`):

```bash
npm test -- src/components/Hero.test.tsx
```

Expected: FAIL — `Vraj Patel` not found (current brand is only `AER1202 · Path & approach autopilot`).

- [ ] **Step 3: Update Hero brand markup**

Replace the single `.brand` paragraph with a brand block (keep CTAs and concept button unchanged):

```tsx
<div className="hero-copy">
  <div className="brand-block">
    <p className="brand brand-name">Vraj Patel</p>
    <p className="brand brand-project">AER1202 · Path &amp; approach autopilot</p>
  </div>
  <h1>LQT guidance that flies the mission</h1>
  {/* lede + actions unchanged */}
</div>
```

- [ ] **Step 4: Re-run Hero test — expect pass**

```bash
npm test -- src/components/Hero.test.tsx
```

Expected: PASS

- [ ] **Step 5: Write failing App `#mission` test**

```tsx
// showcase/src/App.test.tsx
import { render, screen, waitFor } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import App from './App'

const sampleMission = {
  meta: { source: 'test', exported: '2026-12-17T00:00:00.000Z' },
  waypoints: [
    { n: 0, e: 0 },
    { n: 100, e: 0 },
  ],
  samples: [
    { t: 0, n: 0, e: 0, h: 100, y: 0, phi: 0, k: 1, dist: 0 },
  ],
}

describe('App mission anchor', () => {
  beforeEach(() => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValue({
        ok: true,
        json: async () => sampleMission,
      }),
    )
  })
  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('puts id=mission on the mission section, not the scrubber', async () => {
    const { container } = render(<App />)
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /Mission telemetry/i })).toBeInTheDocument()
    })
    const section = container.querySelector('section#mission.mission-section')
    expect(section).toBeTruthy()
    expect(container.querySelector('.scrubber#mission')).toBeNull()
  })
})
```

If `MissionSample` / `MissionData` field names differ, open `showcase/src/data/missionTypes.ts` and match the fixture exactly (required keys only). If fetch never settles in CI, keep the stub as above.

- [ ] **Step 6: Run App test — expect fail**

```bash
npm test -- src/App.test.tsx
```

Expected: FAIL — `#mission` is on `.scrubber` today (`MissionScrubber.tsx`), not on the section.

- [ ] **Step 7: Move `id="mission"`**

In `App.tsx`, change:

```tsx
<section className="mission-section" aria-labelledby="mission-h">
```

to:

```tsx
<section id="mission" className="mission-section" aria-labelledby="mission-h">
```

In `MissionScrubber.tsx`, change:

```tsx
<div className="scrubber" id="mission">
```

to:

```tsx
<div className="scrubber">
```

`playMission` in `App.tsx` already uses `getElementById('mission')` — no change needed.

- [ ] **Step 8: Re-run App + Hero tests — expect pass**

```bash
npm test -- src/App.test.tsx src/components/Hero.test.tsx
```

Expected: PASS

- [ ] **Step 9: Commit (only if user asked)**

```bash
git add showcase/src/components/Hero.tsx showcase/src/components/Hero.test.tsx showcase/src/App.tsx showcase/src/App.test.tsx showcase/src/components/MissionScrubber.tsx
git commit -m "Move mission anchor to section and strengthen hero brand."
```

---

### Task 2: Compact the first fold (CSS)

**Files:**
- Modify: `showcase/src/styles/global.css` (`.main` / `main`, `.hero`, `.brand*`, mobile overrides, mission gap)
- Modify: `showcase/src/styles/tokens.css` only if you introduce a new token (prefer not to)

**Interfaces:**
- Consumes: Hero `.brand-block` / `.brand-name` / `.brand-project` from Task 1
- Produces: Tighter fold so telemetry heading + meta peek into ~1080p viewport

- [ ] **Step 1: Tighten `main` and `.hero` spacing**

In `showcase/src/styles/global.css`, update:

```css
main {
  width: min(100% - 2rem, var(--max));
  margin-inline: auto;
  padding-block: var(--space-4) var(--space-8); /* was var(--space-6) top */
  display: grid;
  gap: var(--space-6); /* was var(--space-7); pulls mission closer */
}

.hero {
  position: relative;
  display: grid;
  gap: var(--space-4); /* was var(--space-5) */
  padding-block: var(--space-4) var(--space-4); /* was clamp(2rem, 10vh, 4.5rem) … */
  border-bottom: 1px solid var(--rule);
  min-height: 0; /* remove min(72vh, 36rem) */
  align-items: center;
  animation: enter 600ms cubic-bezier(0.2, 0.8, 0.2, 1) both;
}
```

Keep the `@media (min-width: 900px)` two-column rule; keep mobile `min-height: 0`.

Update the `@media (max-width: 640px)` `main` / `.hero` blocks so they do not reintroduce large top padding:

```css
@media (max-width: 640px) {
  main {
    width: min(100% - 1.25rem, var(--max));
    gap: var(--space-5);
    padding-block: var(--space-3) var(--space-7);
  }

  .hero {
    min-height: 0;
    padding-block: var(--space-3) var(--space-4);
  }
}
```

- [ ] **Step 2: Style brand block + slightly denser hero type**

Add after `.brand { … }` (adjust existing `.brand` so both lines share weight):

```css
.brand-block {
  display: grid;
  gap: 0.15rem;
}

.brand-name,
.brand-project {
  margin: 0;
  font-family: var(--font-display);
  font-weight: 700;
  letter-spacing: -0.02em;
  color: var(--ink);
}

.brand-name {
  font-size: clamp(1.25rem, 2.6vw, 1.55rem);
}

.brand-project {
  font-size: clamp(1.05rem, 2.2vw, 1.3rem);
  color: var(--ink-soft);
}

.hero h1 {
  /* keep existing rules; optionally nudge max size down one step for denser fold */
  font-size: clamp(1.85rem, 4.8vw, 2.85rem);
}

.hero-copy {
  display: grid;
  gap: var(--space-4); /* was var(--space-5) */
  align-content: center;
}
```

Remove or leave the old single `.brand { … }` rule only if unused; if kept, ensure it does not fight `.brand-name` / `.brand-project`.

- [ ] **Step 3: Cap concept visual height on desktop**

```css
@media (min-width: 900px) {
  .hero-visual--concept .mission-concept {
    max-height: min(280px, 32vh);
    width: 100%;
    height: auto;
  }
}
```

Keep aspect-ratio behavior; `max-height` + `object-fit` is not needed for SVG if width scales — prefer:

```css
@media (min-width: 900px) {
  .mission-concept {
    max-height: 280px;
  }
}
```

If SVG ignores max-height oddly, wrap is already a button — scaling via `width: 100%` with a shorter viewBox crop is **out of scope**; use CSS `max-height` + `overflow: hidden` on `.hero-visual--concept` only if necessary.

- [ ] **Step 4: Manual fold check**

Run: `npm run dev` in `showcase/`, open `http://localhost:5173/` at ~1440×900 or 1920×1080.

Expected:
- No large empty band above “Vraj Patel”
- “Mission telemetry” + meta chips visible without scrolling

- [ ] **Step 5: Commit (only if user asked)**

```bash
git add showcase/src/styles/global.css
git commit -m "Compact showcase hero so mission telemetry peeks into the fold."
```

---

### Task 3: Mission concept path draw-in

**Files:**
- Modify: `showcase/src/components/MissionConcept.tsx`
- Modify: `showcase/src/styles/global.css`

**Interfaces:**
- Consumes: existing `boxPath` string in `MissionConcept`
- Produces: `.mission-concept-path--draw` on the solid flown path; CSS animation; reduced-motion static

- [ ] **Step 1: Mark the flown path for animation**

On the solid flown path (stroke `#9ec0dc`, width 3), add `pathLength={1}` and class:

```tsx
<path
  className="mission-concept-path--draw"
  d={boxPath}
  pathLength={1}
  fill="none"
  stroke="#9ec0dc"
  strokeWidth="3"
  strokeLinejoin="round"
  strokeLinecap="round"
/>
```

Leave the dashed “desired route” path static (no draw class).

- [ ] **Step 2: Add draw CSS + reduced-motion**

In `global.css`:

```css
.mission-concept-path--draw {
  stroke-dasharray: 1;
  stroke-dashoffset: 1;
  animation: concept-path-draw 1.15s cubic-bezier(0.2, 0.8, 0.2, 1) 120ms forwards;
}

@keyframes concept-path-draw {
  to {
    stroke-dashoffset: 0;
  }
}
```

Inside existing `@media (prefers-reduced-motion: reduce)` block, add:

```css
.mission-concept-path--draw {
  animation: none !important;
  stroke-dashoffset: 0;
}
```

- [ ] **Step 3: Manual check**

Hard-refresh the hero: flown path should draw once. Toggle OS reduced-motion (or DevTools emulate): path appears fully drawn with no animation.

- [ ] **Step 4: Commit (only if user asked)**

```bash
git add showcase/src/components/MissionConcept.tsx showcase/src/styles/global.css
git commit -m "Animate mission concept path draw-in on load."
```

---

### Task 4: Readout pulse during playback

**Files:**
- Modify: `showcase/src/components/MissionScrubber.tsx`
- Modify: `showcase/src/styles/global.css`
- Create: `showcase/src/components/MissionScrubber.test.tsx`

**Interfaces:**
- Consumes: existing `MissionScrubber` props
- Produces: `.readout--pulse` briefly when a readout’s display string changes

- [ ] **Step 1: Write failing pulse-class test**

```tsx
// showcase/src/components/MissionScrubber.test.tsx
import { render, screen } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'
import { MissionScrubber } from './MissionScrubber'
import type { MissionData, MissionSample } from '../data/missionTypes'

const data = {
  waypoints: [
    { n: 0, e: 0 },
    { n: 100, e: 0 },
  ],
  samples: [],
} as unknown as MissionData

function sample(partial: Partial<MissionSample>): MissionSample {
  return {
    t: 0,
    n: 0,
    e: 0,
    h: 100,
    y: 0,
    phi: 0,
    k: 1,
    dist: 0,
    ...partial,
  }
}

describe('MissionScrubber readouts', () => {
  it('marks a readout when its displayed value changes', () => {
    const props = {
      data,
      t: 0,
      duration: 10,
      playing: true,
      onSeek: vi.fn(),
      onToggle: vi.fn(),
    }
    const { rerender } = render(<MissionScrubber {...props} sample={sample({ h: 100 })} />)
    rerender(<MissionScrubber {...props} sample={sample({ h: 120 })} />)
    const altitude = screen.getByText(/Altitude/i).closest('.readout')
    expect(altitude?.classList.contains('readout--pulse')).toBe(true)
  })
})
```

Align `MissionSample` fields with `missionTypes.ts` (drop unknown keys if the cast is enough).

- [ ] **Step 2: Run test — expect fail**

```bash
npm test -- src/components/MissionScrubber.test.tsx
```

Expected: FAIL — no `readout--pulse` class.

- [ ] **Step 3: Implement pulse via display-string keys**

In `MissionScrubber.tsx`, compute display strings, then apply pulse when the string changes using React `key` + CSS animation **or** a tiny `useEffect` + state set of pulsing fields.

Prefer CSS-only with `key` on `<strong>` (already used for phase) **plus** class on the parent when value changes:

```tsx
import { useEffect, useRef, useState } from 'react'

// inside component, after computing values:
const readouts = [
  { id: 'y', label: 'Cross-track y', value: `${fmt(sample.y, 2)} m` },
  { id: 'h', label: 'Altitude', value: `${fmt(sample.h, 1)} m` },
  { id: 'phi', label: 'Bank φ', value: `${fmt((sample.phi * 180) / Math.PI, 1)}°` },
  {
    id: 'k',
    label: 'Segment',
    value: `${sample.k} / ${Math.max(data.waypoints.length - 1, 1)}`,
  },
  { id: 'dist', label: 'Distance', value: `${fmt(sample.dist, 0)} m` },
] as const

const prevRef = useRef<Record<string, string>>({})
const [pulseIds, setPulseIds] = useState<Set<string>>(() => new Set())

useEffect(() => {
  const next = new Set<string>()
  for (const r of readouts) {
    const prev = prevRef.current[r.id]
    if (prev !== undefined && prev !== r.value) next.add(r.id)
    prevRef.current[r.id] = r.value
  }
  if (next.size === 0) return
  setPulseIds(next)
  const id = window.setTimeout(() => setPulseIds(new Set()), 280)
  return () => window.clearTimeout(id)
}, [readouts.map((r) => r.value).join('|')])

// render:
<div className="readouts">
  {readouts.map((r) => (
    <div key={r.id} className={`readout${pulseIds.has(r.id) ? ' readout--pulse' : ''}`}>
      <span>{r.label}</span>
      <strong>{r.value}</strong>
    </div>
  ))}
</div>
```

If the exhaustive-deps lint complains about the joined dependency, extract `const readoutSignature = readouts.map(...).join('|')` and depend on that.

- [ ] **Step 4: Add pulse CSS**

```css
.readout--pulse strong {
  animation: readout-pulse 280ms ease;
}

@keyframes readout-pulse {
  from {
    color: var(--signal);
  }
  to {
    color: var(--ink);
  }
}
```

In reduced-motion media query:

```css
.readout--pulse strong {
  animation: none !important;
}
```

- [ ] **Step 5: Re-run scrubber test — expect pass**

```bash
npm test -- src/components/MissionScrubber.test.tsx
```

Expected: PASS

- [ ] **Step 6: Commit (only if user asked)**

```bash
git add showcase/src/components/MissionScrubber.tsx showcase/src/components/MissionScrubber.test.tsx showcase/src/styles/global.css
git commit -m "Pulse mission readouts when displayed values change."
```

---

### Task 5: Lower-page polish + atmosphere

**Files:**
- Modify: `showcase/src/styles/global.css` (`.how-section` / `.results-section` gaps, gallery hover, body radials if subtle)
- Touch components only if a class name is missing (prefer CSS-only)

**Interfaces:**
- Consumes: existing section class names
- Produces: slightly tighter how/results rhythm; clearer gallery zoom cue; deeper but same-palette atmosphere

- [ ] **Step 1: Tighten how / results vertical rhythm**

Ensure `.how-section` / `.results-section` use the same denser `gap` as mission (already via shared rule). If `main` gap from Task 2 is enough, only reduce `.how-beat` padding slightly:

```css
.how-beat {
  padding: var(--space-3) 0; /* was var(--space-4) 0 */
}
```

- [ ] **Step 2: Stronger gallery zoom cue**

```css
.gallery-zoom-hint {
  opacity: 0.35; /* was 0; always a quiet hint */
}

.gallery-hit:hover .gallery-zoom-hint,
.gallery-hit:focus-visible .gallery-zoom-hint {
  opacity: 1;
}
```

- [ ] **Step 3: Slightly deepen page atmosphere (same palette)**

In `body` background-image, bump amber radial from `0.08` → `0.11` and steel radial from `0.1` → `0.13` — do not add new hues.

- [ ] **Step 4: Manual skim**

Scroll How it works + Results + Footer: still one job per section, no new cards in hero, footer unchanged in structure.

- [ ] **Step 5: Commit (only if user asked)**

```bash
git add showcase/src/styles/global.css
git commit -m "Polish lower showcase sections and deepen atmosphere."
```

---

### Task 6: Verification

**Files:** none new

- [ ] **Step 1: Unit tests**

```bash
cd showcase
npm test
```

Expected: all tests PASS (including new Hero / App / MissionScrubber tests).

- [ ] **Step 2: Lint + build**

```bash
npm run lint
npm run build
```

Expected: lint clean (or only pre-existing warnings); build succeeds.

- [ ] **Step 3: Manual success criteria (spec)**

At ~1920×1080 default zoom:
1. No large empty band above brand
2. Mission telemetry heading + meta chips visible without scrolling
3. Brand reads as Vraj + AER1202 before headline
4. Path draw-in plays once; reduced-motion static
5. Play mission scrolls to section heading and starts playback; scrubber/panels still work

---

## Spec coverage checklist

| Spec requirement | Task |
|------------------|------|
| Remove top dead space / compact hero | Task 2 |
| Brand: Vraj + AER1202 at brand weight | Task 1 |
| Telemetry peeks into first viewport | Task 2 |
| Move `#mission` to section | Task 1 |
| Concept path draw-in | Task 3 |
| Aircraft trail (keep/refine) | Already present — no task unless broken in verify |
| Phase crossfade (keep) | Already present |
| Readout pulse | Task 4 |
| How-it-works reveal (keep) + tighten | Task 5 |
| Results hover cue | Task 5 |
| Footer density polish only | Task 5 (CSS only; structure untouched) |
| Atmosphere deepen, same palette | Task 5 |
| `prefers-reduced-motion` | Tasks 3–4 |
| No mission math / mission.json changes | Global Constraints |
| Success criteria manual check | Task 6 |
