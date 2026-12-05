import './PhoneScreen.css'
import { useTheme } from '../../theme/ThemeProvider.jsx'

const SCREEN_NAMES = {
  home: '首页睡眠概览',
  session: '睡前会话',
  stats: '睡眠统计',
  'all-data': '历史记录',
  detail: '睡眠详情',
  settings: '设置',
  sounds: '助眠音效目录',
}

export default function PhoneScreen({ screen = 'home', device = 'phone', loading = 'lazy' }) {
  const { resolved } = useTheme()
  const prefix = device === 'tablet' ? 'ipad-' : ''
  const suffix = resolved === 'dark' ? '-dark' : ''
  return (
    <img
      className="actual-screen"
      src={`${import.meta.env.BASE_URL}screenshots/${prefix}${screen}${suffix}.webp`}
      alt={`${device === 'tablet' ? 'iPad' : 'iPhone'} 上的${SCREEN_NAMES[screen]}界面`}
      width={device === 'tablet' ? 1000 : 720}
      height={device === 'tablet' ? 1451 : 1565}
      loading={loading}
      decoding="async"
    />
  )
}
