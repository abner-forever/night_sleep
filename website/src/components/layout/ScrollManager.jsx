import { useEffect, useRef } from 'react'
import { useLocation } from 'react-router-dom'

export default function ScrollManager() {
  const { key, search } = useLocation()
  const previousKey = useRef(key)

  useEffect(() => {
    const navigated = key !== previousKey.current
    previousKey.current = key
    const frame = requestAnimationFrame(() => {
      const section = new URLSearchParams(search).get('section')
      const target = section && document.getElementById(section)
      if (target) {
        target.setAttribute('tabindex', '-1')
        target.focus({ preventScroll: true })
        target.scrollIntoView({ block: 'start' })
      } else {
        if (navigated) document.getElementById('main')?.focus({ preventScroll: true })
        window.scrollTo({ top: 0, behavior: 'instant' })
      }
    })
    return () => cancelAnimationFrame(frame)
  }, [key, search])

  return null
}
