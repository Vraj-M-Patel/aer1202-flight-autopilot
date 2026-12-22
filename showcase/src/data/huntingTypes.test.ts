import { describe, expect, it } from 'vitest'
import { isHuntingData } from './huntingTypes'
import { sampleHunting } from './sampleHunting'

describe('isHuntingData', () => {
  it('accepts sampleHunting', () => {
    expect(isHuntingData(sampleHunting)).toBe(true)
  })

  it('rejects missing cases', () => {
    expect(isHuntingData({ meta: {} })).toBe(false)
  })

  it('rejects case with mismatched series lengths', () => {
    const bad = structuredClone(sampleHunting)
    bad.cases[0].ny = [0]
    expect(isHuntingData(bad)).toBe(false)
  })

  it('rejects unknown case id', () => {
    const bad = structuredClone(sampleHunting)
    // @ts-expect-error intentional
    bad.cases[0].id = 'nope'
    expect(isHuntingData(bad)).toBe(false)
  })
})
