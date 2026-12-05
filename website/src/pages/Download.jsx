import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { loadDownload, RELEASES_PAGE } from '../config/download.mjs'
import { useI18n } from '../i18n/index.jsx'
import DownloadQr from '../components/download/DownloadQr.jsx'
import { AndroidLogo, AppleLogo, ArrowRight, DownloadIcon } from '../components/ui/Icons.jsx'
import './Download.css'

const formatSize = (size) => `${(size / 1024 / 1024).toFixed(1)} MB`

function formatDate(iso) {
  const date = new Date(iso)
  return Number.isNaN(date.getTime())
    ? String(iso ?? '').slice(0, 10)
    : date.toLocaleDateString('zh-CN', { year: 'numeric', month: '2-digit', day: '2-digit' })
}

function releaseStatus(release, loading, failed) {
  if (release) return `v${release.version} · ${formatSize(release.size)}${failed ? ' · 缓存版本' : ''}`
  if (loading) return '正在检查版本…'
  return failed ? '暂时无法获取版本' : '尚未发布'
}

export default function Download() {
  const { t, tList } = useI18n()
  const [platform, setPlatform] = useState('android')
  const [state, setState] = useState({ loading: true, download: null, beta: null })
  const android = platform === 'android'
  const [retry, setRetry] = useState(0)
  useEffect(() => {
    let active = true
    loadDownload({ refresh: retry > 0 }).then((result) => {
      if (active) setState({ loading: false, ...result })
    })
    return () => { active = false }
  }, [retry])

  function retryDownload() {
    setState((current) => ({ ...current, loading: true, stableFailed: false, betaFailed: false }))
    setRetry((value) => value + 1)
  }

  return (
    <div className="dl">
      <header className="dl-hero">
        <div className="dl-hero__sky" aria-hidden="true"><span /></div>
        <img className="dl-hero__icon" src={`${import.meta.env.BASE_URL}favicon.svg`} width="74" height="74" alt="" />
        <h1>{t('nav.download')}</h1>
        <div className="dl-platforms" role="group" aria-label="选择平台">
          <button type="button" aria-controls="platform-download" aria-pressed={android} onClick={() => setPlatform('android')}>
            <span><AndroidLogo size={28} /></span>Android
          </button>
          <button type="button" aria-controls="platform-download" aria-pressed={!android} onClick={() => setPlatform('ios')}>
            <span><AppleLogo size={27} /></span>iOS / iPadOS
          </button>
        </div>
        <div id="platform-download" className="dl-hero__download">
          {android ? (
            <>
              <div className="dl-hero__actions">
                {state.download ? (
                  <a className="dl-action" href={state.download.url}><DownloadIcon />下载 Android 正式版</a>
                ) : state.stableFailed ? (
                  <button type="button" className="dl-action" onClick={retryDownload}>重新检查正式版</button>
                ) : (
                  <button type="button" className="dl-action" disabled>{state.loading ? '正在检查正式版…' : '正式版尚未发布'}</button>
                )}
                <DownloadQr download={state.download} />
              </div>
              <p role="status">Android 7.0 及以上 · {releaseStatus(state.download, state.loading, state.stableFailed)}</p>
            </>
          ) : (
            <>
              <Link className="dl-action" to="/?section=devices">查看应用预览 <ArrowRight size={18} /></Link>
              <p role="status">iPhone 与 iPad 版本暂缓支持</p>
            </>
          )}
        </div>
      </header>

      <div className="dl-details container">
        {android && (
          <>
            <section id="beta-download" className="dl-beta" aria-labelledby="beta-title">
              <div><h2 id="beta-title">Beta 测试版</h2><p role="status">{releaseStatus(state.beta, state.loading, state.betaFailed)}</p></div>
              {state.beta && <a className="dl-link" href={state.beta.url}>下载 Beta 版 <ArrowRight size={16} /></a>}
            </section>
            {(state.stableFailed || state.betaFailed) && (
              <div className="dl-retry">
                <button type="button" className="dl-link" onClick={retryDownload}>重新检查</button>
                <a className="dl-link" href={RELEASES_PAGE} target="_blank" rel="noreferrer">GitHub Releases ↗</a>
              </div>
            )}
            <details className="dl-guide">
              <summary>{t('download.steps.title')}</summary>
              <ol>
                {tList('download.steps.items').map((step) => (
                  <li key={step.title}><strong>{step.title}</strong><p>{step.desc}</p></li>
                ))}
              </ol>
            </details>

            {state.download && (
              <details className="dl-checksum">
                <summary>查看 SHA-256 校验值</summary>
                <code>{state.download.sha256}</code>
              </details>
            )}

            <section className="dl-history">
              <h2>版本历史</h2>
              {state.betaFailed && state.history?.length > 0 && <p className="dl-history__empty">暂时无法更新，以下为缓存的版本记录。</p>}
              {state.history?.length ? (
                <>
                  <ul className="dl-history__list">
                    {state.history.slice(0, 5).map((item) => (
                      <li className="dl-history__item" key={item.version}>
                        <div className="dl-history__main">
                          <span className="dl-history__version">
                            v{item.version}
                          </span>
                          <span
                            className={`dl-history__tag dl-history__tag--${item.channel}`}
                          >
                            {item.channel === 'beta' ? 'Beta' : '正式版'}
                          </span>
                          {item.version === state.download?.version && (
                            <span className="dl-history__tag dl-history__tag--current">
                              当前
                            </span>
                          )}
                        </div>
                        <span className="dl-history__meta">
                          <time dateTime={item.publishedAt}>
                            {formatDate(item.publishedAt)}
                          </time>
                          <span aria-hidden="true">·</span>
                          <span>{formatSize(item.size)}</span>
                        </span>
                        <a
                          className="dl-history__download"
                          href={item.url}
                          aria-label={`下载 v${item.version}`}
                        >
                          下载 <ArrowRight size={14} />
                        </a>
                      </li>
                    ))}
                  </ul>
                  <a
                    className="dl-history__more"
                    href={RELEASES_PAGE}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    在 GitHub 查看全部发布 ↗
                  </a>
                </>
              ) : (
                <p className="dl-history__empty">
                  {state.loading
                    ? '正在获取版本列表…'
                    : state.betaFailed ? '暂时无法获取版本列表，可前往 ' : '暂无历史版本。'}
                  {!state.loading && state.betaFailed && (
                    <a
                      href={RELEASES_PAGE}
                      target="_blank"
                      rel="noopener noreferrer"
                    >
                      GitHub Releases ↗
                    </a>
                  )}
                  {!state.loading && state.betaFailed && ' 查看。'}
                </p>
              )}
            </section>
          </>
        )}
        <Link to="/" className="dl-link dl-back">← 返回首页</Link>
      </div>
    </div>
  )
}
