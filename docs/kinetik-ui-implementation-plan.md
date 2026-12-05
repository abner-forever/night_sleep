# 夜深界面更新实施方案

状态为待确认。此次建议只试做「睡眠会话 → 白噪音设置」的展开与收起。原型使用仓库里的应用截图，保留夜景、会话页布局、白噪音设置及其视觉层级。

[交互预览](./kinetik-ui-prototype.html) · [Kinetik UI 调研](./kinetik-ui-research.md)

## 希望改善的体验

点击「白噪音」后，面板从入口所在的位置向上展开。收起时沿同一路径回到该行。最终打开后的面板位置和内容与现有界面一致。请用左右两列比较这段过渡，判断入口与面板之间的衔接是否比普通上下滑动更自然、夜间使用时是否安静。

预览左侧根据截图模拟常规滑入，右侧用截图实现局部展开，两侧都可点「完成」、点击遮罩或按 Escape 收起。声音、音量与时长是截图内容。宽屏可并排看，窄屏上下排列。系统减少动效开启时直接显示到位的状态。

设计参考 [Kinetik UI Morph Sheet](https://kinetik-ui.dev/components/morph-sheet) 的展开与收起节奏。官方组件针对 Expo，Flutter 端沿用现有组件实现。

## 确认后实施

1. 从 [睡眠会话页](../lib/features/session/presentation/sleep_session_page.dart) 和 [会话准备区](../lib/features/session/presentation/widgets/session_setup.dart) 核对入口与白噪音面板的调用关系。只对白噪音入口传递局部过渡所需的边界，具体动画接在该面板使用的会话路由上。现有 [SessionPanelTransition](../lib/features/session/presentation/session_panel_transition.dart) 提供进入、退出和拖动的基础。
2. 复用现有遮罩、深色主题、曲线及面板结构。保持手势返回、完成、试音、音量和时长的现有行为。入口超出可视范围、横屏空间不足或面板由其他入口打开时，沿用现有滑动过渡。系统减少动效时直接显示最终状态。
3. 在 Android 和 iOS 手机及平板检查看齐位置、打开和关闭、拖拽取消、系统返回、快速重复点击、焦点恢复及大字号。运行 `dart format`、`dart analyze`、`test/session_setup_page_test.dart`、`test/session_sheet_test.dart`、`test/noise_sheet_test.dart` 和 `test/sleep_session_page_test.dart`。涉及共享组件时补跑完整 `flutter test`。功能改动补记 CHANGELOG。

此次先比较动效，回顾页、导航和官网从实施范围中移出。若实际体验中两种方式差别不够明显，保留现有滑入。
