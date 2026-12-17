import type { MissionData, MissionSample } from '../data/missionTypes'

/** Earliest mission time when the flown path is closest to each waypoint. */
function unlockTimes(data: MissionData): number[] {
  return data.waypoints.map((wp) => {
    let bestT = data.samples[0]?.t ?? 0
    let bestD = Infinity
    for (const s of data.samples) {
      const d = Math.hypot(s.n - wp.n, s.e - wp.e)
      if (d < bestD) {
        bestD = d
        bestT = s.t
      }
    }
    return bestT
  })
}

/** Waypoints that have been visited up to the current sample (sticky). */
export function litWaypointIndices(data: MissionData, sample: MissionSample): boolean[] {
  if (data.waypoints.length === 0) return []
  const unlock = unlockTimes(data)
  return unlock.map((t0, i) => (i === 0 ? sample.t >= 0 : sample.t >= t0))
}
