import { useState } from 'react'
import { useI18n } from '../../i18n/index.jsx'
import { Smartphone, Tablet } from '../ui/Icons.jsx'
import Reveal from '../ui/Reveal.jsx'
import DeviceFrame from '../visuals/DeviceFrame.jsx'
import PhoneScreen from '../visuals/PhoneScreen.jsx'
import './Devices.css'

export default function Devices() {
  const { t, tList } = useI18n()
  const screens = tList('devices.screens')
  const [activeIndex, setActiveIndex] = useState(0)
  const [device, setDevice] = useState('phone')
  const selected = screens[activeIndex]
  const activeScreen = selected.id

  return (
    <section className="section section--lg section--alt" id="devices">
      <div className="container">
        <Reveal className="section-head section-head--center">
          <h2 className="section-title">{t('devices.title')}</h2>
          <p className="devices__note">截图使用演示数据。目前提供 Android 下载，iPhone 和 iPad 仅供预览。</p>
        </Reveal>

        <Reveal className="devices__controls">
          <div className="devices__choices" role="group" aria-label="选择预览页面"
            style={{ '--active-index': activeIndex }}>
            {screens.map((screen, index) => (
              <button
                key={screen.id}
                type="button"
                aria-controls="device-preview"
                aria-pressed={activeScreen === screen.id}
                style={{ gridColumn: index + 1 }}
                onClick={() => setActiveIndex(index)}
              >
                {screen.label}
              </button>
            ))}
          </div>
          <div className="devices__formats" role="group" aria-label="选择预览设备">
            <button type="button" aria-controls="device-preview" aria-pressed={device === 'phone'} onClick={() => setDevice('phone')}>
              <Smartphone size={17} />手机
            </button>
            <button type="button" aria-controls="device-preview" aria-pressed={device === 'tablet'} onClick={() => setDevice('tablet')}>
              <Tablet size={17} />iPad
            </button>
          </div>
        </Reveal>

        <div
          className="devices__stage"
          id="device-preview"
          data-device={device}
          role="group"
          aria-label={`${selected.label}的设备预览`}
          onLoadCapture={(event) => event.target.setAttribute('data-entering', '')}
          onAnimationEnd={(event) => event.target.removeAttribute('data-entering')}
        >
          <Reveal className="devices__item devices__item--phone">
            <div className="devices__frame">
              <DeviceFrame type="phone">
                <PhoneScreen screen={activeScreen} />
              </DeviceFrame>
            </div>
            <div className="devices__meta">
              <h3 className="devices__title">{selected.phoneTitle}</h3>
              <p className="devices__desc">{selected.phoneDesc}</p>
            </div>
          </Reveal>

          <Reveal className="devices__item devices__item--tablet" delay={100}>
            <div className="devices__frame">
              <DeviceFrame type="tablet">
                <PhoneScreen screen={activeScreen} device="tablet" />
              </DeviceFrame>
            </div>
            <div className="devices__meta">
              <h3 className="devices__title">{selected.tabletTitle}</h3>
              <p className="devices__desc">{selected.tabletDesc}</p>
            </div>
          </Reveal>
        </div>
      </div>
    </section>
  )
}
