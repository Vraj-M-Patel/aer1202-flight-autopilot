export type DetectionMeta = {
  source?: string
  exported?: string
  plant?: string
  threshold_deg: number
  t0_s: number
  t_detect_s: number
  detection_delay_s: number
  false_alarm_fault_free?: boolean
  motivation?: string
}

export type DetectionData = {
  meta: DetectionMeta
  t: number[]
  residual_deg: number[]
  fault_flag: number[]
}

function isFiniteNumber(v: unknown): v is number {
  return typeof v === 'number' && Number.isFinite(v)
}

function isFiniteNumberArray(v: unknown): v is number[] {
  return Array.isArray(v) && v.length > 0 && v.every(isFiniteNumber)
}

function isDetectionMeta(value: unknown): value is DetectionMeta {
  if (!value || typeof value !== 'object') return false
  const m = value as DetectionMeta
  if (!isFiniteNumber(m.threshold_deg) || !isFiniteNumber(m.t0_s)) return false
  if (!isFiniteNumber(m.t_detect_s) || !isFiniteNumber(m.detection_delay_s)) return false
  if (m.false_alarm_fault_free !== undefined && typeof m.false_alarm_fault_free !== 'boolean') return false
  return true
}

export function isDetectionData(value: unknown): value is DetectionData {
  if (!value || typeof value !== 'object') return false
  const v = value as DetectionData
  if (!isDetectionMeta(v.meta)) return false
  if (!isFiniteNumberArray(v.t) || !isFiniteNumberArray(v.residual_deg) || !isFiniteNumberArray(v.fault_flag)) {
    return false
  }
  if (v.t.length !== v.residual_deg.length || v.t.length !== v.fault_flag.length) return false
  return true
}
