// showcase/src/components/FaultDetection.test.tsx
import { act, render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { sampleDetection } from '../data/sampleDetection'
import { FaultDetection } from './FaultDetection'

afterEach(() => {
  vi.unstubAllGlobals()
})

describe('FaultDetection', () => {
  it('renders heading and B777 detection copy', () => {
    render(<FaultDetection data={sampleDetection} />)
    expect(screen.getByRole('heading', { name: /Fault detection/i })).toBeInTheDocument()
    // "residual monitor" is unique to the copy paragraph (SVG label is "residual (deg)")
    expect(screen.getByText(/residual monitor/i)).toBeInTheDocument()
    // Q3(c) residual is measured vs predicted rudder position, not sideslip
    expect(screen.getByText(/rudder/i)).toBeInTheDocument()
    expect(screen.queryByText(/sideslip/i)).toBeNull()
  })

  it('shows timing meta via .detection-meta region (t0=10 s, t_detect=12 s, delay=2 s)', () => {
    render(<FaultDetection data={sampleDetection} />)
    const metaEl = document.querySelector('.detection-meta') as HTMLElement
    expect(metaEl).toBeTruthy()
    // Assert values scoped to the meta dl — not loose text across the whole section
    expect(within(metaEl).getByText('10 s')).toBeInTheDocument()
    expect(within(metaEl).getByText('12 s')).toBeInTheDocument()
    expect(within(metaEl).getByText('2 s')).toBeInTheDocument()
  })

  it('uses one Play detection control and a time scrubber, with no Replay button', async () => {
    const user = userEvent.setup()
    render(<FaultDetection data={sampleDetection} />)
    expect(screen.getByRole('button', { name: /Play detection/i })).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: /Replay/i })).toBeNull()
    const scrubber = document.querySelector('#detection input[type="range"]') as HTMLInputElement | null
    expect(scrubber).toBeTruthy()
    await user.click(screen.getByRole('button', { name: /Play detection/i }))
    expect(screen.getByRole('button', { name: /Pause/i })).toBeInTheDocument()
  })

  it('renders section#detection.detection-section with required class children', () => {
    render(<FaultDetection data={sampleDetection} />)
    expect(document.querySelector('section#detection.detection-section')).toBeTruthy()
    expect(document.querySelector('.detection-head')).toBeTruthy()
    expect(document.querySelector('.detection-scrubber')).toBeTruthy()
    expect(document.querySelector('.detection-plots')).toBeTruthy()
    expect(document.querySelector('.detection-meta')).toBeTruthy()
  })

  it('shows no-false-alarm copy when false_alarm_fault_free is false', () => {
    // Export stores MATLAB false_alarm (true = alarm tripped). false → clean run.
    render(<FaultDetection data={sampleDetection} />)
    const metaEl = document.querySelector('.detection-meta') as HTMLElement
    expect(metaEl.textContent?.toLowerCase()).toMatch(/no false alarm/)
    expect(metaEl.textContent?.toLowerCase()).not.toMatch(/false alarm present/)
  })

  it('shows false-alarm-present copy when false_alarm_fault_free is true', () => {
    const alarmed = {
      ...sampleDetection,
      meta: { ...sampleDetection.meta, false_alarm_fault_free: true },
    }
    render(<FaultDetection data={alarmed} />)
    const metaEl = document.querySelector('.detection-meta') as HTMLElement
    expect(metaEl.textContent?.toLowerCase()).toMatch(/false alarm present/)
  })

  it('omits false-alarm line when false_alarm_fault_free is absent', () => {
    const noFaData = {
      ...sampleDetection,
      meta: { ...sampleDetection.meta, false_alarm_fault_free: undefined },
    }
    render(<FaultDetection data={noFaData} />)
    const metaEl = document.querySelector('.detection-meta')
    expect(metaEl).toBeTruthy()
    // "fault-free" text should not appear in meta row
    expect(metaEl!.textContent?.toLowerCase()).not.toMatch(/fault.free/)
  })

  it('Play detection restarts from the start after the run finishes', async () => {
    const user = userEvent.setup()
    let capturedRaf: ((ts: number) => void) | null = null
    vi.stubGlobal('requestAnimationFrame', (cb: (ts: number) => void) => {
      capturedRaf = cb
      return 1
    })
    vi.stubGlobal('cancelAnimationFrame', vi.fn())

    render(<FaultDetection data={sampleDetection} />)
    await user.click(screen.getByRole('button', { name: /Play detection/i }))
    expect(capturedRaf).not.toBeNull()

    act(() => {
      capturedRaf!(0)
    })
    act(() => {
      capturedRaf!(2500)
    })

    expect(screen.getByRole('button', { name: /Play detection/i })).toBeInTheDocument()

    await user.click(screen.getByRole('button', { name: /Play detection/i }))
    expect(capturedRaf).not.toBeNull()
    act(() => {
      capturedRaf!(3000)
    })

    const polyline = document.querySelector(
      '[data-testid="detection-residual-polyline"]',
    ) as SVGPolylineElement | null
    expect(polyline).toBeTruthy()
    const pts = (polyline!.getAttribute('points') ?? '').trim().split(/\s+/).filter(Boolean)
    expect(pts.length).toBeLessThan(sampleDetection.t.length)
  })

  it('reduced-motion: instant full reveal — polyline has all points, declare meta visible', async () => {
    const user = userEvent.setup()
    // Override matchMedia to report prefers-reduced-motion: reduce
    const origMatchMedia = window.matchMedia
    window.matchMedia = vi.fn().mockImplementation((q: string) => ({
      matches: q.includes('reduce'),
      media: q,
      onchange: null,
      addListener: vi.fn(),
      removeListener: vi.fn(),
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
      dispatchEvent: vi.fn(),
    }))

    render(<FaultDetection data={sampleDetection} />)
    await user.click(screen.getByRole('button', { name: /Play detection/i }))

    // Reduced motion → tReveal stays null → full series rendered
    const polyline = document.querySelector(
      '[data-testid="detection-residual-polyline"]',
    ) as SVGPolylineElement | null
    expect(polyline).toBeTruthy()
    const pts = (polyline!.getAttribute('points') ?? '').trim().split(/\s+/).filter(Boolean)
    // sampleDetection.t has 5 entries → 5 "x,y" pairs
    expect(pts).toHaveLength(sampleDetection.t.length)

    // Declare meta (t_detect = 12 s) always visible even after instant reveal
    const metaEl = document.querySelector('.detection-meta') as HTMLElement
    expect(within(metaEl).getByText('12 s')).toBeInTheDocument()

    // Restore
    window.matchMedia = origMatchMedia
  })

  it('light reveal: one rAF frame mid-play shows partial residual polyline points', async () => {
    const user = userEvent.setup()
    let capturedRaf: ((ts: number) => void) | null = null
    vi.stubGlobal('requestAnimationFrame', (cb: (ts: number) => void) => {
      capturedRaf = cb
      return 1
    })
    vi.stubGlobal('cancelAnimationFrame', vi.fn())

    render(<FaultDetection data={sampleDetection} />)
    await user.click(screen.getByRole('button', { name: /Play detection/i }))

    // startPlay captured the rAF callback; fire one frame at ts=0
    // → elapsed=0, frac=0, tReveal=tStart=9 → only index 0 visible
    expect(capturedRaf).not.toBeNull()
    act(() => {
      capturedRaf!(0)
    })

    const polyline = document.querySelector(
      '[data-testid="detection-residual-polyline"]',
    ) as SVGPolylineElement | null
    expect(polyline).toBeTruthy()
    const pts = (polyline!.getAttribute('points') ?? '').trim().split(/\s+/).filter(Boolean)
    // Mid-play: fewer than the full 5 points (at tReveal=9, only 1 point visible)
    expect(pts.length).toBeLessThan(sampleDetection.t.length)
  })

  it('zooms the time axis to the detection window for a 0–90 s export', () => {
    const long = {
      ...sampleDetection,
      meta: {
        ...sampleDetection.meta,
        t0_s: 10,
        t_detect_s: 10.43,
        detection_delay_s: 0.43,
      },
      t: [0, 9, 10, 10.43, 12, 15, 20, 90],
      residual_deg: [0.05, 0.08, 0.12, 0.55, 0.7, 0.9, 1.2, 2.2],
      fault_flag: [0, 0, 0, 1, 1, 1, 1, 1],
    }
    render(<FaultDetection data={long} />)
    const svg = document.querySelector('#detection svg[aria-label="Residual (deg) vs time"]') as SVGSVGElement
    const tickText = [...svg.querySelectorAll('text')].map((el) => el.textContent ?? '')
    // MATLAB Q3(c) uses xlim ~[9, 15]; full-run 0 and 90 must not be the axis ends
    expect(tickText).toContain('9.0')
    expect(tickText).toContain('15.0')
    expect(tickText.filter((s) => s === '0' || s === '0.0')).toHaveLength(0)
    expect(tickText.filter((s) => s === '90' || s === '90.0')).toHaveLength(0)
    // Unit label sits on its own row (not colliding with the last time tick)
    expect(tickText).toContain('t (s)')
  })
})
