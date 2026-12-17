import type { MissionSample } from '../data/missionTypes'

/** Human-readable mission phase for the scrubber caption. */
export function missionPhase(sample: MissionSample): string {
  const { h, k, phi, y } = sample
  const bank = Math.abs(phi)

  if (h <= 30) return 'Final approach'
  if (h <= 130 && k >= 2) return 'Glide-path approach'
  if (bank > 0.15) {
    if (k === 1) return 'Turn anticipation · WP2'
    if (k === 2) return 'Coordinated turn · WP3'
    if (k === 3) return 'Coordinated turn · WP4'
    return `Coordinated turn · segment ${k}`
  }
  if (k === 2 && h < 650) return 'Crossrange leg · descent'
  if (k === 1) return 'Outbound leg'
  if (k === 2) return 'Crossrange leg'
  if (k === 3) return 'Return / inbound leg'
  if (Math.abs(y) > 15) return `Path capture · |y| ${y.toFixed(0)} m`
  return `Segment ${k}`
}
