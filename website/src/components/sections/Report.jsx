import { useI18n } from '../../i18n/index.jsx'
import Reveal from '../ui/Reveal.jsx'
import PhoneScreen from '../visuals/PhoneScreen.jsx'
import './Report.css'
export default function Report() {
  const { t, tList } = useI18n()
  return (
    <section className="section section--lg section--alt" id="report">
      <div className="container">
        <Reveal className="section-head section-head--center">
          <span className="eyebrow">{t('report.eyebrow')}</span>
          <h2 className="section-title">{t('report.title')}</h2>
          <p className="section-subtitle">{t('report.subtitle')}</p>
        </Reveal>
        <Reveal className="report-card actual-report">
          <div className="actual-report__copy">
            <span className="eyebrow">从一晚，到每一晚</span>
            <h3>
              昨晚睡了多久，
              <br />
              <span className="gradient-text">醒来感觉如何？</span>
            </h3>
            <p>
              在睡眠详情里核对入睡和起床时间，回听有声响的片段。在「全部数据」里按周、月或年翻看，比较不同时期的作息。
            </p>
            <div className="actual-report__tags">
              <span>本地声音分析</span>
              <span>主观感受回顾</span>
              <span>长期记录导出</span>
            </div>
            <small>
              开发版 iPhone 模拟器截图 · 含演示数据
              <br />
              没有睡眠阶段数据时，不会推算深睡、浅睡或 REM。
            </small>
          </div>
          <div className="actual-report__screens">
            {['detail', 'all-data'].map((screen) => (
              <PhoneScreen key={screen} screen={screen} />
            ))}
          </div>
        </Reveal>
        <div className="report__points">
          {tList('report.points').map((p) => (
            <Reveal className="report-point" key={p.title}>
              <h3 className="report-point__title">{p.title}</h3>
              <p className="report-point__desc">{p.desc}</p>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  )
}
