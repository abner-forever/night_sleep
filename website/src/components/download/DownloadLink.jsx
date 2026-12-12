import { Link } from 'react-router-dom'
import { useI18n } from '../../i18n/index.jsx'
import { DownloadIcon } from '../ui/Icons.jsx'

export default function DownloadLink() {
  const { t } = useI18n()
  return (
    <Link to="/download" className="btn btn--primary">
      <DownloadIcon size={19} /> {t('nav.download')}
    </Link>
  )
}
