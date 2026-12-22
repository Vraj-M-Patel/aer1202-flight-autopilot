import { describe, expect, it } from 'vitest'
import { endIndexAtTime, revealProgress } from './detectionReveal'

describe('detectionReveal', () => {
  it('endIndexAtTime returns last index at or before tReveal', () => {
    expect(endIndexAtTime([9, 10, 11, 12, 13], 12)).toBe(3)
    expect(endIndexAtTime([9, 10, 11, 12, 13], 8)).toBe(0)
    expect(endIndexAtTime([9, 10, 11, 12, 13], 99)).toBe(4)
  })

  it('revealProgress is 0 before start and 1 at/after tDetect', () => {
    expect(revealProgress(10, 12, 9)).toBe(0)
    expect(revealProgress(10, 12, 12)).toBe(1)
    expect(revealProgress(10, 12, 11)).toBeCloseTo(0.5, 5)
  })
})
