import type { MissionData } from '../data/missionTypes'

export function dataExtent(data: MissionData) {
  let minE = Infinity
  let maxE = -Infinity
  let minN = Infinity
  let maxN = -Infinity
  for (const w of data.waypoints) {
    minE = Math.min(minE, w.e)
    maxE = Math.max(maxE, w.e)
    minN = Math.min(minN, w.n)
    maxN = Math.max(maxN, w.n)
  }
  for (const s of data.samples) {
    minE = Math.min(minE, s.e)
    maxE = Math.max(maxE, s.e)
    minN = Math.min(minN, s.n)
    maxN = Math.max(maxN, s.n)
  }
  return { minE, maxE, minN, maxN }
}

/** Equal-scale map bounds (1 m East = 1 m North on screen). */
export function equalBounds(data: MissionData, viewW: number, viewH: number) {
  const { minE, maxE, minN, maxN } = dataExtent(data)
  const spanE = Math.max(maxE - minE, 1)
  const spanN = Math.max(maxN - minN, 1)
  const pad = 0.12 * Math.max(spanE, spanN)

  const midE = (minE + maxE) / 2
  const midN = (minN + maxN) / 2
  let halfE = spanE / 2 + pad
  let halfN = spanN / 2 + pad

  const mPerPx = Math.max((2 * halfE) / viewW, (2 * halfN) / viewH)
  halfE = (mPerPx * viewW) / 2
  halfN = (mPerPx * viewH) / 2

  return {
    minE: midE - halfE,
    maxE: midE + halfE,
    minN: midN - halfN,
    maxN: midN + halfN,
    mPerPx,
  }
}

export function altitudeColor(h: number, hMin: number, hMax: number): string {
  const u = hMax > hMin ? (h - hMin) / (hMax - hMin) : 0
  // low → amber, mid → steel, high → cool cyan (readable on dark charts)
  const stops = [
    { t: 0, c: [224, 160, 69] },
    { t: 0.45, c: [111, 151, 179] },
    { t: 1, c: [168, 214, 230] },
  ]
  let a = stops[0]
  let b = stops[stops.length - 1]
  for (let i = 0; i < stops.length - 1; i++) {
    if (u >= stops[i].t && u <= stops[i + 1].t) {
      a = stops[i]
      b = stops[i + 1]
      break
    }
  }
  const span = b.t - a.t || 1
  const v = (u - a.t) / span
  const r = Math.round(a.c[0] + (b.c[0] - a.c[0]) * v)
  const g = Math.round(a.c[1] + (b.c[1] - a.c[1]) * v)
  const bl = Math.round(a.c[2] + (b.c[2] - a.c[2]) * v)
  return `rgb(${r},${g},${bl})`
}

export function downsample<T>(items: T[], maxN: number): T[] {
  if (items.length <= maxN) return items
  const out: T[] = []
  const step = (items.length - 1) / (maxN - 1)
  for (let i = 0; i < maxN; i++) {
    out.push(items[Math.round(i * step)])
  }
  return out
}
