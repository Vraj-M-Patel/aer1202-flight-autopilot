export type HuntingCaseId = 'no_yd' | 'yd' | 'yd_pilot'

export type HuntingCase = {
  id: HuntingCaseId
  label: string
  yd: boolean
  pilot: boolean
  tau_s?: number
  t: number[]
  beta_deg: number[]
  ny: number[]
}

export type HuntingMeta = {
  source?: string
  exported?: string
  plant?: string
  fault?: { type: string; t0_s?: number; A_deg?: number; note?: string }
  motivation?: string
}

export type HuntingData = {
  meta?: HuntingMeta
  cases: HuntingCase[]
}

const CASE_IDS = new Set<string>(['no_yd', 'yd', 'yd_pilot'])

function isFiniteNumberArray(v: unknown): v is number[] {
  return Array.isArray(v) && v.length > 0 && v.every((x) => typeof x === 'number' && Number.isFinite(x))
}

function isHuntingCase(value: unknown): value is HuntingCase {
  if (!value || typeof value !== 'object') return false
  const c = value as HuntingCase
  if (!CASE_IDS.has(c.id)) return false
  if (typeof c.label !== 'string' || typeof c.yd !== 'boolean' || typeof c.pilot !== 'boolean') return false
  if (!isFiniteNumberArray(c.t) || !isFiniteNumberArray(c.beta_deg) || !isFiniteNumberArray(c.ny)) return false
  if (c.t.length !== c.beta_deg.length || c.t.length !== c.ny.length) return false
  if (c.tau_s !== undefined && (typeof c.tau_s !== 'number' || !Number.isFinite(c.tau_s))) return false
  return true
}

export function isHuntingData(value: unknown): value is HuntingData {
  if (!value || typeof value !== 'object') return false
  const v = value as HuntingData
  if (!Array.isArray(v.cases) || v.cases.length === 0) return false
  return v.cases.every(isHuntingCase)
}
