import '@testing-library/jest-dom/vitest'
import { beforeEach, vi } from 'vitest'

Object.defineProperty(window, 'matchMedia', {
  writable: true,
  value: vi.fn().mockImplementation((query: string) => ({
    matches: false,
    media: query,
    onchange: null,
    addListener: vi.fn(),
    removeListener: vi.fn(),
    addEventListener: vi.fn(),
    removeEventListener: vi.fn(),
    dispatchEvent: vi.fn(),
  })),
})

class MockIntersectionObserver {
  observe = vi.fn()
  unobserve = vi.fn()
  disconnect = vi.fn()
}

// Re-stub before each test so vi.unstubAllGlobals() in afterEach
// doesn't silently remove it for the next test in the file.
beforeEach(() => {
  vi.stubGlobal('IntersectionObserver', MockIntersectionObserver)
})
