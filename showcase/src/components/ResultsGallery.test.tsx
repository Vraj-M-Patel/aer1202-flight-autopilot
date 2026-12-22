import { render, screen } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import { ResultsGallery } from './ResultsGallery'

describe('ResultsGallery groups', () => {
  it('renders Q2c and Q3 group labels', () => {
    render(<ResultsGallery />)
    expect(screen.getByRole('heading', { name: /^Results$/i })).toBeInTheDocument()
    expect(screen.getByText(/Q2c mission/i)).toBeInTheDocument()
    expect(screen.getByText(/Q3 B777/i)).toBeInTheDocument()
  })

  it('includes Q3 captions for lateral and FTC', () => {
    render(<ResultsGallery />)
    expect(screen.getByText(/Dutch roll with and without yaw damper/i)).toBeInTheDocument()
    expect(screen.getByText(/Aileron-only reconfiguration under hunting/i)).toBeInTheDocument()
  })
})
