import type { MissionData, MissionSample } from '../data/missionTypes'

/** Screen heading (deg): 0 = up on the SVG map. */
export function screenHeadingDeg(
  data: MissionData,
  sample: MissionSample,
  sx: (e: number) => number,
  sy: (n: number) => number,
): number {
  const { samples } = data
  if (samples.length < 2) return 0

  let i = 0
  for (let k = 0; k < samples.length; k++) {
    if (samples[k].t <= sample.t) i = k
    else break
  }

  const a = samples[Math.max(0, i - 1)]
  const b = samples[Math.min(samples.length - 1, i + 1)]
  const dx = sx(b.e) - sx(a.e)
  const dy = sy(b.n) - sy(a.n)
  if (Math.hypot(dx, dy) < 1e-6) return 0

  // Aircraft nose drawn toward -Y; align with screen velocity.
  return (Math.atan2(dy, dx) * 180) / Math.PI + 90
}
