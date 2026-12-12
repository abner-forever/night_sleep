import { useI18n } from '../../i18n/index.jsx'
import Reveal from '../ui/Reveal.jsx'
import { Alarm, Mic, Sun, Chart } from '../ui/Icons.jsx'
import './Features.css'

const ICONS = [Mic, Sun, Chart, Alarm]

export default function Features() {
  const { t, tList } = useI18n()
  const items = tList('features.items')

  return (
    <section className="section section--lg section--alt" id="features">
      <div className="container">
        <Reveal className="section-head">
          <h2 className="section-title">{t('features.title')}</h2>
        </Reveal>

        <div className="features__grid">
          {items.map((item, i) => {
            const Icon = ICONS[i]
            return (
              <Reveal key={item.title} delay={i * 60} className="feature">
                <span className="feature__icon"><Icon size={20} /></span>
                <h3 className="feature__title">{item.title}</h3>
                <p className="feature__desc">{item.desc}</p>
              </Reveal>
            )
          })}
        </div>
      </div>
    </section>
  )
}
