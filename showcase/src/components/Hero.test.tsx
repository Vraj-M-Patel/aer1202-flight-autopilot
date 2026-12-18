// showcase/src/components/Hero.test.tsx
import { render, screen } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'
import { Hero } from './Hero'

describe('Hero', () => {
  it('shows project brand and headline without personal name', () => {
    render(<Hero onPlayMission={vi.fn()} />)
    expect(screen.queryByText(/Vraj Patel/i)).not.toBeInTheDocument()
    expect(screen.getByText(/AER1202 · Path & approach autopilot/i)).toBeInTheDocument()
    expect(screen.getByRole('heading', { level: 1, name: /LQT guidance that flies the mission/i })).toBeInTheDocument()
  })
})
