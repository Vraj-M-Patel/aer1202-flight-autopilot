import { describe, expect, it } from 'vitest'
import { sampleHunting } from '../data/sampleHunting'
import { casePeaks, peakAbs } from './huntingPeaks'

describe('huntingPeaks', () => {
  it('peakAbs returns max absolute value', () => {
    expect(peakAbs([-2, 0.5, 1.5])).toBe(2)
  })

  it('casePeaks uses beta_deg and ny', () => {
    const p = casePeaks(sampleHunting.cases[0])
    expect(p.peakBetaDeg).toBe(1.2)
    expect(p.peakNy).toBe(0.08)
  })
})
