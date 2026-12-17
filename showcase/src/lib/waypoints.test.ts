import { describe, expect, it } from 'vitest'
import { buildSampleMission } from '../data/sampleMission'
import { litWaypointIndices } from './waypoints'

describe('litWaypointIndices', () => {
  it('lights WP1 at start and more WPs as mission advances', () => {
    const data = buildSampleMission()
    const start = data.samples[0]
    const mid = data.samples[Math.floor(data.samples.length * 0.55)]
    const end = data.samples[data.samples.length - 1]

    expect(litWaypointIndices(data, start)[0]).toBe(true)
    expect(litWaypointIndices(data, mid).filter(Boolean).length).toBeGreaterThan(1)
    expect(litWaypointIndices(data, end).every(Boolean)).toBe(true)
  })
})
