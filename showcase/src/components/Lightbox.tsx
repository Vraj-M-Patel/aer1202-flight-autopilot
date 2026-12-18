import { useEffect, useId, useRef } from 'react'
import { createPortal } from 'react-dom'
import { IconClose } from './icons'

export type LightboxItem = {
  src: string
  caption: string
}

type Props = {
  items: LightboxItem[]
  index: number
  onClose: () => void
  onIndexChange: (index: number) => void
}

export function Lightbox({ items, index, onClose, onIndexChange }: Props) {
  const titleId = useId()
  const closeRef = useRef<HTMLButtonElement>(null)
  const item = items[index]

  useEffect(() => {
    const prevOverflow = document.body.style.overflow
    const prevPaddingRight = document.body.style.paddingRight
    const scrollbar = window.innerWidth - document.documentElement.clientWidth
    document.body.style.overflow = 'hidden'
    if (scrollbar > 0) document.body.style.paddingRight = `${scrollbar}px`
    closeRef.current?.focus()
    return () => {
      document.body.style.overflow = prevOverflow
      document.body.style.paddingRight = prevPaddingRight
    }
  }, [])

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault()
        onClose()
        return
      }
      if (e.key === 'ArrowLeft') {
        e.preventDefault()
        onIndexChange((index - 1 + items.length) % items.length)
        return
      }
      if (e.key === 'ArrowRight') {
        e.preventDefault()
        onIndexChange((index + 1) % items.length)
      }
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [index, items.length, onClose, onIndexChange])

  if (!item) return null

  return createPortal(
    <div
      className="lightbox"
      role="dialog"
      aria-modal="true"
      aria-labelledby={titleId}
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose()
      }}
    >
      <div className="lightbox-panel" onClick={(e) => e.stopPropagation()}>
        <div className="lightbox-toolbar">
          <p id={titleId} className="lightbox-caption">
            <span className="mono lightbox-tag">Q2c</span>
            {item.caption}
          </p>
          <div className="lightbox-actions">
            <span className="mono lightbox-count">
              {index + 1} / {items.length}
            </span>
            <button
              ref={closeRef}
              type="button"
              className="lightbox-close"
              onClick={onClose}
              aria-label="Close figure"
            >
              <IconClose />
            </button>
          </div>
        </div>
        <div className="lightbox-stage">
          <img src={item.src} alt={item.caption} decoding="async" />
        </div>
        <p className="lightbox-hint mono">Esc to close · ← → to browse</p>
      </div>
    </div>,
    document.body,
  )
}
