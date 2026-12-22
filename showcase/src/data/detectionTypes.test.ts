import { describe, expect, it } from 'vitest'
import { isDetectionData } from './detectionTypes'
import { sampleDetection } from './sampleDetection'

describe('isDetectionData', () => {
  it('accepts sampleDetection', () => {
    expect(isDetectionData(sampleDetection)).toBe(true)
  })

  it('rejects missing meta timing fields', () => {
    const bad = structuredClone(sampleDetection)
    // @ts-expect-error intentional
    delete bad.meta.t_detect_s
    expect(isDetectionData(bad)).toBe(false)
  })

  it('rejects mismatched series lengths', () => {
    const bad = structuredClone(sampleDetection)
    bad.fault_flag = [0]
    expect(isDetectionData(bad)).toBe(false)
  })

  it('rejects empty series', () => {
    expect(isDetectionData({ ...sampleDetection, t: [], residual_deg: [], fault_flag: [] })).toBe(false)
  })
})
