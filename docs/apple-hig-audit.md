# 夜深 Apple HIG 设计审查与实施

2026-12-05。范围为 Flutter 手机和平板应用。应用服务与独立官网仅在应用内实际出现时纳入审查。优先验证 iOS / iPadOS 的导航与系统交互，共享控件按相同的可读性、触控与排版标准处理。

## 设计结论

**Critical issues。** 夜深的核心是快速开始睡眠、醒来后读懂真实记录。独立的夜色会话、月相和按真实时长生成的摘要是产品特征。优先修复辅助文字对比、手势的替代路径以及记录读取失败后的恢复，再检查导航、面板和设备适配。

## Critical

| 问题与源码 | Apple HIG | Flutter 实施 |
| --- | --- | --- |
| `lib/core/theme/app_tokens.dart:105` 的浅色辅助文字在页面底色上为 3.05:1，强调链接在浅色卡面上为 4.07:1。浅色错误、提醒和达标文案也低于 4.5:1。 | `accessibility.md › Vision`，小号文字对比指导值为 4.5:1。 | 调整全局文字与语义色。文字语义色与图表阶段色各自使用对应令牌。 |
| `lib/features/session/presentation/night_style.dart:22` 的低透明度文字叠在照片或深蓝面板上。场景说明、起床设置和结束提示需要辨认。 | `dark-mode.md › Dark Mode colors`，深色外观也应达到至少 4.5:1。 | 把会话次要信息提升到可读的不透明前景色，使用夜景照片和深蓝面板建立层次。主按钮使用统一的深蓝底和白字。 |
| `lib/features/session/presentation/widgets/hold_to_finish_button.dart:137` 的默认点击只显示长按提示。依赖普通激活的辅助技术难以执行结束。 | `accessibility.md › Mobility`，“Offer alternatives to gestures.” | 在 1.5 秒物理长按操作之外，为语义激活提供带取消的确认路径，确认后进入时长校验与评星。 |
| 原有数据库错误分支显示异常详情，三个主记录页面的错误卡在矮窗口或大字体下无法滚动。现从 `lib/features/sleep/presentation/widgets/sleep_records_error.dart:7` 提供统一状态。 | `layout.md › Adaptability`，“Be prepared for text-size changes.” `feedback.md › Best practices` 要求解释错误和恢复方式。 | 共用可重试状态，在当前页面提供重试操作。主标签让错误卡随内容滚动，二级页使用自身滚动容器。 |

## 改进优先级

- **High** · `ios/Runner/IosGlassControls.swift` 设置了原生破坏性弹窗的首选动作，`lib/core/widgets/confirm_dialog.dart` 需同时核对 Cupertino 回退。破坏性确认应清楚区分继续和取消。依据 `alerts.md › Buttons`。
- **High** · 质量评分面板未选择时「保存」与「跳过」结果相同。禁用无选择时的保存，使「跳过」成为明确的未评分路径。依据 `sheets.md › Anatomy`、`accessibility.md › Mobility`。
- **Medium** · 快捷按钮、弹层把手和导航需要跟随文字放大、较大点击区和减弱动态效果。使用共享样式实现可复用修复。依据 `typography.md › Supporting Dynamic Type`、`motion.md › Leveraging platform capabilities`。
- **Medium** · 保留紧凑窗口的四个同级标签和常规宽度的侧栏。使用宽度及安全区判断当前布局。iPhone Duo 折叠与保留区需要对应姿态验证。依据 `tab-bars.md › Platform considerations`、`designing-for-iphone-duo.md › Reserved regions`。

## 审核时的令牌与布局

下表记录本轮审核时的蓝色主题。当前暖色主题取值见 `lib/core/theme/app_tokens.dart`。

| 全局角色 | 浅色 | 深色 | 对比检验 |
| --- | --- | --- | --- |
| 页面 | `#F3F8FD` | `#0B192C` | 基底 |
| 卡片 | `#FFFFFF` | `#132741` | 内容表面 |
| 正文 | `#172033` | `#F4F8FF` | 对页面 15.23 / 16.57 |
| 辅助文字 | `#5B6C81` | `#8FA7C4` | 对卡片 5.38 / 6.09 |
| 文字强调 | `#245CCB` | `#77ADFF` | 对卡片 6.05 / 6.60 |
| 主要操作 | `#245CCB` | `#245CCB` | 白字 6.05，两种外观共用 |

沿用平台系统字体与中文回退。主要读数使用等宽数字，页面标题 29，导航标题 17，主操作 16，辅助说明 12–15，随系统字体缩放。首页在紧凑宽度保持上下阅读，在常规宽度使用侧栏，内容空间充足时分列，夜景仅集中在首页与睡眠会话的关键内容。

```text
紧凑宽度             常规宽度
┌──────────────┐     ┌──────┬─────────────┬─────────────┐
│ 夜景 · 昨夜摘要 │     │ 侧栏  │ 夜景 · 昨夜摘要 │ 时长与记录      │
│ 进入睡眠模式   │     │      │ 进入睡眠模式   │ 今夜舒适建议    │
│ 记录 · 建议    │     │      │ 助眠音效       │              │
│ 四个主标签     │     └──────┴─────────────┴─────────────┘
└──────────────┘
```

先验证对比、语义和触控，再处理失败恢复与面板操作，然后复拍。夜景、月相和等宽计时直接服务于睡前场景，品牌层毋须再叠加装饰。读数、图例和文字共同解释睡眠信息。

## 已实施的改动

| 顺序 | 实施 | 检查 |
| --- | --- | --- |
| 1 · 对比度与语义 | 共享辅助色 `#8290A1` → `#5B6C81`，浅色页面上 3.05 → 5.03。淡蓝操作文字 `#3478F6` → `#245CCB`，白色卡面上 4.07 → 6.05。浅色危险、提醒、达标色分别使用 `#B42443`、`#8A4C10`、`#176849`，在浅色弱表面上分别为 5.73、6.00、6.02。深色危险色在常用抬高表面上为 5.17。 | 对比度单测、iPhone / iPad 深浅截图。 |
| 2 · 可恢复状态 | 首页、回顾、统计、日历、全部数据、数据管理、表格预览共用可重试状态。加载指示器有读屏标签。失败状态只显示用户可操作的说明。 | 注入空数据、加载与异常。测试重试后读取成功。 |
| 3 · 会话与表单 | 主按钮白字在新底色上为 6.05。夜间面板使用 `#102640`，辅助色在该面板上为 7.59–8.58。标题和录音说明可换行。收起、完整设置、闹钟时刻、跳过评分等新增或扩大至 44 点触控区。辅助技术激活结束按钮进入确认弹窗，物理长按仍需满 1.5 秒。固定在底部的提示只说明睡眠期间的暗色外观，切换操作由夜景选择器就地提示。 | 会话手势、取消、减弱动态效果、评分、常见手机一屏布局测试。照片区域按截图另验，面板色值仅用于实底。 |
| 4 · 导航与弹层 | 二级标题随系统字号采用最多两行及实测高度。侧栏品牌说明和夜景横排提示可换行，补录日期在辅助字号下使用纵向布局。日历月切换 44 点，深色选中日期改用深色前景。常规音效定时选项可换行。共享弹层收起动作有读屏名称。减弱动态效果缩短按压及弹层过渡，增强对比度为 Flutter 玻璃控件提供更实的材质。破坏性确认保留取消和危险样式。 | 标准尺寸、矮屏、大小屏安全区、触控和原生导航。Flutter 玻璃回退使用可用的增强对比度信号。系统 UIKit 控件由 UIKit 适配。 |

引用的 Apple 原则可在 Apple Developer 查看。[Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) · [Layout](https://developer.apple.com/design/human-interface-guidelines/layout) · [Typography](https://developer.apple.com/design/human-interface-guidelines/typography) · [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets) · [Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts) · [Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode)

## 页与状态清单

四个主标签、17 个二级路由，以及开屏、引导和应用内弹层已做源码巡检。下表中截图名取前缀，`-light`、`-dark` 表示外观，`-bottom` 表示滚动到底。空白、加载和异常用内存数据库及测试夹具复现，截图数据属于演示或测试。截图索引按设备、状态和前后版本检索。[查看截图索引](../screenshots/apple-hig/index.html)

| 页面或流程 | 巡检状态 | 截图前缀 |
| --- | --- | --- |
| 启动和引导 | 开屏、首次引导 3 步、完成后进入首页 | `launch`、`onboarding-` |
| 首页 | 有演示记录、工具区、底部历史、加载、空库、读取异常、轻拉与深拉及松手回弹 | `home-` |
| 睡眠日历 `/calendar` | 月视图、记录选中、无记录、加载、错误 | `calendar-` |
| 睡眠详情与声音 | 详情、底部操作、声音卡展开。源码和测试核对未分析、文件缺失、人工标注与疑似事件 | `detail-` |
| 回顾 | 仅演示、空库、加载、错误、实际记录表单和选择一晚 | `review-`、`log-` |
| 统计 | 默认周期有数据、图表底部、加载、空库、错误。周期与柱选中由 Widget 测试校验 | `statistics-`、`stats-` |
| 全部数据 `/stats/all` | 记录、空库、加载、错误。周、月、年切换由 Widget 测试校验 | `history-` |
| 手动补录 `/log/new` / 编辑 `/log/edit` | 新建、编辑、缺少目标、表单末尾、日期与时间选择。跨日和无效时长由测试校验 | `manual-entry-`、`edit-`、`date-picker-`、`time-picker-` |
| 睡眠会话 `/sleep/session` | 睡前设置、进行中、长按进度、时长异常、评星。后台、跨午夜、恢复和丢弃由测试校验 | `session-`、`quality-` |
| 普通助眠与会话白噪音 | 主入口、两种弹层、默认与空分类、定时。播放器的停止、错误和计时由测试校验 | `sound-sheet-`、`session-sounds-`、`flow-noise-` |
| 设置 | 全部入口、侧栏、缓存与天气定位项 | `settings-` |
| 外观 `/settings/appearance` | 跟随系统、浅色、深色、返回 | `appearance-` |
| 睡眠设置 `/settings/sleep` | 目标、通知和录音未启用、底部存储动作。权限拒绝与保存有测试覆盖 | `sleep-settings-` |
| 睡眠导入 `/settings/import` | 数据渠道、禁用入口 | `sleep-import-`、`flow-import-` |
| 睡眠洞察 `/settings/insight` | 无凭证、表单与输入焦点。服务商列表、余额、模型加载与失败由替身测试校验 | `insight-` |
| 数据管理 `/settings/export` | 记录读取、加载、异常、无可导出数据、动作禁用 | `data-management-` |
| 导出预览 `/settings/export/preview` | 空、加载、异常、表格 | `export-preview-` |
| 备份恢复 `/settings/restore` | 初始页。有效/损坏备份、恢复结果和取消选择由替身测试校验 | `backup-restore-` |
| 演示数据 `/settings/demo` | 演示数据可辨识、清除入口。取消和仅删除演示数据由测试校验 | `demo-settings-` |
| 事件日志 `/settings/event-log` | 本地日志列表和末尾。空列表、导出、清空由测试校验 | `event-log-` |
| 关于 `/settings/about` | 应用信息、版本入口、iOS 支持状态。Android 更新流程由测试校验 | `about-` |
| 隐私协议 `/settings/about/privacy` | WebView 初次加载。网络超时与重新加载由测试校验 | `privacy-`、`flow-privacy-` |
| 罗盘与说明 `/settings/compass`、`/settings/compass/manual` | 模拟器显示的罗盘、无可用传感器状态、说明顶部与末尾 | `compass-` |
| 确认与反馈 | 破坏性确认、取消、导入不可用反馈、记录重试。系统权限、原生文件窗口与送达通知见下方补验。 | `flow-destructive-confirm`、`flow-import-disabled` |

## 复现

Flutter 3.50.1、Dart 3.14.0、iOS 27.2。巡检使用单独的 iPhone 18 Pro 与 iPad Pro 11 英寸（M5）模拟器。

```bash
NO_PROXY=127.0.0.1,localhost flutter test integration_test/visual_upgrade_test.dart \
  -d <device-id> --no-pub --no-uninstall --dart-define=DEMO_DATA=true \
  --dart-define=VISUAL_HOLD_SECONDS=1 \
  --dart-define=VISUAL_SCREENSHOT_DIRECTORY=hig-audit --reporter expanded
```

通过 `xcrun simctl get_app_container <device-id> com.example.nightSleep data` 定位应用容器，PNG 保存在 `Library/Application Support/hig-audit/`。工具开关 `SKIP_LIGHT_RECORD_MATRIX` 用于单独补拍已完成的浅色矩阵之外的状态。通过 `simctl ui` 设置系统辅助字号和增强对比度，使用 `--name '巡检补充交互与系统字号' --dart-define=VISUAL_LARGE_TEXT=true` 单独跑无障碍用例。

## 验证结果

- `dart analyze` 无问题，`flutter test --no-pub --reporter expanded` 全部 1,095 项通过，`git diff --check` 通过。
- iPhone 与 iPad 主巡检通过，检查四个主标签、17 个二级路由、深浅外观与主要弹层。补充巡检通过，包含加载、空库、读取失败、选取器、评星、进行中会话、长按进度和时长过短。iPhone 另验证定时播放及首页回弹。
- 两台设备均使用 iOS 系统最大辅助字号及增强对比度检查日历、睡眠设置、导入、洞察、隐私协议、补录、会话准备和助眠音效。修复了侧栏品牌、补录日期与夜景选择器实际出现的溢出。
- 保存改动前 68 张与改动后 407 张 PNG。基准保存了浅色样本，优化后截图覆盖深浅色与补充状态。部分页面首尾处内容可以一屏显示，对应截图会相同。

| PNG | iPhone 18 Pro | iPad Pro 11 英寸 |
| --- | ---: | ---: |
| 改动前 | 11 | 57 |
| 改动后 | 217 | 190 |

## 系统交互补验与实施

使用 Xcode 27.2 的专用 iPhone 18 Pro、iPad Pro 11 英寸（M5）和 iPhone Duo。系统截图由 `simctl io screenshot` 从模拟设备屏幕取得，包含系统状态、权限弹窗和窗口边界。所有记录与联网服务数据都为合成验收数据。[按设备和状态检索](../screenshots/apple-hig/index.html)

| 检查 | 实际经过 | 已实施 |
| --- | --- | --- |
| 录音权限 | iPhone 拒绝后开关回到关，iPad 首次弹窗可读、允许后开关开启，录音占用仍显示没有片段。 | 缩短 `NSMicrophoneUsageDescription`，明确在睡眠会话中记录有声片段且保存在本机。设置页用相同的描述，保留拒绝后的系统设置入口。 |
| 通知权限与送达 | 比较首请求前、首次系统询问、拒绝和允许。iPad 按合成偏好配置 12:58，等待应用正常启动调度，观察到原生就寝通知横幅。 | 在 iOS 读取 `UNAuthorizationStatus`，区分尚未询问、已拒绝与可用。从系统设置回来时重新读取授权。共享时间滚轮有独立的小时、分钟和调节语义。 |
| 原生文件选择与分享 | 原生选取器打开及取消。测试默认目录损坏备份，再以有效 JSON 恢复一条记录。实际导出的 JSON 从本机回环下载到「下载」，在系统文件 App 中展开共享面板并关闭。将同一文件通过原生选取器选回，确认预览与重复记录跳过。 | iOS 保存允许 `path_provider` 返回的应用缓存目录，并验证源文件位于本应用临时区域。备份页增加独立、至少 44 点高的「选择文件」入口，隔离主次按钮读屏焦点，结果和错误使用实时播报。 |
| 天气联网 | 模拟器实际请求回环 HTTP 服务，逐帧验证 503、重试加载、200 成功与首页温度、城市和建议的排版。未配置状态由 Widget 测试验证。 | 设置区分定位、加载、失败重试、未配置与成功。重试进行中优先显示加载态。修正定位授权与官网隐私说明，明确用于请求天气的坐标精度。 |
| iPhone Duo | 用 Device Hub 的 Closed、Partially Open、Open 切换真实模拟屏幕。外屏使用紧凑底栏，半折及展开使用宽屏侧栏。打开侧栏的设置后折叠，当前标签仍是设置。 | 紧凑首页的夜景底图铺满屏幕，读数、操作和底栏继续避让保留区。窄窗口与页面留白采用同一窗口宽度。 |
| iPad 双窗并排 | 通过 iPadOS 窗口菜单把夜深与文件 App 左右排列，复现系统窗口按钮盖住返回键。最大辅助字号及增强对比度下，滚动正文透入吸顶标题，两项备份操作横排后过于拥挤。修正后在同一并排状态复拍，并验证返回和选择文件。 | 共享页面顶部为窗口控件预留空间。辅助字号下备份主次操作纵排。大字号或增强对比度下，吸顶标题滚动后使用实色底板。 |
| 布局、图标及组件 | 复查窄窗文字换行、夜景边缘、标签选中、表单与弹层的可达性，以及弹层、按压与滚轮状态的切换。 | 罗盘入口复用同线宽的 `AppIcons` 图标。宽屏侧栏提供 44 点触控区、选中语义和减弱动态效果。通用列表行与主操作提供显式角色，日期与时间滚轮各列可独立读屏调节，保留首尾回绕及日期边界。 |

| 截图组 | 查看原图 |
| --- | --- |
| 录音 | [拒绝状态](../screenshots/apple-hig/system/iphone/microphone-and-notification-denied.png) · [新授权说明](../screenshots/apple-hig/system/ipad/microphone-prompt.png) · [授权成功](../screenshots/apple-hig/system/ipad/microphone-authorized.png) |
| 通知 | [首次询问前](../screenshots/apple-hig/system/ipad/notification-not-requested.png) · [系统弹窗](../screenshots/apple-hig/system/iphone/notification-prompt.png) · [已授权计划](../screenshots/apple-hig/system/ipad/notification-authorized.png) · [实际到达](../screenshots/apple-hig/system/ipad/notification-delivered.png) |
| 文件 | [取消选择](../screenshots/apple-hig/system/ipad/file-picker-cancelled.png) · [损坏备份](../screenshots/apple-hig/system/ipad/backup-invalid.png) · [恢复结果](../screenshots/apple-hig/system/ipad/backup-restored.png) · [导出失败](../screenshots/apple-hig/system/ipad/export-failure-before.png) · [导出成功](../screenshots/apple-hig/system/ipad/export-success.png) · [系统分享](../screenshots/apple-hig/system/ipad/file-share-sheet.png) · [关闭分享](../screenshots/apple-hig/system/ipad/file-share-cancelled.png) · [原生选取](../screenshots/apple-hig/system/ipad/file-picker-select.png) · [选取后预览](../screenshots/apple-hig/system/ipad/file-selected-preview.png) |
| 联网 | [HTTP 503](../screenshots/apple-hig/system/iphone/weather-http-failure.png) · [重试加载](../screenshots/apple-hig/system/iphone/weather-http-loading.png) · [请求恢复](../screenshots/apple-hig/system/iphone/weather-http-success.png) · [首页天气](../screenshots/apple-hig/system/ipad/weather-home-success.png) |
| Duo 折叠 | [折叠外屏修复前](../screenshots/apple-hig/system/duo/closed-home-before.png) · [折叠外屏修复后](../screenshots/apple-hig/system/duo/closed-home.png) · [半折内屏](../screenshots/apple-hig/system/duo/partial-home.png) · [展开内屏](../screenshots/apple-hig/system/duo/open-home.png) · [折叠后保留设置](../screenshots/apple-hig/system/duo/closed-settings.png) |
| iPad 分屏 | [并排修复前](../screenshots/apple-hig/system/ipad/tiled-restore-before.png) · [并排修复后](../screenshots/apple-hig/system/ipad/tiled-restore.png) · [最大字号修复前](../screenshots/apple-hig/system/ipad/tiled-assistive-before.png) · [最大字号修复后](../screenshots/apple-hig/system/ipad/tiled-assistive.png) |

系统与交互依据见 Apple Developer 和 Apple Support。[Designing for iPhone Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo) · [Activity views](https://developer.apple.com/design/human-interface-guidelines/activity-views) · [授权状态](https://developer.apple.com/documentation/usernotifications/unauthorizationstatus/notdetermined) · [采用 Liquid Glass](https://developer.apple.com/documentation/TechnologyOverviews/adopting-liquid-glass) · [iPad 多任务](https://support.apple.com/en-us/125309)

### 补验结果

- `dart analyze` 无问题，完整 Flutter 测试 1,099 项通过，`git diff --check` 和 `plutil -lint` 通过，iOS 模拟器构建成功。官网 `npm run check` 11 项通过，`npm run build` 成功。
- 新增 42 张系统交互 PNG，iPhone 9 张、iPad 25 张、Duo 8 张。索引共 446 个检查点、517 张 PNG。早期应用视图图组含部分自动化触点标记，屏幕级资料可用「系统交互」筛选。

## 尚待真机验证

- 真机录音质量、锁屏后的后台录音与长时恢复，及罗盘实体动作和实际磁北感应。
- 第三方睡眠洞察账号、余额和生产天气接口。本轮没有使用第三方凭证。
- iPad 模拟器原生选取器的一次应用目录浏览返回「内容不可用」。默认目录读写与「下载」位置的原生选取已通过，真机仍需复核同名应用文件夹的浏览表现。[系统目录错误截图](../screenshots/apple-hig/system/ipad/file-picker-directory-unavailable.png)
