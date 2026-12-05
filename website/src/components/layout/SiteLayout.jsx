import { Outlet, useLocation } from 'react-router-dom'
import { useEffect } from 'react'
import { useI18n } from '../../i18n/index.jsx'
import Navbar from './Navbar.jsx'
import Footer from './Footer.jsx'
import ScrollManager from './ScrollManager.jsx'
import BackgroundBlobs from './BackgroundBlobs.jsx'

/**
 * 全站外壳：导航 + 内容出口 + 页脚。
 * 独立成组件是为了能使用 i18n hook（Provider 在其上层）。
 */
export default function SiteLayout() {
  const { t } = useI18n()
  const { pathname, search } = useLocation()
  const embedded = pathname === '/privacy' && new URLSearchParams(search).get('app') === '1'

  useEffect(() => {
    const titles = { '/privacy': '隐私协议 · 夜深', '/download': '应用下载 · 夜深' }
    document.title = pathname === '/' ? t('meta.title') : titles[pathname] ?? '页面未找到 · 夜深'
  }, [pathname, t])

  // 部分触屏浏览器在松手后才设置 :active；按住期间即时反馈，滚动时随 pointercancel 清除。
  useEffect(() => {
    let pressed = null
    function clear() {
      pressed?.removeAttribute('data-touch-pressed')
      pressed = null
    }
    function press(event) {
      if (event.pointerType !== 'touch' || !event.isPrimary) return
      clear()
      pressed = event.target.closest('a[href], button:enabled, summary')
      pressed?.setAttribute('data-touch-pressed', '')
    }
    function release(event) {
      if (event.pointerType === 'touch' && event.isPrimary) clear()
    }
    document.addEventListener('pointerdown', press, true)
    document.addEventListener('pointerup', release, true)
    document.addEventListener('pointercancel', release, true)
    window.addEventListener('blur', clear)
    window.addEventListener('pagehide', clear)
    return () => {
      document.removeEventListener('pointerdown', press, true)
      document.removeEventListener('pointerup', release, true)
      document.removeEventListener('pointercancel', release, true)
      window.removeEventListener('blur', clear)
      window.removeEventListener('pagehide', clear)
      clear()
    }
  }, [])

  if (embedded) {
    return <main id="main" tabIndex="-1"><Outlet /></main>
  }

  return (
    <>
      <BackgroundBlobs />
      <ScrollManager />
      <a
        className="skip-link"
        href="#main"
        onClick={(event) => {
          event.preventDefault()
          document.getElementById('main')?.focus()
        }}
      >
        {t('a11y.skip')}
      </a>
      <Navbar />
      <main id="main" tabIndex="-1">
        <Outlet />
      </main>
      <Footer />
    </>
  )
}
