import type { DetectionData } from './detectionTypes'

/** Minimal valid fixture for unit tests (not for production plots). */
export const sampleDetection: DetectionData = {
  meta: {
    source: 'sample',
    plant: 'b777_6dof',
    threshold_deg: 0.4,
    t0_s: 10,
    t_detect_s: 12,
    detection_delay_s: 2,
    false_alarm_fault_free: false,
    motivation: 'KC-135R mishap class — residual monitor on B777 plant',
  },
  t: [9, 10, 11, 12, 13],
  residual_deg: [0.05, 0.1, 0.35, 0.55, 0.6],
  fault_flag: [0, 0, 0, 1, 1],
}
