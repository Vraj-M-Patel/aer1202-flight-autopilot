import { describe, expect, it } from 'vitest'
import { missionPhase } from './missionPhase'
import type { MissionSample } from '../data/missionTypes'

const base: MissionSample = {
  t: 0,
  n: 0,
  e: 0,
  h: 700,
  y: 0,
  phi: 0,
  k: 1,
  dist: 0,
}

describe('missionPhase', () => {
  it('labels outbound cruise', () => {
    expect(missionPhase({ ...base, k: 1, h: 700 })).toBe('Outbound leg')
  })

  it('labels coordinated turns by bank', () => {
    expect(missionPhase({ ...base, k: 2, phi: 0.3, h: 500 })).toMatch(/Coordinated turn/)
  })

  it('labels final approach by altitude', () => {
    expect(missionPhase({ ...base, h: 20, k: 3 })).toBe('Final approach')
  })
})
