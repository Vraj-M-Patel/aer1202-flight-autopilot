// showcase/src/components/RudderHunting.test.tsx
import { render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'
import { sampleHunting } from '../data/sampleHunting'
import { RudderHunting } from './RudderHunting'

describe('RudderHunting', () => {
  it('renders heading matching /Rudder hunting/ and KC-135R motivation text', () => {
    render(<RudderHunting data={sampleHunting} />)
    expect(screen.getByRole('heading', { name: /Rudder hunting/i })).toBeInTheDocument()
    // "KC-135R tanker" is unique to the motivation paragraph (footnote says "KC-135R flight")
    expect(screen.getByText(/KC-135R tanker/)).toBeInTheDocument()
  })

  it('shows the in-flight KC-135R still as context beside the hunting intro', () => {
    render(<RudderHunting data={sampleHunting} />)
    const still = screen.getByRole('img', {
      name: /KC-135R Stratotanker refueling an F-15/i,
    })
    expect(still).toHaveAttribute('src', '/media/kc135r-refuel.jpg')
    expect(screen.getByText(/Context for the tanker role/i)).toBeInTheDocument()
    expect(screen.queryByText(/wreckage|crash site|Manas/i)).toBeNull()
  })

  it('all three chips are aria-pressed=true by default', () => {
    render(<RudderHunting data={sampleHunting} />)
    const chips = screen
      .getAllByRole('button')
      .filter((btn) => btn.hasAttribute('aria-pressed'))
    expect(chips).toHaveLength(3)
    chips.forEach((chip) => {
      expect(chip).toHaveAttribute('aria-pressed', 'true')
    })
  })

  it('deselecting a chip when others remain hides its peak row entry', async () => {
    const user = userEvent.setup()
    render(<RudderHunting data={sampleHunting} />)

    const peaks = screen.getByTestId('hunting-peaks')

    // All three case labels are visible in the peak row initially
    expect(within(peaks).getByText('Without yaw damper')).toBeInTheDocument()
    expect(within(peaks).getByText('With yaw damper')).toBeInTheDocument()
    expect(within(peaks).getByText('With yaw damper and pilot')).toBeInTheDocument()

    // Chips are ordered [no_yd, yd, yd_pilot] by sampleHunting.cases
    const chips = screen
      .getAllByRole('button')
      .filter((btn) => btn.hasAttribute('aria-pressed'))

    // Click chip[0] = no_yd → deselect it
    await user.click(chips[0])

    // Peak row entry for no_yd should be gone
    expect(within(peaks).queryByText('Without yaw damper')).not.toBeInTheDocument()
    // The other two should remain
    expect(within(peaks).getByText('With yaw damper')).toBeInTheDocument()
    expect(within(peaks).getByText('With yaw damper and pilot')).toBeInTheDocument()
    // Chip should now be not pressed
    expect(chips[0]).toHaveAttribute('aria-pressed', 'false')
  })

  it('clicking the last selected chip does not clear the selection', async () => {
    const user = userEvent.setup()
    render(<RudderHunting data={sampleHunting} />)

    const chips = screen
      .getAllByRole('button')
      .filter((btn) => btn.hasAttribute('aria-pressed'))

    // Deselect chips[0] (no_yd) and chips[2] (yd_pilot) — leaving only chips[1] (yd)
    await user.click(chips[0])
    await user.click(chips[2])

    expect(chips[1]).toHaveAttribute('aria-pressed', 'true')

    // Now try to deselect the last remaining chip
    await user.click(chips[1])

    // Must still be pressed — cannot clear the last
    expect(chips[1]).toHaveAttribute('aria-pressed', 'true')
  })

  it('rapid deselects cannot empty the selection (stale-guard race)', async () => {
    const user = userEvent.setup()
    render(<RudderHunting data={sampleHunting} />)

    const chips = screen
      .getAllByRole('button')
      .filter((btn) => btn.hasAttribute('aria-pressed'))

    // Fire all three clicks without awaiting between them — exercises batched updaters
    await Promise.all([user.click(chips[0]), user.click(chips[1]), user.click(chips[2])])

    const pressed = chips.filter((c) => c.getAttribute('aria-pressed') === 'true')
    expect(pressed.length).toBeGreaterThanOrEqual(1)
    expect(screen.getByTestId('hunting-peaks').textContent?.length).toBeGreaterThan(0)
  })

  it('places the time unit label on its own row below the last tick', () => {
    render(<RudderHunting data={sampleHunting} />)
    const plots = document.querySelectorAll('#hunting svg')
    expect(plots.length).toBeGreaterThan(0)
    for (const svg of plots) {
      const texts = [...svg.querySelectorAll('text')]
      const unit = texts.find((el) => el.textContent === 't (s)')
      const ticks = texts.filter(
        (el) => el !== unit && el.getAttribute('text-anchor') === 'middle',
      )
      expect(unit).toBeTruthy()
      expect(ticks.length).toBeGreaterThan(0)
      const unitY = Number(unit!.getAttribute('y'))
      const tickY = Number(ticks[0].getAttribute('y'))
      expect(unitY).toBeGreaterThan(tickY + 6)
    }
  })
})
