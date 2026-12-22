// showcase/src/App.test.tsx
import { render, screen, waitFor } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import App from './App'
import { sampleDetection } from './data/sampleDetection'
import { sampleHunting } from './data/sampleHunting'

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

describe('App hunting section', () => {
  beforeEach(() => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockImplementation((url: string) => {
        const u = String(url)
        if (u.includes('hunting')) {
          return Promise.resolve({ ok: true, json: async () => sampleHunting })
        }
        return Promise.resolve({ ok: true, json: async () => sampleMission })
      }),
    )
  })
  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('renders section#hunting with Rudder hunting heading', async () => {
    const { container } = render(<App />)
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /Rudder hunting/i })).toBeInTheDocument()
    })
    expect(container.querySelector('section#hunting')).toBeTruthy()
  })
})

describe('App detection section', () => {
  beforeEach(() => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockImplementation((url: string) => {
        const u = String(url)
        if (u.includes('detection')) {
          return Promise.resolve({ ok: true, json: async () => sampleDetection })
        }
        if (u.includes('hunting')) {
          return Promise.resolve({ ok: true, json: async () => sampleHunting })
        }
        return Promise.resolve({ ok: true, json: async () => sampleMission })
      }),
    )
  })
  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('renders section#detection with Fault detection heading', async () => {
    const { container } = render(<App />)
    await waitFor(() => {
      expect(screen.getByRole('heading', { name: /Fault detection/i })).toBeInTheDocument()
    })
    expect(container.querySelector('section#detection')).toBeTruthy()
  })
})
