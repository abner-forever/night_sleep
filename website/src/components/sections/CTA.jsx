import { SITE } from '../../config/site.js'
import { useI18n } from '../../i18n/index.jsx'
import Reveal from '../ui/Reveal.jsx'
import DownloadLink from '../download/DownloadLink.jsx'
import QrCode from '../download/QrCode.jsx'
import './CTA.css'

export default function CTA() {
  const { t } = useI18n()

  return (
    <section className="cta" id="download">
      <div className="container">
        <Reveal className="cta__layout">
          <div>
            <h2 className="cta__title">{t('cta.title')}</h2>
            <DownloadLink />
          </div>

          <QrCode value={SITE.downloadPageUrl()} label="扫码打开下载页" />
        </Reveal>
      </div>
    </section>
  )
}
