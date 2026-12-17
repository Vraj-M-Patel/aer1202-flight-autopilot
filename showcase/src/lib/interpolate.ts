import type { MissionData, MissionSample } from '../data/missionTypes'

function lerp(a: number, b: number, u: number): number {
  return a + (b - a) * u
}

function lerpSample(a: MissionSample, b: MissionSample, u: number): MissionSample {
  return {
    t: lerp(a.t, b.t, u),
    n: lerp(a.n, b.n, u),
    e: lerp(a.e, b.e, u),
    h: lerp(a.h, b.h, u),
    y: lerp(a.y, b.y, u),
    phi: lerp(a.phi, b.phi, u),
    k: u < 1 ? a.k : b.k,
    dist: lerp(a.dist, b.dist, u),
  }
}

export function missionDuration(data: MissionData): number {
  const last = data.samples[data.samples.length - 1]
  return last ? last.t : 0
}

export function interpolateMission(data: MissionData, t: number): MissionSample {
  const { samples } = data
  if (samples.length === 0) {
    return { t: 0, n: 0, e: 0, h: 0, y: 0, phi: 0, k: 1, dist: 0 }
  }

  const first = samples[0]
  const last = samples[samples.length - 1]
  if (t <= first.t) return { ...first }
  if (t >= last.t) return { ...last }

  let lo = 0
  let hi = samples.length - 1
  while (hi - lo > 1) {
    const mid = (lo + hi) >> 1
    if (samples[mid].t <= t) lo = mid
    else hi = mid
  }

  const a = samples[lo]
  const b = samples[hi]
  const span = b.t - a.t
  const u = span === 0 ? 0 : (t - a.t) / span
  return lerpSample(a, b, u)
}
