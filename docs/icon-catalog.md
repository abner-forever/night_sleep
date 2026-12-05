# 夜深图标清单

界面图标采用 24 × 24 矢量网格，使用圆头、圆角和主题色。导航、工具栏和表单操作统一使用线框，导航选中时加粗。iOS 原生玻璃导航和 Flutter 底栏使用同一组路径。

## App 界面

| 用途 | 图标 |
| --- | --- |
| 导航与编辑 | 首页 `home`、罗盘 `compass`、设置 `gear`、统计趋势 `chart`、查看日历 `calendar`、编辑 `pen`、说明手册 `book` |
| 方向与状态 | 左箭头 `chevronLeft`、右箭头 `chevronRight`、上箭头 `chevronUp`、下箭头 `chevronDown`、对勾 `check`、信息 `about`、刷新 `refresh`、旋转手机 `rotateDevice` |
| 睡眠与回顾 | 月牙 `moon`、睡眠手账 `reviewJournal`、睡眠 `sleep`、入睡 `bed`、起床 `sun`、时间 `clock`、计时器 `timer` |
| 声音与操作 | 声音入口 `music`、播放 `play`、停止 `stop`、音量 `volume`、静音 `soundOff`、波形 `wave`、鼾声 `snore`、梦话 `bubble`、长按结束 `holdEnd`、删除 `trash` |
| 环境音 | 森林 `forest`、火焰 `fire`、海浪 `ocean`、雨滴 `rain`、风扇 `fan`、溪流 `stream`、风 `wind` |
| 外观与洞察 | 外观 `sparkle`、洞察 `ai` |
| 底栏 | 首页 `home`、回顾 `log`、统计 `stats`、设置 `settings`，各有默认和选中态 |

源文件见 [AppIcons](../lib/core/widgets/app_icons.dart)。iOS 系统返回按钮使用左箭头路径，日历切换使用左右箭头。

功能入口使用 Phosphor Duotone 2.1.1 的 SVG，按用途选择主题色。设备导入使用腕表，备份使用数据库，助眠音效使用耳机。资源与 [MIT 许可证](../assets/icons/phosphor/LICENSE) 一同打包。

睡眠质量五档使用同系列双色表情，从皱眉到眨眼微笑。选中后使用实心圆底和反色表情。

回顾的记录来源分别使用笔、月星和导入文件。统计图例和声音汇总共用暖色波形（打鼾）与青色对话气泡（梦话）。睡眠会话的音效、起床闹钟和声音录制分别使用耳机、闹钟和麦克风。

## 官网

| 用途 | 图标 |
| --- | --- |
| 导航与按钮 | 前往 `ArrowRight`、对勾 `Check`、关闭 `Close`、菜单 `Menu`、下拉 `ChevronDown`、播放 `Play` |
| 内容与主题 | 星级 `Star`、引语 `Quote`、浅色 `Sun`、深色 `Moon`、跟随系统 `Monitor`、语言 `Globe` |
| 睡眠功能 | 时间 `Clock`、环境音 `Waves`、麦克风 `Mic`、声音 `AudioLines`、趋势 `Chart`、层叠 `Layers`、计时 `Alarm` |
| 设备与隐私 | 手机 `Smartphone`、平板 `Tablet`、电池 `Battery`、锁 `Lock`、隐私防护 `Shield`、本机保存 `DeviceLocal`、删除 `Trash` |
| 第三方标志 | Apple `AppleLogo`、Google Play `GooglePlayLogo`，沿用品牌标志 |

源文件见 [官网 Icons](../website/src/components/ui/Icons.jsx)。

## 品牌与平台资源

| 图标 | 来源和使用位置 |
| --- | --- |
| 弯月与酣睡的猫头鹰 | [品牌源图](../assets/branding/app-icon.svg)。用于 iOS、Android 启动图标和应用内「关于」，也是官网 Logo、标签页与品牌二维码的来源。 |
| 描线声波开屏 | [Flutter 开屏标志](../lib/features/onboarding/presentation/splash_screen.dart)。声波随开屏动画逐段绘制。 |
| 会话月牙 | [睡眠会话](../lib/features/session/presentation/widgets/sleep_moon_mark.dart)中央的独立矢量插图。 |
| 单色通知月牙 | [Android 通知](../android/app/src/main/res/drawable/ic_notification.xml)状态栏图标，用于本地提醒和录音前台服务。 |

用 `flutter test tool/generate_app_icons.dart` 从源图更新启动图标、iOS 原生导航资源和官网 favicon。
