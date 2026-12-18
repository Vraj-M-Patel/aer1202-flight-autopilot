import { act, render, screen } from '@testing-library/react'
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

function readout(label: string): HTMLElement {
  const el = screen.getByText(label).closest('.readout')
  if (!el) throw new Error(`missing readout ${label}`)
  return el as HTMLElement
}

describe('MissionScrubber readouts', () => {
  const props = {
    data,
    t: 0,
    duration: 10,
    playing: true,
    onSeek: vi.fn(),
    onToggle: vi.fn(),
  }

  it('marks a readout when its displayed value changes', () => {
    const { rerender } = render(<MissionScrubber {...props} sample={sample({ h: 100 })} />)
    rerender(<MissionScrubber {...props} sample={sample({ h: 120 })} />)
    expect(readout('Altitude').classList.contains('readout--pulse')).toBe(true)
  })

  it('does not pulse on the first paint', () => {
    render(<MissionScrubber {...props} sample={sample({ h: 100 })} />)
    expect(readout('Altitude').classList.contains('readout--pulse')).toBe(false)
    expect(readout('Distance').classList.contains('readout--pulse')).toBe(false)
  })

  it('keeps each pulsed readout for 280ms when another value changes', () => {
    vi.useFakeTimers()
    try {
      const { rerender } = render(<MissionScrubber {...props} sample={sample({ k: 1, dist: 0 })} />)
      rerender(<MissionScrubber {...props} sample={sample({ k: 2, dist: 0 })} />)
      rerender(<MissionScrubber {...props} sample={sample({ k: 2, dist: 10 })} />)
      expect(readout('Segment').classList.contains('readout--pulse')).toBe(true)
      expect(readout('Distance').classList.contains('readout--pulse')).toBe(true)

      act(() => {
        vi.advanceTimersByTime(279)
      })
      expect(readout('Segment').classList.contains('readout--pulse')).toBe(true)
      expect(readout('Distance').classList.contains('readout--pulse')).toBe(true)

      act(() => {
        vi.advanceTimersByTime(1)
      })
      expect(readout('Segment').classList.contains('readout--pulse')).toBe(false)
      expect(readout('Distance').classList.contains('readout--pulse')).toBe(false)
    } finally {
      vi.useRealTimers()
    }
  })

  it('ignores further changes for an id until its 280ms window ends', () => {
    vi.useFakeTimers()
    try {
      const { rerender } = render(<MissionScrubber {...props} sample={sample({ h: 100 })} />)
      const initial = screen.getByText('100.0 m')
      rerender(<MissionScrubber {...props} sample={sample({ h: 120 })} />)
      const pulsed = screen.getByText('120.0 m')
      expect(pulsed).not.toBe(initial)
      expect(readout('Altitude').classList.contains('readout--pulse')).toBe(true)

      act(() => {
        vi.advanceTimersByTime(200)
      })
      rerender(<MissionScrubber {...props} sample={sample({ h: 140 })} />)
      const held = screen.getByText('140.0 m')
      expect(held).toBe(pulsed)
      expect(readout('Altitude').classList.contains('readout--pulse')).toBe(true)

      act(() => {
        vi.advanceTimersByTime(80)
      })
      expect(readout('Altitude').classList.contains('readout--pulse')).toBe(false)

      rerender(<MissionScrubber {...props} sample={sample({ h: 160 })} />)
      expect(screen.getByText('160.0 m')).not.toBe(held)
      expect(readout('Altitude').classList.contains('readout--pulse')).toBe(true)
    } finally {
      vi.useRealTimers()
    }
  })
})
