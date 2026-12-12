import { useState } from 'react'
import { Link } from 'react-router-dom'
import { useI18n } from '../../i18n/index.jsx'
import DownloadLink from '../download/DownloadLink.jsx'
import lake from '../../../../assets/images/night-lake.jpg'
import clouds from '../../../../assets/images/launch-clouds.png'
import { Lock, Moon, Smartphone, Sun } from '../ui/Icons.jsx'
import DeviceFrame from '../visuals/DeviceFrame.jsx'
import PhoneScreen from '../visuals/PhoneScreen.jsx'
import './Hero.css'

export default function Hero() {
  const { t } = useI18n()
  const [scene, setScene] = useState('night')

  return (
    <section className="hero" id="top" data-scene={scene}>
      <div className="hero__scene" aria-hidden="true">
        <img className="hero__lake" src={lake} alt="" fetchPriority="high" />
        <div className="hero__dawn" />
        <div className="hero__moon" />
        <img className="hero__clouds" src={clouds} alt="" />
      </div>
      <div className="container hero__landscape">
        <div className="hero__content">
          <h1 className="hero__title">
            {t('hero.titleLead')}<br /><span>{t('hero.titleAccent')}</span>
          </h1>
          <p className="hero__subtitle">{t('hero.subtitle')}</p>
          <div className="hero__actions">
            <DownloadLink />
            <Link to="/?section=devices" className="hero__preview">
              <Smartphone size={18} /> {t('nav.devices')}
            </Link>
          </div>
          <p className="hero__privacy"><Lock size={16} />无需注册，睡眠记录保存在本机</p>
        </div>
        <div className="hero__visual">
          <div className="hero__device" id="hero-screen">
            <DeviceFrame type="phone">
              <PhoneScreen screen={scene === 'night' ? 'session' : 'home'} loading="eager" />
            </DeviceFrame>
          </div>
          <div className="hero__switch" role="group" aria-label="预览睡前或醒来时的界面（演示数据）">
            <button type="button" aria-pressed={scene === 'night'} aria-controls="hero-screen" onClick={() => setScene('night')}>
              <Moon size={16} aria-hidden="true" />睡前
            </button>
            <button type="button" aria-pressed={scene === 'morning'} aria-controls="hero-screen" onClick={() => setScene('morning')}>
              <Sun size={16} aria-hidden="true" />醒来
            </button>
          </div>
          {scene === 'morning' && <p className="hero__demo">演示数据 · 不自动测量睡眠阶段</p>}
        </div>
      </div>
    </section>
  )
}
