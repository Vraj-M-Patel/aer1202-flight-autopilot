import { describe, expect, it } from 'vitest'
import type { MissionData } from '../data/missionTypes'
import { interpolateMission, missionDuration } from './interpolate'

const data: MissionData = {
  waypoints: [
    { n: 0, e: 0 },
    { n: 2000, e: 0 },
  ],
  samples: [
    { t: 0, n: 0, e: 0, h: 700, y: 0, phi: 0, k: 1, dist: 0 },
    { t: 10, n: 100, e: 0, h: 690, y: 5, phi: 0.1, k: 1, dist: 100 },
  ],
}

describe('interpolateMission', () => {
  it('returns exact sample at endpoints', () => {
    expect(interpolateMission(data, 0).n).toBe(0)
    expect(interpolateMission(data, 10).h).toBe(690)
  })

  it('linearly interpolates midpoints', () => {
    const s = interpolateMission(data, 5)
    expect(s.n).toBeCloseTo(50)
    expect(s.h).toBeCloseTo(695)
  })

  it('clamps outside range', () => {
    expect(interpolateMission(data, -1).t).toBe(0)
    expect(interpolateMission(data, 99).t).toBe(10)
  })
})

describe('missionDuration', () => {
  it('returns last sample time', () => {
    expect(missionDuration(data)).toBe(10)
  })
})
