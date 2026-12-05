# Kinetik UI 调研

调研日期 2026-11-14。以下以用户给出的 kinetik-ui.dev 为准。

## 技术兼容性

Kinetik UI 是 Expo / React Native 的动效源码库。官方要求 Expo SDK 54 或以上、启用 New Architecture，并使用开发构建。初始化会复制主题令牌和动效预设，安装 Reanimated 与 Worklets。添加组件会复制 TSX，并用 Expo 安装对应 SDK 的依赖。Registry 的 shadcn 命令也是源码分发入口，组件文档仍列出 React Native 依赖。官网标注 MIT，正式实施采用 Flutter 独立实现。以后若复制上游源码，再记录具体版本、文件来源和许可声明。[官方入门](https://kinetik-ui.dev/docs/getting-started) · [官方 Registry](https://kinetik-ui.dev/registry)

「夜深」应用使用 Flutter，官网使用 React DOM / Vite，分别见 [Flutter 项目配置](../pubspec.yaml) 和 [官网项目配置](../website/package.json)。官方组件的浏览器演示可以用于体验交互。对本项目，优先在 Flutter 中复用已有主题、绘图和弹层组件来实现设计，官网接入单独评估。

## 组件取舍

| 组件 | 官方交互 | 「夜深」里的用法 |
| --- | --- | --- |
| Vital Arcs | 将少量指标与一个主评分放在同一摘要内，弧线表达 0–100 的目标进度。源组件使用 React Native Skia 和 Reanimated，减少动态效果时直接显示终值。 | 首页最适合先试，落点是现有 [SleepHeroCard](../lib/features/home/presentation/widgets/sleep_hero.dart)。借鉴主读数与辅指标的层级，用实际睡眠时长与入睡、起床时间。评分和进度仅在存在有效数据及明确分母时显示。真实睡眠阶段沿用现有阶段图。见 [Vital Arcs 文档](https://kinetik-ui.dev/components/vital-arcs)。 |
| Morph Sheet | 底部浮层在多个高度间吸附，从内缩卡片展开为全宽面板，支持背景模糊。源组件使用 Expo Blur、Gesture Handler 和 Reanimated。 | 适合试点 [助眠音效弹层](../lib/features/sleep/presentation/sheets/noise_sheet.dart)。基于现有 AppSheet 验证紧凑态和展开态，先保证音效选择、滚动和关闭手势可独立完成。宽屏沿用项目弹层规则。见 [Morph Sheet 文档](https://kinetik-ui.dev/components/morph-sheet)。 |
| Dock Bar | 悬浮导航项随手指放大，滑动时预览，松手选中，也支持直接点击。源组件使用 Gesture Handler 和 Reanimated。 | 现有 [AppShell](../lib/app/app_shell.dart) 已区分底部标签和宽屏侧栏。若试用，优先借鉴选中项和按压反馈，将手指滑选与放大留作后续可选项。见 [Dock Bar 文档](https://kinetik-ui.dev/components/dock-bar)。 |

官方将共享令牌、减少动态效果、读屏标签和触摸目标作为组件设计原则。Flutter 实现可复用 [AppTokens](../lib/core/theme/app_tokens.dart)，给图形提供等价文字语义，允许系统关闭非必要动效，对动效与触控的验收以 Flutter 实机为准。[Kinetik UI 设计原则](https://kinetik-ui.dev/#principles)
