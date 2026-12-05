import { useEffect, useRef, useState } from 'react'
import { SITE } from '../../config/site.js'
import { QrIcon } from '../ui/Icons.jsx'
import BrandedQrCode from './BrandedQrCode.jsx'

export default function DownloadQr({ download }) {
  const rootRef = useRef(null)
  const buttonRef = useRef(null)
  const figureRef = useRef(null)
  const [open, setOpen] = useState(false)
  const url = download?.url ?? SITE.downloadPageUrl()

  useEffect(() => {
    if (!open) return

    function dismissOutside(event) {
      if (!rootRef.current.contains(event.target)) setOpen(false)
    }

    function dismissOnEscape(event) {
      if (event.key !== 'Escape') return
      if (figureRef.current.contains(document.activeElement)) buttonRef.current.focus()
      setOpen(false)
    }

    document.addEventListener('pointerdown', dismissOutside)
    document.addEventListener('keydown', dismissOnEscape)
    return () => {
      document.removeEventListener('pointerdown', dismissOutside)
      document.removeEventListener('keydown', dismissOnEscape)
    }
  }, [open])

  function save() {
    const svg = figureRef.current.querySelector('svg')
    if (!svg) return
    // JPG 不支持透明，先铺白底，再导出适合保存与打印的图片。
    const size = 720
    const svgUrl = URL.createObjectURL(
      new Blob([new XMLSerializer().serializeToString(svg)], {
        type: 'image/svg+xml;charset=utf-8',
      }),
    )
    const image = new Image()
    image.onload = () => {
      URL.revokeObjectURL(svgUrl)
      const canvas = document.createElement('canvas')
      canvas.width = size
      canvas.height = size
      const context = canvas.getContext('2d')
      context.fillStyle = '#ffffff'
      context.fillRect(0, 0, size, size)
      context.drawImage(image, 0, 0, size, size)
      canvas.toBlob(
        (blob) => {
          if (!blob) return
          const downloadUrl = URL.createObjectURL(blob)
          const a = document.createElement('a')
          a.href = downloadUrl
          a.download = 'yeshen-download-qr.jpg'
          a.click()
          setTimeout(() => URL.revokeObjectURL(downloadUrl), 1000)
        },
        'image/jpeg',
        0.92,
      )
    }
    image.onerror = () => URL.revokeObjectURL(svgUrl)
    image.src = svgUrl
  }

  return (
    <div className="dl-scan-wrap" ref={rootRef}
      onPointerEnter={(event) => { if (event.pointerType === 'mouse') setOpen(true) }}
      onPointerLeave={(event) => {
        if (event.pointerType === 'mouse' && !figureRef.current.contains(document.activeElement)) setOpen(false)
      }}
      onBlur={(event) => { if (!event.currentTarget.contains(event.relatedTarget)) setOpen(false) }}
    >
      <button type="button" className="dl-scan" ref={buttonRef} aria-label={download ? '查看 Android 正式版下载二维码' : '查看下载页二维码'}
        aria-expanded={open} aria-controls="download-qr"
        onClick={(event) => {
          if (event.nativeEvent.pointerType === 'mouse') setOpen(true)
          else setOpen((visible) => !visible)
        }}
      >
        <QrIcon size={22} />
      </button>
      <figure className="dl-qr" id="download-qr" ref={figureRef} hidden={!open}>
        <a className="dl-qr__image" href={url} aria-label={download ? '下载 Android APK' : '打开下载页'}>
          <BrandedQrCode
            value={url}
            size={144}
            title={
              download
                ? 'Android APK 下载二维码'
                : '夜深下载页面二维码'
            }
          />
        </a>
        <figcaption className="dl-qr__label">
          {download ? '扫码下载 Android APK' : '扫码打开此下载页'}
        </figcaption>
        <button
          className="dl-link"
          type="button" onClick={save}
        >
          保存二维码
        </button>
      </figure>
    </div>
  )
}
