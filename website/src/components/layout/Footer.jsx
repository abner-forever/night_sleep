import { Link } from 'react-router-dom'
import { SITE } from '../../config/site.js'
import { useI18n } from '../../i18n/index.jsx'
import Logo from '../ui/Logo.jsx'
import './Footer.css'
export default function Footer() {
  const { t } = useI18n()
  const groups = [
    {
      title: '产品',
      links: [
        ['功能总览', '/?section=features'],
        ['睡眠回顾', '/?section=report'],
        ['应用预览', '/?section=devices'],
      ],
    },
    {
      title: '开始使用',
      links: [
        [t('nav.download'), '/download'],
        ['使用方式', '/?section=how'],
        ['常见问题', '/?section=faq'],
      ],
    },
    {
      title: '了解夜深',
      links: [
        ['数据与隐私', '/?section=privacy'],
        ['隐私协议', '/privacy'],
        ['GitHub', SITE.repositoryUrl],
        ['问题反馈', SITE.issuesUrl],
      ],
    },
  ]
  return (
    <footer className="footer">
      <div className="container">
        <div className="footer__top">
          <div className="footer__brand">
            <Logo />
          </div>
          <nav className="footer__columns" aria-label="页脚导航">
            {groups.map((g) => (
              <div key={g.title}>
                <h3 className="footer__col-title">{g.title}</h3>
                <ul className="footer__col-links">
                  {g.links.map(([label, url]) => (
                    <li key={label}>
                      {url.startsWith('https:') ? (
                        <a href={url} target="_blank" rel="noreferrer">
                          {label} ↗
                        </a>
                      ) : (
                        <Link to={url}>{label}</Link>
                      )}
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </nav>
        </div>
        <div className="footer__bottom">
          <p>{t('footer.copyright').replace('{year}', String(SITE.year))}</p>
          <a href="https://beian.miit.gov.cn/" target="_blank" rel="noreferrer">蜀ICP备18037467号-1</a>
        </div>
      </div>
    </footer>
  )
}
