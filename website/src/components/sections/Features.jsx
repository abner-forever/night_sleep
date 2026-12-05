import { useI18n } from '../../i18n/index.jsx'
import Reveal from '../ui/Reveal.jsx'
import NoiseSample from './NoiseSample.jsx'
import {
  Alarm,
  Mic,
  Sun,
  Chart,
  Waves,
} from '../ui/Icons.jsx'
import './Features.css'

// 顺序对应 features.items，音效卡在图标位置提供试听。
const ICONS = [Waves, null, Mic, Sun, Chart, Alarm]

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
            const copy = (
              <>
                <h3 className="feature__title">{item.title}</h3>
                <p className="feature__desc">{item.desc}</p>
              </>
            )
            if (!Icon) {
              return <NoiseSample key={item.title} delay={i * 60}>{copy}</NoiseSample>
            }
            return (
              <Reveal key={item.title} delay={i * 60} className="feature">
                <span className="feature__icon"><Icon size={20} /></span>
                {copy}
              </Reveal>
            )
          })}
        </div>
      </div>
    </section>
  )
}
