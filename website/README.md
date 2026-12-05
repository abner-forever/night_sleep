# 夜深官网

官网与 Flutter 共用 `abner-forever/night_sleep` 仓库。这个目录是独立的 React + Vite 静态网站，不构建 Flutter Web，也不需要接口服务。

## 本地运行

```sh
cd website
npm ci
npm run dev
```

```sh
npm run check
npm run build
npm run preview -- --host 127.0.0.1
```

官网沿用应用的燕麦底色、鼠尾草绿按钮和深绿夜间主题，默认跟随系统。首屏背景取自应用的月湖启动图（原图署名见 `../assets/images/CREDITS.md`）。「应用预览」可切换概览、会话、助眠音效、统计与设置，在宽屏上对照手机与 iPad 的实际布局，窄屏可切换设备查看。截图随官网主题切换，睡前会话保留独立夜景。

## 截图维护

当前图片于 2026-12-05 从 iPhone 18 Pro 与 iPad Pro 11 英寸（M5）竖屏模拟器重新采集，包含演示数据；Flutter 截图不含原生状态栏与手势条。iPad 使用真实侧栏 / 宽屏界面，图片保持各自比例，不裁切成手机截图。

在仓库根目录运行 `integration_test/visual_upgrade_test.dart`，按根目录 README 的说明保存手机和平板深浅主题截图，再执行：

```sh
python3 tool/update_website_screenshots.py screenshots/<本轮目录>
```

仅刷新官网时可添加 `--website-only`。转换脚本需要 Pillow。它从同一批原图更新 `docs/images/` 的精选 PNG 与本目录 `public/screenshots/` 的 WebP，手机宽 720、平板宽 1000，等比缩放。命名为 `<页面>.webp` / `<页面>-dark.webp`，iPad 文件增加 `ipad-` 前缀；页面映射见脚本的 `SCREENS`。界面更新后需同时检查官网深浅主题、窄屏和宽屏，避免图片缺失或设备比例失真。

## 官网双发

正式 API 域名的根路径和 [GitHub Pages 镜像](https://abner-forever.github.io/night_sleep/) 共用一次 Vite 构建。推送官网改动到 `beta` 或 `main` 或手动运行官网工作流时，构建源码始终取自 `beta`。两个发布任务分别读取本次运行的 `github-pages` 产物，可单独重试失败的任务。GitHub Pages 保持 `Settings → Pages → Source → GitHub Actions`。

**正式服务器首次接入**

1. 在正式 API 服务器创建官网目录并交给已有部署账号。例如 `server-prod.SERVER_USER` 为 `ubuntu` 时，执行 `sudo install -d -m 0755 -o ubuntu /var/www/night-sleep/website`。Nginx 用户需能读取静态文件。发布命令使用 Linux 的 `tar`、`flock` 和 GNU coreutils。
2. 官网直接使用现有 GitHub Environment `server-prod` 中的 `SERVER_HOST`、`SERVER_USER`、`SERVER_PORT`（默认 22）和 Secret `SERVER_SSH_KEY`。官网和后端使用同一个 SSH 初始化脚本，默认在每次部署时通过 `ssh-keyscan` 获取主机公钥。官网若已有 `SERVER_KNOWN_HOSTS`，仍优先校验固定记录。若 `server-prod` 配置了分支或审批保护，官网发布同样受其约束。要从 `beta` 自动发布，环境需允许受信任的 `beta` 分支使用正式环境凭据。仅允许 `main` 时，可以在已有该工作流的 `main` 上手动触发，官网源码仍取自 `beta`。
3. 运行官网工作流。上传会在 `website/site-a` 和 `website/site-b` 两个专用槽位间交替，接收完整产物并检查入口后，原子切换 `website/current`。下一次发布会重建非活动槽位，请勿在槽位内存放其他文件。
4. 首次发布成功后，将 [Nginx 示例](../server/deploy/nginx.conf.example) 中的静态目录和路由合并到正式域名现有的 HTTPS 站点，保留证书及实际后端端口。运行 `sudo nginx -t` 通过后重载。后续官网发布只切换静态目录。

**上线验收**：在正式域名访问 `/`、`/#/download`、`/#/privacy`，确认截图、样式和音效加载正常。`/api/health` 应返回服务 JSON，缺失的静态资源应返回 404。在 GitHub Pages 的 `/night_sleep/#/download` 和 `/night_sleep/#/privacy` 复查镜像及旧版 App 的协议入口。Vite 的相对资源路径可同时用于这两个站点。

## 隐私协议

完整协议由 `src/pages/PrivacyPolicy.jsx` 维护，入口在官网页脚，公开地址为 `https://abner-forever.github.io/night_sleep/#/privacy`。内容依据当前本地数据库、录音保留、可选洞察请求、权限、导出、更新及官网存储行为起草，隐私邮箱为 `1661287843@qq.com`，个人开发者暂按项目账号 `abner-forever` 标识；正式发布前需由运营者核实主体标识、联系方式和实际处理行为。

App 的“关于夜深 → 隐私协议”使用系统 WebView 打开同一页面，附加 `?app=1&theme=light`（或 `dark`）到 hash 路由后，以隐藏官网导航和页脚并匹配 App 主题。原生页提供返回、加载指示、失败与超时重试；外部政策和邮箱链接交给系统处理，不向网页暴露本地数据或 JavaScript 通道。

修改后需先部署官网，公开协议地址才会展示新内容。更新协议时同步维护更新／生效日期；涉及新增敏感信息、第三方或跨境处理时，还需核实相应告知与授权流程。

## Android 下载与二维码

首页「应用下载」进入下载页。下载页按平台展示支持情况，Android 正式版请求公开接口 `GET https://api.github.com/repos/abner-forever/night_sleep/releases/latest`，仅提供最新正式版；页面下方的 Beta 入口请求 `GET https://api.github.com/repos/abner-forever/night_sleep/releases?per_page=30`，按语义版本筛选最新预发布包。无需后端或访问令牌，正式版不会被后续多个 Beta 挤出列表；尚无正式版时主入口明确提示，Beta 仍可单独下载。

版本、直链、体积和 SHA-256 均来自 GitHub Release 及附件的 `digest`。只接受本仓库已公开、上传完成的 APK，要求版本化文件名和完整校验值；忽略草稿和没有可用附件的版本。首个 `0.49.0-preview.1` 旧包仅保留兼容。没有有效版本时禁用下载，二维码指向当前下载页。

页面分别缓存两个渠道的成功结果 5 分钟；网络或匿名 API 限流时，最多使用 24 小时内已验证的对应渠道缓存，并提示无法检查更新。某一渠道成功不会延长另一渠道过期缓存。没有缓存时提供重试与 GitHub Releases 入口。页面不嵌入 GitHub Token。


发布新版本的流程：

1. 日常将应用变更合并到 `beta` 并推送，自动发布 Beta。只有明确要求发布正式版时，才将 `beta` 合并到 `main` 并推送，自动发布正式包，随后同步回 `beta`。
2. Android Actions 根据发布历史和 Conventional Commits 自动计算版本、Beta 序号与全局构建号，检查、测试、构建并核验版本与长期签名；不需要修改 `pubspec.yaml` 或打标签。
3. 构建通过后，针对源码提交自动创建标签，仅上传 APK 和 App 检查更新所需的 `release.json`，再公开 Release；核验文件保留在 Actions Artifact，说明放在发布正文。Beta 标记为 Pre-release，正式版设为 Latest。重跑已发布提交不产生重复版本；详细规则见 `../docs/release-plan.md`。
4. 官网无需修改源码或重新构建；用户重新访问页面、缓存到期后会自动获取新版本。草稿阶段不会被官网读取，已有 Release 禁止覆盖。

下载页的 iOS / iPadOS 平台标注「暂缓支持」。`0.49.0-beta.2+3` 起配置项目专用长期签名，早期测试签名版本需导出记录并卸载迁移；证书保管见 `../docs/android-signing.md`，真机验收边界见 `../docs/release-plan.md`。

## 迁移来源

由原 `../sass-web` 的 React / Vite 工程整合，保留原有设计与交互，以及二维码和主题能力。品牌改为「夜深」，移除原先与当前应用不符的睡眠测量承诺、商店占位链接、虚构评价和收费套餐。以本目录为后续维护入口。
