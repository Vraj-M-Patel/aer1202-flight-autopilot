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

  it('opens the report as a PDF file instead of a GitHub page', () => {
    render(<Hero onPlayMission={vi.fn()} />)
    const report = screen.getByRole('link', { name: /Report \(PDF\)/i })
    expect(report).toHaveAttribute('href', '/AER1202_FinalProject_Vraj.pdf')
    expect(report.getAttribute('href')).not.toMatch(/github\.com/)
  })

  it('keeps report and GitHub actions without a hero Play mission button', () => {
    render(<Hero onPlayMission={vi.fn()} />)
    const actions = document.querySelector('.hero-actions')
    expect(actions).toBeTruthy()
    expect(actions!.querySelector('button')).toBeNull()
    expect(screen.getByRole('link', { name: /Report \(PDF\)/i })).toBeInTheDocument()
    expect(screen.getByRole('link', { name: /^GitHub$/i })).toBeInTheDocument()
  })
})
