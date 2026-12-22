import type { HuntingCase } from '../data/huntingTypes'

export function peakAbs(series: number[]): number {
  let m = 0
  for (const v of series) {
    const a = Math.abs(v)
    if (a > m) m = a
  }
  return m
}

export function casePeaks(c: HuntingCase): { peakBetaDeg: number; peakNy: number } {
  return { peakBetaDeg: peakAbs(c.beta_deg), peakNy: peakAbs(c.ny) }
}
