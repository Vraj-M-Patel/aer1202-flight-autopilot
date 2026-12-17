import type { MissionData, MissionSample, Waypoint } from './missionTypes'

/** Q2 waypoint box [North, East] (m) */
export const SAMPLE_WAYPOINTS: Waypoint[] = [
  { n: 0, e: 0 },
  { n: 2000, e: 0 },
  { n: 2000, e: 10000 },
  { n: 0, e: 10000 },
]

type Pt = { n: number; e: number; k: number; turning: boolean }

function pushLine(path: Pt[], a: Waypoint, b: Waypoint, k: number, step: number) {
  const len = Math.hypot(b.n - a.n, b.e - a.e)
  const steps = Math.max(2, Math.ceil(len / step))
  for (let i = 0; i <= steps; i++) {
    const u = i / steps
    path.push({
      n: a.n + (b.n - a.n) * u,
      e: a.e + (b.e - a.e) * u,
      k,
      turning: false,
    })
  }
}

/** Arc with n = cn + r cosθ, e = ce + r sinθ (θ from +North toward +East). */
function pushArc(
  path: Pt[],
  cn: number,
  ce: number,
  r: number,
  a0: number,
  a1: number,
  k: number,
  step: number,
) {
  const arcLen = Math.abs(a1 - a0) * r
  const steps = Math.max(6, Math.ceil(arcLen / step))
  for (let i = 0; i <= steps; i++) {
    const u = i / steps
    const ang = a0 + (a1 - a0) * u
    path.push({
      n: cn + r * Math.cos(ang),
      e: ce + r * Math.sin(ang),
      k,
      turning: true,
    })
  }
}

function smoothstep(edge0: number, edge1: number, x: number): number {
  const t = Math.min(1, Math.max(0, (x - edge0) / (edge1 - edge0)))
  return t * t * (3 - 2 * t)
}

/**
 * Synthetic Q2(c)-style mission: box with correct right-turn fillets,
 * smooth altitude profile. Replace via export_mission.m when available.
 */
export function buildSampleMission(): MissionData {
  const waypoints = SAMPLE_WAYPOINTS
  const cruiseV = 30
  const R = 500
  const path: Pt[] = []

  const wp1 = waypoints[0]
  const wp2 = waypoints[1]
  const wp3 = waypoints[2]
  const wp4 = waypoints[3]

  // Leg 1 northbound, stop before WP2 for fillet
  pushLine(path, wp1, { n: wp2.n - R, e: wp2.e }, 1, 50)

  // Right turn at WP2: north → east. Center east of inbound track.
  // Start θ=-π/2 (west of center), end θ=0 (north of center).
  pushArc(path, wp2.n - R, wp2.e + R, R, -Math.PI / 2, 0, 1, 40)

  // Leg 2 eastbound
  pushLine(path, { n: wp2.n, e: wp2.e + R }, { n: wp3.n, e: wp3.e - R }, 2, 60)

  // Right turn at WP3: east → south. Center south of inbound track.
  // Start θ=0 (north of center), end θ=π/2 (east of center).
  pushArc(path, wp3.n - R, wp3.e - R, R, 0, Math.PI / 2, 2, 40)

  // Leg 3 southbound to WP4
  pushLine(path, { n: wp3.n - R, e: wp3.e }, wp4, 3, 50)

  // Deduplicate
  const cleaned: Pt[] = []
  for (const p of path) {
    const last = cleaned[cleaned.length - 1]
    if (last && Math.hypot(p.n - last.n, p.e - last.e) < 2) continue
    cleaned.push(p)
  }

  // Precompute distances for altitude shaping
  const dists: number[] = [0]
  for (let i = 1; i < cleaned.length; i++) {
    dists.push(
      dists[i - 1] + Math.hypot(cleaned[i].n - cleaned[i - 1].n, cleaned[i].e - cleaned[i - 1].e),
    )
  }
  const totalDist = dists[dists.length - 1] || 1

  // Monotonic altitude profile: cruise → smooth descent → short level-off
  // (previous dual-smoothstep blend could create a small altitude "hump")
  const d0 = totalDist * 0.22 // start descent
  const d1 = totalDist * 0.85 // reach low altitude
  const d2 = totalDist * 0.95 // finish level-off
  const hCruise = 700
  const hLow = 40
  const hFinal = 25

  const altitudeAt = (dist: number): number => {
    if (dist <= d0) return hCruise
    if (dist <= d1) {
      const u = smoothstep(d0, d1, dist)
      return hCruise + (hLow - hCruise) * u
    }
    if (dist <= d2) {
      const u = smoothstep(d1, d2, dist)
      return hLow + (hFinal - hLow) * u
    }
    return hFinal
  }

  const samples: MissionSample[] = []
  let t = 0

  for (let i = 0; i < cleaned.length; i++) {
    const p = cleaned[i]
    const dist = dists[i]
    if (i > 0) t += (dists[i] - dists[i - 1]) / cruiseV

    const h = altitudeAt(dist)
    const phi = p.turning ? 0.32 : 0.015 * Math.sin((dist / totalDist) * Math.PI * 6)
    const y = p.turning ? 4 * Math.sin((dist / 400) * Math.PI) : 1.5 * Math.sin((dist / 800) * Math.PI)

    samples.push({
      t: Math.round(t * 100) / 100,
      n: Math.round(p.n * 10) / 10,
      e: Math.round(p.e * 10) / 10,
      h: Math.round(h * 10) / 10,
      y: Math.round(y * 100) / 100,
      phi,
      k: p.k,
      dist: Math.round(dist * 10) / 10,
    })
  }

  return { waypoints, samples }
}

export const sampleMission: MissionData = buildSampleMission()
