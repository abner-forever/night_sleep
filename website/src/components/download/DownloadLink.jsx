import { Link } from 'react-router-dom'
import { useI18n } from '../../i18n/index.jsx'
import { ArrowRight } from '../ui/Icons.jsx'

export default function DownloadLink() {
  const { t } = useI18n()
  return (
    <Link to="/download" className="btn btn--primary">
      {t('nav.download')} <ArrowRight size={17} />
    </Link>
  )
}
