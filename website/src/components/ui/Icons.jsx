/**
 * 线性 SVG 图标集（24×24 网格，stroke 风格）。
 * 统一 currentColor，尺寸由 size 控制。不使用 emoji 作为图标。
 */

function Svg({ size = 20, strokeWidth = 1.75, children, ...props }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
      {...props}
    >
      {children}
    </svg>
  )
}

/* --- 通用 --- */

export const ArrowRight = (p) => (
  <Svg {...p}>
    <path d="M4.5 12h14.3m-5.6-5.7 5.8 5.7-5.8 5.7" />
  </Svg>
)

export const Check = (p) => (
  <Svg {...p}>
    <path d="m5 12.3 4.4 4.4L19 7.1" />
  </Svg>
)

export const Close = (p) => (
  <Svg {...p}>
    <path d="m6.7 6.7 10.6 10.6m0-10.6L6.7 17.3" />
  </Svg>
)

export const Menu = (p) => (
  <Svg {...p}>
    <path d="M4 6.7h16M4 12h12.8M4 17.3h16" />
  </Svg>
)

export const ChevronDown = (p) => (
  <Svg {...p}>
    <path d="m7 9.5 5 5 5-5" />
  </Svg>
)

export const Play = (p) => (
  <Svg {...p}>
    <path d="M7.2 5.4a.9.9 0 0 1 1.4-.8l10 6.6a.95.95 0 0 1 0 1.6l-10 6.6a.9.9 0 0 1-1.4-.8z" />
  </Svg>
)

export const Pause = (p) => (
  <Svg {...p}>
    <path d="M9 5v14m6-14v14" strokeWidth="3" />
  </Svg>
)

export const Star = ({ size = 16, ...p }) => (
  <svg
    width={size}
    height={size}
    viewBox="0 0 24 24"
    fill="currentColor"
    aria-hidden="true"
    focusable="false"
    {...p}
  >
    <path d="m12 3.4 2.75 5.55 6.15.9-4.45 4.35 1.05 6.15L12 17.45l-5.5 2.9 1.05-6.15L3.1 9.85l6.15-.9Z" />
  </svg>
)

export const Quote = (p) => (
  <Svg {...p}>
    <path d="M8.5 6.2A7.5 7.5 0 0 0 4 13v4.8h5.7v-5.6H6.6a5.6 5.6 0 0 1 3-4.3zm10 0A7.5 7.5 0 0 0 14 13v4.8h5.7v-5.6h-3.1a5.6 5.6 0 0 1 3-4.3z" />
  </Svg>
)

/* --- 主题 --- */

export const Sun = (p) => (
  <Svg {...p}>
    <circle cx="12" cy="12" r="4.1" />
    <path d="M12 2.8v2m0 14.4v2m9.2-9.2h-2M4.8 12h-2m15.7-6.5-1.4 1.4M6.9 17.1l-1.4 1.4m13 0-1.4-1.4M6.9 6.9 5.5 5.5" />
  </Svg>
)

export const Moon = (p) => (
  <Svg {...p}>
    <path d="M10.7 3.6a8.5 8.5 0 1 0 9.7 10 7.5 7.5 0 0 1-9.7-10Z" />
  </Svg>
)

export const Monitor = (p) => (
  <Svg {...p}>
    <rect x="3.6" y="4.5" width="16.8" height="12" rx="2.2" />
    <path d="M8.4 20h7.2m-3.6-3.5V20" />
  </Svg>
)

/* --- 语言 --- */

export const Globe = (p) => (
  <Svg {...p}>
    <circle cx="12" cy="12" r="8.5" />
    <ellipse cx="12" cy="12" rx="3.4" ry="8.5" />
    <path d="M4.4 8.5h15.2M4.4 15.5h15.2" />
  </Svg>
)

/* --- 睡眠功能 --- */

export const Clock = (p) => (
  <Svg {...p}>
    <circle cx="12" cy="12" r="8.65" />
    <path d="M12 7.3v4.9l3.2 1.9" />
  </Svg>
)

export const Waves = (p) => (
  <Svg {...p}>
    <path d="M3 8c2.8 0 3.3-2 5.5-2 2.1 0 3 2 5.2 2 2.3 0 2.9-2 5.3-2m-16 7.2c2.8 0 3.3-2 5.5-2 2.1 0 3 2 5.2 2 2.3 0 2.9-2 5.3-2m-14 7.2c2.2-.1 2.8-2 5.1-2 2.2 0 3 2 5.3 2 2.2 0 3-2 5.6-2" />
  </Svg>
)

export const Mic = (p) => (
  <Svg {...p}>
    <rect x="9" y="3.1" width="6" height="10.6" rx="3" />
    <path d="M5.6 11.2a6.4 6.4 0 0 0 12.8 0M12 17.6v3.3m-2.5 0h5" />
  </Svg>
)

export const AudioLines = (p) => (
  <Svg {...p}>
    <path d="M3.8 11v2" />
    <path d="M7.9 8.1v7.8" />
    <path d="M12 4.7v14.6" />
    <path d="M16.1 8.7v6.6" />
    <path d="M20.2 11v2" />
  </Svg>
)

export const Chart = (p) => (
  <Svg {...p}>
    <path d="M4 5v13a2 2 0 0 0 2 2h14m-12-5 4.1-4.2 3 2.5 4.4-5.7" />
  </Svg>
)

export const Layers = (p) => (
  <Svg {...p}>
    <path d="M3.5 8.3 12 3.8l8.5 4.5-8.5 4.5zm.9 4.6 7.6 4 7.6-4m-15.2 4.3 7.6 4 7.6-4" />
  </Svg>
)

export const Alarm = (p) => (
  <Svg {...p}>
    <circle cx="12" cy="13.5" r="7.55" />
    <path d="M9.2 2.7h5.6M12 2.7V6m4.9 1.8 1.5-1.4m-6.4 3.3v4l2.4 1.7" />
  </Svg>
)

/* --- 设备 --- */

export const Smartphone = (p) => (
  <Svg {...p}>
    <rect x="6.9" y="3" width="10.2" height="18" rx="2.4" />
    <path d="M10.7 17.8h2.6" />
  </Svg>
)

export const Tablet = (p) => (
  <Svg {...p}>
    <rect x="4.3" y="3.4" width="15.4" height="17.2" rx="2.5" />
    <path d="M10.2 17.7h3.6" />
  </Svg>
)

export const Battery = (p) => (
  <Svg {...p}>
    <rect x="3.2" y="7.6" width="15.5" height="8.8" rx="2.2" />
    <path d="M21 10.3v3.4M6.5 11.9h4.9" />
  </Svg>
)

/* --- 隐私 --- */

export const Lock = (p) => (
  <Svg {...p}>
    <rect x="5.2" y="10.5" width="13.6" height="10" rx="2.65" />
    <path d="M8.1 10.5V7.1a3.9 3.9 0 0 1 7.8 0v3.4M12 14.4v2.2" />
  </Svg>
)

export const Shield = (p) => (
  <Svg {...p}>
    <path d="M12 3.5 19.4 6v5.7c0 4.3-2.8 7.6-7.4 9-4.6-1.4-7.4-4.7-7.4-9V6zm-3 8.6 2.1 2.1 4-4.3" />
  </Svg>
)

export const DeviceLocal = (p) => (
  <Svg {...p}>
    <rect x="3.6" y="4.5" width="16.8" height="12" rx="2.2" />
    <path d="M8.4 20h7.2m-3.6-3.5V20m-2.6-9.7 1.8 1.8 3.5-3.6" />
  </Svg>
)

export const Trash = (p) => (
  <Svg {...p}>
    <path d="M4.5 7.2h15m-10.3 0V5.8A1.4 1.4 0 0 1 10.6 4.4h2.8a1.4 1.4 0 0 1 1.4 1.4v1.4m-8.7 0 1 11.2a1.7 1.7 0 0 0 1.7 1.6h6.4a1.7 1.7 0 0 0 1.7-1.6l1-11.2m-7.7 3.5v5.6m3.6-5.6v5.6" />
  </Svg>
)

/* --- 品牌（第三方应用商店） --- */

export const DownloadIcon = (p) => (
  <Svg {...p}><path d="M12 3v12m-4-4 4 4 4-4M4 16v4h16v-4" /></Svg>
)

export const QrIcon = (p) => (
  <Svg {...p}>
    <path d="M3 3h6v6H3zM15 3h6v6h-6zM3 15h6v6H3zM15 15h3v3h3m-6 0v3h3m3-9v2" />
  </Svg>
)

export const AndroidLogo = (p) => (
  <Svg {...p}>
    <path d="m6.4 7.5-2-3.2m13.2 3.2 2-3.2" />
    <path d="M1 18a11 11 0 0 1 22 0z" fill="currentColor" stroke="none" />
    <path d="M7 13h.1m9.8 0h.1" stroke="var(--android-eye, white)" strokeWidth="1.8" />
  </Svg>
)

export const AppleLogo = ({ size = 20, ...p }) => (
  <svg
    width={size}
    height={size}
    viewBox="0 0 24 24"
    fill="currentColor"
    aria-hidden="true"
    {...p}
  >
    <path d="M16.36 12.72c-.02-2.2 1.8-3.26 1.88-3.31-1.02-1.5-2.62-1.7-3.19-1.73-1.36-.14-2.65.8-3.34.8-.69 0-1.75-.78-2.88-.76-1.48.02-2.85.86-3.61 2.18-1.54 2.67-.39 6.62 1.11 8.79.73 1.06 1.6 2.25 2.74 2.21 1.1-.04 1.51-.71 2.84-.71 1.32 0 1.7.71 2.86.69 1.18-.02 1.93-1.08 2.66-2.14.83-1.22 1.18-2.4 1.2-2.46-.03-.01-2.3-.88-2.32-3.5zM14.2 6.3c.6-.74 1.01-1.75.9-2.77-.87.04-1.93.58-2.56 1.31-.56.65-1.05 1.69-.92 2.68.97.08 1.96-.49 2.58-1.22z" />
  </svg>
)

export const GooglePlayLogo = ({ size = 20, ...p }) => (
  <svg
    width={size}
    height={size}
    viewBox="0 0 24 24"
    fill="currentColor"
    aria-hidden="true"
    {...p}
  >
    <path d="M3.6 2.3a1 1 0 0 0-.6.92v17.56a1 1 0 0 0 .6.92l9.66-9.7L3.6 2.3Zm10.5 8.44 2.83-2.84-9.6-5.5 6.77 8.34Zm0 2.52-6.77 8.34 9.6-5.5-2.83-2.84Zm1.3-1.26 3.2 1.83c.9.52.9 1.82 0 2.34l-3.2 1.83-3.06-3.06 3.06-2.94Z" />
  </svg>
)
