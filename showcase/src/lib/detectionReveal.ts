export function endIndexAtTime(t: number[], tReveal: number): number {
  if (t.length === 0) return 0
  let idx = 0
  for (let i = 0; i < t.length; i++) {
    if (t[i] <= tReveal) idx = i
    else break
  }
  return idx
}

export function revealProgress(t0: number, tDetect: number, tNow: number): number {
  const start = Math.min(t0, tDetect)
  const end = Math.max(t0, tDetect)
  if (tNow <= start) return 0
  if (tNow >= end) return 1
  const span = end - start || 1
  return (tNow - start) / span
}
