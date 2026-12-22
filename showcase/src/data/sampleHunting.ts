import type { HuntingData } from './huntingTypes'

/**
 * Minimal valid fixture for unit tests (not for production plots).
 * no_yd intentionally has non-zero values so the deselect→peak test has
 * something to remove; real hunting.json has an all-near-zero no_yd series.
 */
export const sampleHunting: HuntingData = {
  meta: {
    source: 'sample',
    plant: 'b777_6dof',
    motivation: 'KC-135R 2013 rudder-hunting / SYD mishap class',
    fault: { type: 'hunting', t0_s: 10, A_deg: 2 },
  },
  cases: [
    {
      id: 'no_yd',
      label: 'Without yaw damper',
      yd: false,
      pilot: false,
      t: [0, 10, 20],
      beta_deg: [0, 1.2, 0.4],
      ny: [0, 0.08, 0.02],
    },
    {
      id: 'yd',
      label: 'With yaw damper',
      yd: true,
      pilot: false,
      t: [0, 10, 20],
      beta_deg: [0, 0.3, 0.1],
      ny: [0, 0.02, 0.01],
    },
    {
      id: 'yd_pilot',
      label: 'With yaw damper and pilot',
      yd: true,
      pilot: true,
      tau_s: 2,
      t: [0, 10, 20],
      beta_deg: [0, 0.9, 0.5],
      ny: [0, 0.12, 0.06],
    },
  ],
}
