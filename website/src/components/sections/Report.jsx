import { useState } from 'react'
import { useI18n } from '../../i18n/index.jsx'
import Reveal from '../ui/Reveal.jsx'
import DeviceFrame from '../visuals/DeviceFrame.jsx'
import PhoneScreen from '../visuals/PhoneScreen.jsx'
import './Report.css'

export default function Report() {
  const { t, tList } = useI18n()
  const views = tList('report.views')
  const [screen, setScreen] = useState('detail')
  const selected = views.find((view) => view.id === screen)

  return (
    <section className="section" id="report">
      <Reveal className="container report__layout">
        <div>
          <h2 className="section-title">{t('report.title')}</h2>
          <div className="report__choices" role="group" aria-label="选择回顾预览">
            {views.map((view) => (
              <button type="button" key={view.id} aria-pressed={view.id === screen}
                aria-controls="report-preview" onClick={() => setScreen(view.id)}>
                {view.label}
              </button>
            ))}
          </div>
          <div aria-live="polite" aria-atomic="true" className="report__description">
            <h3>{selected.title}</h3>
            <p>{selected.desc}</p>
          </div>
        </div>
        <figure className="report__preview" id="report-preview">
          <DeviceFrame type="phone"><PhoneScreen screen={screen} /></DeviceFrame>
          <figcaption>应用截图 · 演示数据</figcaption>
        </figure>
      </Reveal>
    </section>
  )
}
