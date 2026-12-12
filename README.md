<div align="center">

<img src="assets/branding/app-icon.svg" width="112" alt="夜深">

# 夜深 · night_sleep

**本地优先的睡眠记录应用。数据留在设备上，不上传。**

[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android-lightgrey)](#平台支持)
[![Flutter](https://img.shields.io/badge/Flutter-3.50.1-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14.0-0175C2?logo=dart)](https://dart.dev)
[![Local-first](https://img.shields.io/badge/data-local--first-3E8E7E)](#数据与隐私)

中文界面采用 [Native 设计规范](DESIGN.md)，使用雾色背景、磨砂玻璃面板与琥珀色点缀，支持浅色和深色主题。
手机与 iPad 均使用悬浮标签栏，宽屏另有独立的音效入口。睡前会话保留独立的深色夜景，音效面板支持试听、音量与定时。

</div>

---

## 它是什么

用手机记一晚的睡眠：几点睡、几点醒、睡得怎么样，顺便在睡梦中录下有声响的片段，由端侧模型
判断哪些「疑似打鼾 / 疑似人声」——**判定在设备上跑，录音不出机器**。

它**不测量任何东西**。起止时刻来自你按下的按钮，睡眠阶段只有你自己导入或设备给的数据才会显示。
理由见下面的[设计原则](#设计原则)。

## 特性

**记录与统计**

- 睡眠记录、7 / 14 / 30 天统计；**全部记录可按周 / 月 / 年翻阅**，一次看一个周期、左右翻页
- 「回顾」为最近一晚补充主观感受（五档命名状态 + 四类事件 + 备注），可换一晚、可编辑、可删除
- 睡眠评分：本地估算与模型给的分数在界面上分别标成「估算 NN」与「评分 NN」，不混为一谈

**睡前与夜间**

- 睡前会话两态（入睡前 / 睡眠进行中），八种夜景氛围：流星夜 · 极光 · 深海 · 月海 · 云上 ·
  萤火 · 银河 · 雨夜
- 助眠音效 5 条实景录音：海浪 · 篝火 · 森林 · 溪流 · 风，支持音量、定时、切换
- 就寝 / 起床本地通知，以及会话内的一次性起床闹钟
- 长按 1.5 秒结束睡眠（防误触），就地评星

**夜间录音与自动判定**

- 会话期间采集 16 kHz 单声道 PCM，按振幅切出「有声响的片段」，一段一个 WAV
- **端侧 YAMNet 模型**逐窗判定：鼾声按整段均分（另认连续两窗的短事件）、人声按整段均分；
  鼾声 ≥ 0.40、人声 ≥ 0.70，都没过就记「杂音」（数字静音仍留「待标注」）
- **机器只说「疑似」与「杂音」，不给概率**——界面上摆的是测出来的分与判定线，
  让你能直接否掉它
- **人标的永远优先，机器永不覆盖人标的**
- Android 用前台服务保着麦克风，退到后台 / 锁屏继续录；平台静音麦克风时**如实说出来**，
  那颗「录音中」的灯不亮

**数据**

- 导出含录音的 ZIP 完整备份，支持从备份恢复；CSV（记录 + 阶段两张表）可逐格预览，JSON 为不含音频的结构化存档。Android 10 及以上默认写入 `下载/夜深`，可持久换成其他目录；Android 9 及以下使用应用文件目录。恢复页默认读取同一目录的最新备份，也可手动选择其他文件
- 设置 → 数据与隐私 → 睡眠数据管理：统一提供导出与从备份恢复；恢复支持 ZIP 和旧 JSON，先预览再确认，按记录 ID 去重并保留本机已有版本。恢复录音仍遵循最近 7 晚的保留规则；不恢复设置、密钥或进行中的睡眠会话。CSV 不用于恢复，已清理或旧存档未包含的音频无法补回
- 助眠音效、自绘图标集、滚轮选择器、罗盘（二十四山 · 后天八卦）
- 可选的睡眠洞察：接任意 OpenAI 兼容服务商，Key 存系统钥匙串

## 平台支持

| 平台 | 状态 |
| --- | --- |
| iOS | ✅ 已构建、模拟器跑通；**真机安装尚未实测** |
| Android | ✅ 已构建、真机跑通（MI 9 / API 30），有前台服务 |

应用面向手机和平板，保留 Android / iOS 工程及宽屏布局；macOS 与 Flutter Web 工程已移除。
独立官网位于 `website/`，继续保留。

## 截图

> 这些截图采集于 2026-10-23，展示 Native 改版前的界面，来自 iPhone 16 Pro 与 iPad Pro 11 英寸（M4）竖屏模拟器，包含演示数据。
> 以下为应用渲染截图，不包含原生状态栏与手势条；展示界面和交互布局，不代表真实睡眠测量。

### 手机

<table>
  <tr>
    <td align="center"><img src="docs/images/home.png" width="230" alt="iPhone 浅色首页"><br><sub><b>首页</b> · 夜景与昨夜睡眠卡片</sub></td>
    <td align="center"><img src="docs/images/session.png" width="230" alt="iPhone 睡前会话"><br><sub><b>睡前会话</b> · 夜景与就寝设置</sub></td>
    <td align="center"><img src="docs/images/sounds.png" width="230" alt="iPhone 白噪音设置"><br><sub><b>声音面板</b> · 音量与定时</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/stats.png" width="230" alt="iPhone 睡眠统计"><br><sub><b>统计</b> · 7 / 14 / 30 天趋势</sub></td>
    <td align="center"><img src="docs/images/all-data.png" width="230" alt="iPhone 历史记录"><br><sub><b>历史记录</b> · 按周 / 月 / 年翻阅</sub></td>
    <td align="center"><img src="docs/images/detail.png" width="230" alt="iPhone 睡眠详情"><br><sub><b>睡眠详情</b> · 声音与判定依据</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/settings.png" width="230" alt="iPhone 应用设置"><br><sub><b>设置</b> · 外观、睡眠与数据管理</sub></td>
    <td align="center"><img src="docs/images/home-dark.png" width="230" alt="iPhone 深色首页"><br><sub><b>深色主题</b> · 安静的深蓝卡片</sub></td>
  </tr>
</table>

### iPad

<table>
  <tr>
    <td align="center"><img src="docs/images/ipad-home.png" width="350" alt="iPad 首页与侧栏导航"><br><sub><b>首页</b> · 侧栏与宽屏卡片</sub></td>
    <td align="center"><img src="docs/images/ipad-stats.png" width="350" alt="iPad 浅色统计"><br><sub><b>统计</b> · 更舒展的图表与记录</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/ipad-stats-dark.png" width="350" alt="iPad 深色统计"><br><sub><b>深色统计</b> · 同一套阅读层级</sub></td>
  </tr>
</table>

官网的「应用预览」可切换概览、会话、助眠音效目录、统计和设置，同时查看手机与 iPad 界面；截图随官网深浅主题切换。

### 重新采集

运行当前视觉巡检，分别指定手机和平板设备 ID。开启 `VISUAL_HOLD_SECONDS` 后，脚本会保存截图并输出 `VISUAL_SAVED <路径>`：

```bash
NO_PROXY=127.0.0.1,localhost flutter test integration_test/visual_upgrade_test.dart \
  -d <设备ID> --dart-define=VISUAL_HOLD_SECONDS=1 --reporter expanded
```

测试运行期间将日志中的截图复制到 `screenshots/<本轮目录>/iphone/` 或 `ipad/`，避免测试卸载应用后丢失。
巡检会核对导航和弹层，结束后恢复原主题并核对记录 ID；不保存补录、不删除记录、不开始录音。
确认截图后，用安装了 Pillow 的 Python 更新 PNG 与 WebP：

```bash
python3 tool/update_website_screenshots.py screenshots/<本轮目录>
```

`screenshots/` 是忽略的巡检临时产物；精选 PNG 存入 `docs/images/`，官网 WebP 存入 `website/public/screenshots/`。
手机和平板图片保留各自的原始比例，不通过裁切或拉伸模拟宽屏。更多验收范围见 [`docs/ui-upgrade-validation.md`](docs/ui-upgrade-validation.md)。

## 快速开始

### 环境要求

- **Flutter stable**，本仓基线 `3.50.1`（Dart `3.14.0`）
- **iOS**：需要 Xcode 26 或更新版本和 CocoaPods。`tflite_flutter` 尚不支持 Swift Package
  Manager，项目通过 `pubspec.yaml` 关闭 SwiftPM，使用 CocoaPods 解析插件依赖
- **Android**：需要 Android SDK 与 **JDK 17**（`flutter_local_notifications` 要求 Java 17）。
  Android Studio 不是必需的，有 SDK + JDK 就能 `flutter build apk`

### 运行

```bash
git clone https://github.com/abner-forever/night_sleep.git
cd night_sleep
flutter pub get
dart run build_runner build     # 必须；见下
flutter devices                 # 查看手机、平板或模拟器的设备 ID
flutter run -d <设备ID> --dart-define-from-file=config/dev.json
```

> ⚠️ **新检出一定要先跑 `build_runner`。** `lib/core/database/app_database.g.dart` 由 Drift 生成、
> 且已 gitignore，缺了它 `flutter analyze` / `flutter test` 会报几百条
> `Undefined name 'ActiveSessionsCompanion'` 之类的错。改表结构后同理。

**演示数据**默认只在 debug 构建里安装，Beta 和正式环境关闭演示数据，可以强制开关：

```bash
flutter run -d <设备ID> --dart-define=DEMO_DATA=true     # 强制开启
flutter build apk --dart-define=DEMO_DATA=false    # 发布构建强制关闭
```

**Flutter 环境配置**通过 `--dart-define-from-file` 在编译时加载。在 VS Code 的「运行和调试」中选「夜深 · 开发」后按 F5，或执行 `bash tool/run_local.sh`。普通 `flutter run` 不会自动读取 JSON。旧的根目录 `.env.local` 不再生效。

| VS Code 启动项 | 配置文件 | 天气服务 | Android 发布分支 |
| --- | --- | --- | --- |
| 开发、性能分析 | `config/dev.json` | `https://foreverheart.top/api` | 无 |
| Beta | `config/beta.json` | `https://beta.foreverheart.top/api` | `beta` |
| 正式、正式发布 | `config/prod.json` | `https://foreverheart.top/api` | `main` |

前三个启动项均可在模拟器上调试。性能分析和正式发布分别使用 profile 和 release 模式。配置随仓库公开，只放客户端公开参数。和风天气密钥仅保存在服务端。

**天气服务**优先使用配置中的 `WEATHER_API_BASE_URL`。未传地址的 debug 构建才会按顺序探测本地服务：

- 本机：`http://localhost:8080/api`（iOS 模拟器与 `adb reverse` 都走这条）
- Android 模拟器：`http://10.0.2.2:8080/api`

地址必须带 `/api` 前缀，且是 `https://`——release 构建不允许明文 HTTP
（Android `network_security_config.xml` 与 iOS `Info.plist` 只为本机调试留了例外）。

探测是 `GET /api/health`，单次 800ms 超时；`10.0.2.2` 在真机上不存在、连过去是
静默丢包，所以本地没起服务时每次启动会多花约 0.8 秒才决定「没有天气」。

首次运行服务：

```powershell
cd server
npm ci
Copy-Item .env.example .env
# 填写和风天气 QWEATHER_* 配置；模拟器联调时再设置 WEATHER_DEFAULT_LOCATION=上海
npm run dev
```

服务接口为 `GET /api/weather?location=上海`，Swagger 位于 `http://localhost:8080/api/docs`。
城市无法解析时返回 404，上游不可用或配置缺失时返回 503，不返回占位天气。
未传位置时，服务会使用 `WEATHER_DEFAULT_LOCATION`，或用公网请求 IP 做城市级定位；
App 只把两位小数的经纬度（或城市名）发给自家服务端，不发送睡眠记录、备注或音频。
服务也可通过 `wrangler.jsonc` 部署到 Cloudflare Worker；Cloudflare 项目必须选择 Worker，
不能使用静态 Pages 部署，密钥在 Variables and Secrets 中配置。

#### 天气的位置从哪来

首页天气按下面的顺序取位置，前一条有值就不看后面的：

1. 用户在「设置 → 天气定位」授权后拿到的坐标；
2. `--dart-define=WEATHER_LOCATION` 指定的城市（联调时想固定看某个城市就用它）；
3. 设备**已经授权过**定位时的静默取值（只查权限，不弹框）；
4. 什么都不带，由服务端按请求 IP 兜底——**仅桌面端**。移动端（Android/iOS）拿不到
   位置时不会发请求，首页隐藏天气卡：国内宽带与移动网络的 IP
   归属地经常不在所在城市（深圳的出口登记成广州是典型），显示一个错到邻市的天气，
   比如实说「没有位置」糟糕得多。

坐标以 `location=经度,纬度` 发出去（两位小数，约 1 km），服务端再用和风 GeoAPI 的坐标反查
换成城市名——**App 里没有地图 SDK，也不做逆地理编码**，所以不会出现「先猜个城市名再传」那种错位。

**定位权限只在用户点「天气定位」时申请，启动时不弹。** 只申请「大致位置」
（`ACCESS_COARSE_LOCATION`，iOS 侧是 `NSLocationWhenInUseUsageDescription`）：城市级天气
不需要精确到楼栋。拒绝、永久拒绝、系统定位总开关关着、定位超时这四种情况，卡片给的出路不同
（重试 / 去设置），不会一律写成「稍后重试」。

Android 上**不用 `geolocator` 取坐标**，而是自己问系统的 network provider。原因是 geolocator 把
provider 固定选成 GPS（`LocationManagerClient.determineProvider()` 的顺序是
`passive → fused(API 31+) → GPS → NETWORK`），只要 GPS provider 处于「可用」状态就永远轮不到
network，而「可用」不代表「有信号」——室内它一个 fix 都给不出来。小米 9（Android 11 / MIUI 12.5）
实测：融合定位、LocationManager low/medium/best、位置流四条路径全部超时（15–20 秒，请求还被系统
标成 `ACCURACY_BLOCK`），而同一台机器直接问 network provider **67ms** 就拿到刚采到的坐标
（基站/WiFi，精度约 2 km）。原生实现见
`android/app/src/main/kotlin/com/abner/night_sleep/NetworkLocationHandler.kt`。

取坐标按四档兜底，共用一份时间预算（交互 12 秒 / 静默 5 秒）：network provider（Android）→
15 分钟内的已知位置 → 实时定位 → 2 小时内的已知位置。最后这一档放得更宽是有意的：两小时前的
坐标对「今天多少度」仍然成立，比「没有位置」有用。

#### 今晚怎么睡

首页把天气翻译成三条可执行建议：盖什么被子、开不开空调、空气怎么处理。判据是**今夜最低温**
（取预报最低与此刻温度的较小值）而不是此刻温度——睡眠发生在夜里，按此刻 30° 定被子会给出
相反的结论。湿度只在天气真的带了 `humidity` 时才参与判断，缺失时只给被子与空调两条，并在详情里
写明原因，不拿默认值顶上。风力、降水与雾决定开窗还是关窗，这条说明并进空调建议里，避免出现
「开着空调」和「整夜开窗」互相打架的两条。

规则是纯函数，在 `lib/features/home/domain/sleep_comfort.dart`，分档表见
[`docs/sleep-comfort-plan.md`](docs/sleep-comfort-plan.md) §3.2；界面在
`lib/features/home/presentation/widgets/tonight_comfort.dart`。天气拿不到时整张卡不出现，不画占位。
建议按城市级预报推算，不是卧室实测；它不预测睡眠质量，也不改任何睡眠记录。

联调本地服务时，可复制 `config/dev.local.example.json` 为不入库的 `config/dev.local.json`，修改地址后用 `flutter run --dart-define-from-file=config/dev.local.json` 启动。也可以直接在命令行指定地址：

```bash
flutter run -d <设备ID> \
  --dart-define=WEATHER_API_BASE_URL=http://192.168.1.10:8080/api
```

Android 真机本地调试优先使用 USB 反向映射，不依赖手机和电脑处于同一 Wi-Fi，也不会被电脑防火墙或
VPN 影响。每次重新连接设备后执行：

```bash
adb reverse tcp:8080 tcp:8080
flutter run -d <设备ID> \
  --dart-define=WEATHER_API_BASE_URL=http://127.0.0.1:8080/api
```

`--dart-define` 是编译期参数，修改后必须完整停止并重新执行 `flutter run`；热重载不会更新接口地址。
在手机或模拟器上通过「设置 → 天气定位」授权，或在联调时额外传入 `--dart-define=WEATHER_LOCATION=上海`。

### 构建

```bash
flutter build ios --simulator --no-codesign
flutter build apk --debug
```

国内网络下 `pub get` / Gradle 拉包可能需要镜像。**这些绕过办法一行都不要进仓库**——不要改仓库里的
`distributionUrl`、不要写 `~/.gradle/init.d/`、不要往 shell profile 写环境变量，用命令行前置的
临时变量即可：

```bash
export PUB_HOSTED_URL=https://pub.flutter-io.cn
export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
```

> ⚠️ `PUB_HOSTED_URL` 会把 `pubspec.lock` 里上百条 `url: "https://pub.dev"` 一并改写成镜像地址，
> 制造一个与依赖本身无关的巨型 diff。**只在这个 shell 里临时设，依赖齐了就直接 `flutter pub get`。**

## 官网与 Android 试用构建

官网源码位于 [`website/`](website/README.md)，与 Flutter 共用本仓库；同一份静态构建产物发布到正式 API 域名的根路径和 [GitHub Pages](https://abner-forever.github.io/night_sleep/)，不构建 Flutter Web。

- 修改 `website/` 并推送到 `beta` 或 `main`，官网工作流会检查并部署，构建源码始终取自 `beta`。
- Android 工作流使用 Flutter 3.50.1 / Java 17，生成 Drift 代码、执行检查与测试，再构建关闭演示数据的 release APK。
- 在仓库 **Actions → Android · APK 版本构建 → 成功运行 → Artifacts** 下载构建包，同时附带包信息、签名检查和 SHA-256。下载 Actions artifact 需要登录 GitHub，保留 30 天。
- `0.49.0-beta.2+3` 起配置项目专用长期签名，`beta` 分支的应用变更检查通过后自动发布 Beta；仅在明确要求发布正式版时合并到 `main`，自动发布正式包。旧测试签名版本需先导出记录，再卸载安装新版。签名保管与恢复见 [`docs/android-signing.md`](docs/android-signing.md)。
- 公开安装包与校验文件见 [GitHub Releases](https://github.com/abner-forever/night_sleep/releases)；Android 7.0+，当前安装包尚未完成真机验证。
- 官网首页统一进入「应用下载」页，Android 区域读取最新正式版并独立提供最新 Beta，自动获取版本、APK 直链、体积和 SHA-256，无需维护下载 JSON 或重新构建官网。没有正式版时显示「正式版尚未发布」，Beta 仍可单独下载；二维码中央内嵌应用图标。
- 设置 → 关于夜深：版本号显示为 `0.49.0（Beta 2）`，点击版本号检查更新；没有新版时提示「当前是最新版」，发现新版后弹出更新操作，支持下载进度、取消与系统安装。iOS 商店地址暂未配置，仅在点击时提示。
- 关于页保留隐私协议、软件著作权与 APP 备案号入口。隐私协议在 App 内通过系统 WebView 加载官网 `https://abner-forever.github.io/night_sleep/#/privacy`；软著和备案尚未提供实际登记信息，点击仅提示。
- Android 版本由 CI 根据发布历史和 Conventional Commits 分配，`pubspec.yaml` 提供最低版本起点。无需手改 Beta 序号、构建号或创建标签：`fix:` 升补丁版本，`feat:` 升次版本，破坏性变更在 1.0 前升次版本、1.0 起升主版本。两个渠道共用递增构建号，检查通过后自动创建对应标签和 Release；详细规则见 [`docs/release-plan.md`](docs/release-plan.md)。

详细实施与后续发布条件见 [`docs/release-plan.md`](docs/release-plan.md)。

## 项目结构

```text
lib/
  app/          路由外壳与跨 feature 的编排：router、标签壳、toast、
                夜间录音控制器、白噪音会话控制器、提醒重排、通知权限闸口
  core/
    config/     构建开关
    database/   Drift schema 与迁移
    platform/   触觉反馈、提醒与闹钟调度、系统栏、前台服务、钥匙串
    theme/      设计令牌（颜色 / 圆角 / 动效曲线唯一的来源）
    widgets/    玻璃材质、iOS 控件、弹层、二级页外壳、滚轮、图标
  features/
    home/ log/ session/ stats/ settings/ onboarding/ compass/
    sleep/{domain,data,presentation}   记录聚合、阶段、评分、分组翻阅、录音与音频管线
test/           领域计算与页面测试（约 840 条用例）
integration_test/  截图巡检与平台路径验证（裸跑 `flutter test` 扫不到，要指名文件 + 设备）
tool/           图标与音效生成器、片段复核脚本
assets/         助眠音效、YAMNet 模型、品牌图标
server/         NestJS 11 应用服务；当前包含天气、统一响应与健康检查
```

## 技术选型

| 关注点 | 选择 |
| --- | --- |
| 状态管理 | `flutter_riverpod` |
| 路由 | `go_router`（只有一条根路由，其余全是它的子路由，push 盖住整个外壳） |
| 数据库 | `drift` + `sqlite3_flutter_libs`，**schema v8**，6 张表 |
| 音频 | `just_audio`（播放）/ `record`（采集） |
| 通知 | `flutter_local_notifications` + `timezone` |
| 密钥 | `flutter_secure_storage`（系统钥匙串） |
| 端侧推理 | `tflite_flutter` + YAMNet（AudioSet 521 类） |

**架构约定**：`features/<feature>/{presentation,domain,data}`，三个层次按需出现。
**Widget 不直接碰数据库**——`SleepRepository` 用批量查询组装聚合，UI 的唯一数据源是
`sleepEntriesProvider`。设计令牌只有一份，不要在 widget 里写死色值。

**片段分析分三层，边界不能搅**：判定规则（纯函数，能被完整单测，**不许 import `tflite_flutter`**）
/ 跑模型 / 读文件 + isolate + 写库。模型字节必须在主 isolate 读——后台 isolate 收不到平台消息。

## 测试

```bash
dart format .
flutter analyze
flutter test                     # 整套
flutter test test/sleep_score_test.dart                       # 单个文件
flutter test test/sleep_score_test.dart --plain-name "时长阶梯"  # 单个用例（子串匹配）
```

应用服务测试在 `server/` 执行：

```powershell
npm run typecheck
npm test
npm run build
```

`integration_test/` **不在裸跑 `flutter test` 的扫描范围里**（它只扫 `test/`），要**指名文件 +
指定设备**：

```bash
export NO_PROXY=127.0.0.1,localhost     # 不设会表现为「连不上 VM Service」
flutter test integration_test/noise_playback_test.dart -d <设备ID>
```

## 数据与隐私

- **数据留在设备上**：SQLite 在应用目录，录音在 `getApplicationSupportDirectory()/clips/`，
  默认只保留最近 7 晚，超期删文件、**行保留**
- **联网洞察可选**：获取模型、连通性测试、查询余额仅发送认证及必要请求参数；主动生成洞察时才发送该晚的结构化睡眠字段，**用户自由文本备注和音频不发送**。API Key 通过系统安全存储保存，只在请求头发送，不进入睡眠数据库、导出文件或日志。
- **更新与网页会联网**：Android 设置展示版本时检查一次 GitHub 公开版本，点击版本号可再次检查；确认后才下载和安装。查看隐私协议通过 WebView 访问 GitHub Pages，不向网页注入睡眠数据或密钥。对方会接收正常网络连接信息。
- **导出与默认导入共用本地目录**：Android 10 及以上默认是 `下载/夜深`，Android 9 及以下使用应用文件目录，可换成系统目录选择器授权的其他文件夹；iOS 默认是“文件”App 内夜深目录的 `导出/`。应用自己不发起传输
- 权限只在用到时申请：通知权限仅在你打开提醒开关时申请，麦克风权限仅在打开夜间录音时申请

## 设计原则

**「没有的东西就显示为没有」。** 这是这个项目的产品红线，不是待办列表：

- **不伪造睡眠阶段**——阶段只在该记录确有阶段数据时出现
- **没有测量就不画**——没有真实音频就不画波形；模型按整段给结论，就绝不画事件区间
- **不显示读不到的余额**，**不猜导入数据的字段**
- **机器只对「有声音、但没测到鼾声/人声」的片段标「杂音」**：它说的是「机器没找到够格的
  证据」，不是「已证明这不是鼾声」；数字静音、读不出来、从没分析过仍然留「待标注」
- **只说「疑似」、不给概率**——依据行摆的是测出来的分与判定线，让人能直接否掉它
- **人标的永远优先，机器永不覆盖人标的**

## 已知限制

这一节写的是「还差什么」，**不要当成已完成**。

| 项 | 现状 |
| --- | --- |
| **鼾声判定的准确率** | **换引擎之后一个数都没量到**。旧规则在一批 47 段人工标注上是覆盖 2% / 准确 0%，换 YAMNet 后**还没在同一批上量过**（那批录音随卸载丢失）。两条明写在案：**人声阈值 0.70 这一档根本没量过**；**均分有盲区**——11.8 秒里只有 3.5 秒是鼾声会被摊薄成弃权 |
| **iOS 上的端侧推理** | **尚未实测** |
| **白噪音后台播放** | 收起页面后继续响，但**退到后台或锁屏会停**，界面已如实标注 |
| **小米手环导入** | 导入按钮**仍禁用**。可行性已实测到连接层，但**没有任何一条路径被跑通到「拿到数据」** |
| **Android 发布就绪度** | `applicationId` 为 `com.abner.night_sleep`；与 `0.49.0` 及之前的旧包名不同，需单独安装，旧数据不会自动迁移，请先导出记录保留；release 沿用项目专用长期签名并固定证书指纹，缺失签名会阻止构建；加了前台服务后上架需要单独提交用途申报 |
| **界面观感** | 会话页下拉的手感、整夜动画的绘制开销等只有自动测试钉住几何与结构，**「好不好看」没在真机核过** |

### 授权（发布阻塞项）

- **助眠音效素材**：5 条录音来自爱给网（aigei.com），**可商用授权尚未落实**，发布前必须确认、
  更换或退回合成
- **判定模型文件**：`assets/model/yamnet.tflite` 是 MediaPipe 发布的**转换件**。模型文件内嵌元数据
  与上游 YAMNet 权重都是 Apache-2.0，但 MediaPipe 的文档**没有正面声明**这一条

## 常见问题

**Android 构建挂住、不报错、日志不动？** 先加 `--offline` 跑一次——它会把「挂住」立刻变成
「明确告诉你缺哪个包」。最常见的原因是漏了
`FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`：引擎的 ABI jar 不在任何 Gradle 镜像
改写范围内，缺了它 `:app:compileDebugKotlin` 会静默挂十几分钟，极易误判成「机器慢」。

**`ZipException: Archive is not a ZIP archive`？** 别去查解压工具，真实原因是下载**被截断**。
判断 SDK 组件「已装好」的可靠依据是 `platforms/android-3X/android.jar`（27 MB 上下）在不在——
失败的安装会留下一个只有 `.installer` 的空目录。

**`Could not close incremental caches … different roots`？** 跨盘造成的（pub 缓存在 `C:`、工程在
`D:`，Kotlin 增量缓存存绝对路径，跨盘建不出公共根）。绕过办法已固化进 `android/gradle.properties`，
**单盘机器和 CI 上可以把那两行连同注释一起删掉**。

**不碰 Gradle 配置的约定**：需要绕行时用命令行临时变量或 `-I <临时脚本>`，不要改仓库里的
`distributionUrl`、不要写 `~/.gradle/init.d/`。唯一的例外是上面那条跨盘问题——它每次
`flutter run` 都必然复现，所以固化进了仓库。

## 贡献

- 界面文案、注释、文档**一律中文**；代码标识符英文
- 提交前跑 `dart format .`、`flutter analyze`、`flutter test`
- **先分清改动大小**：能直接从代码推出来的决策（bug、文案、样式、单点开关）直接改就行，
  不必先写方案；跨多处、有硬约束或新能力才需要先写设计与计划
- **不要改 `lib/**/*.g.dart`**（Drift 生成物）；图标与音效是生成物，
  **要改就改 `tool/` 下的生成器再跑一遍，别手改产物**
- 判人类的改动**要用数字收账**（覆盖率 + 准确率一起报），样本不足时不要调参

## 许可证

**本仓库当前没有 LICENSE 文件**，即版权默认保留。在补上之前，请勿视为可自由使用。

需要一并解决的两项第三方授权（见[授权](#授权发布阻塞项)）：助眠音效素材的可商用授权、
以及 `assets/model/yamnet.tflite` 转换件的许可证声明。
