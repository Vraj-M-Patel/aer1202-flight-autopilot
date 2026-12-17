export type Waypoint = {
  n: number
  e: number
}

export type MissionSample = {
  t: number
  n: number
  e: number
  h: number
  y: number
  phi: number
  k: number
  dist: number
}

export type MissionMeta = {
  source?: string
  exported?: string
  dt_s?: number
}

export type MissionData = {
  waypoints: Waypoint[]
  samples: MissionSample[]
  meta?: MissionMeta
}
