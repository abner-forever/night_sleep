import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/app.dart';
import '../../../app/app_shell.dart';
import '../../../app/app_toast.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_basics.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/feature_icon.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/ios_controls.dart';
import '../../home/data/weather_location.dart';
import '../../home/data/weather_service.dart';
import '../data/app_cache.dart';
import '../data/insight_credentials.dart';
import '../data/app_update_controller.dart';
import '../domain/app_release.dart';
import 'about_page.dart';
import 'appearance_settings_page.dart';

/// Settings — the root of the settings tab.
///
/// v3.5 起照新版原型重排成**三段导航式列表**：常用 / 数据与智能 / 数据与隐私，
/// 外加一张「关于」。外观与睡眠目标不再是平铺在根页上的控件，而是收进了各自的
/// 二级页（`/settings/appearance`、`/settings/sleep`）——根页因此短到一屏放得下。
///
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  /// 从未存过时刻时界面显示的默认值。
  ///
  /// **显示与写库必须用同一个常量。** 分开写的话，界面显示 22:30 而库里是 NULL，
  /// 一片祥和之下开关打开后什么都不会响。
  ///
  /// 提醒控件已搬进 `/settings/sleep`，这两个常量**留在这里不动**：它们描述的是
  /// 设置域的默认值，而且测试里有近十处引用。
  static const defaultBedtimeMinutes = 22 * 60 + 30; // 22:30
  static const defaultWakeMinutes = 7 * 60; // 07:00

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final insightKeySet = ref.watch(insightApiKeyProvider).trim().isNotEmpty;

    final themeMode = settings?.themeMode ?? 'system';
    final goalHours = (settings?.sleepGoalMinutes ?? 480) / 60;
    final goalLabel = goalHours.toStringAsFixed(goalHours % 1 == 0 ? 0 : 1);
    final showWeatherLocation = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) &&
        (kDebugMode || ref.watch(weatherBaseUrlProvider).trim().isNotEmpty);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        pageGutter(context),
        pageTopInset(context),
        pageGutter(context),
        pageBottomInset(context),
      ),
      children: [
        const PageHeading(title: '设置'),
        const SizedBox(height: 25),

        // ── 常用 ────────────────────────────────────────────────────────────
        const SectionHeader('常用'),
        IosListGroup(
          quiet: true,
          children: [
            _NavRow(
              icon: FeatureIcon.appearance
                  .build(size: 18, color: tokens.textSecondary),
              title: '外观',
              trailing: Text(AppearanceSettingsPage.labelFor(themeMode)),
              onTap: () => context.go('/settings/appearance'),
            ),
            _NavRow(
              icon: FeatureIcon.sleep
                  .build(size: 18, color: tokens.textSecondary),
              title: '睡眠设置',
              trailing: Text('$goalLabel 小时',
                  style: const TextStyle(fontFamily: AppTheme.sleepDigits)),
              onTap: () => context.go('/settings/sleep'),
            ),
            _NavRow(
              icon: FeatureIcon.compass
                  .build(size: 18, color: tokens.textSecondary),
              title: '罗盘',
              onTap: () => context.go('/settings/compass'),
            ),
            if (showWeatherLocation) const _WeatherLocationRow(),
          ],
        ),
        const SizedBox(height: NativeLayout.gap),

        // ── 数据与智能 ──────────────────────────────────────────────────────
        const SectionHeader('数据与智能'),
        IosListGroup(
          quiet: true,
          children: [
            _NavRow(
              icon: FeatureIcon.wearable
                  .build(size: 18, color: tokens.textSecondary),
              title: '睡眠数据导入',
              onTap: () => context.go('/settings/import'),
            ),
            _NavRow(
              icon: FeatureIcon.insights
                  .build(size: 18, color: tokens.textSecondary),
              title: '睡眠洞察',
              trailing: Text(insightKeySet ? '已配置' : '未配置'),
              onTap: () => context.go('/settings/insight'),
            ),
          ],
        ),
        const SizedBox(height: NativeLayout.gap),

        // ── 数据与隐私 ──────────────────────────────────────────────────────
        const SectionHeader('数据与隐私'),
        IosListGroup(
          quiet: true,
          children: [
            _NavRow(
              icon: FeatureIcon.backup
                  .build(size: 18, color: tokens.textSecondary),
              title: '睡眠数据管理',
              onTap: () => context.go('/settings/export'),
            ),
            _NavRow(
              icon:
                  FeatureIcon.logs.build(size: 18, color: tokens.textSecondary),
              title: '运行日志',
              onTap: () => context.go('/settings/event-log'),
            ),
            // 「关于」上方的最后一行。清的是**可再生成的临时文件**，不碰记录、
            // 录音与密钥——那三样各自有去处，见 `app_cache.dart` 的说明。
            const _ClearCacheRow(),
          ],
        ),
        const SizedBox(height: NativeLayout.gap),

        // ── 关于 ────────────────────────────────────────────────────────────
        const SectionHeader('关于'),
        IosListGroup(
          quiet: true,
          children: [
            _NavRow(
              icon: AppIcons.about(
                  size: 18, color: tokens.textSecondary, strokeWidth: 1.7),
              title: '夜深',
              trailing: const _VersionLabel(),
              onTap: () => context.go('/settings/about'),
            ),
          ],
        ),
        const SizedBox(height: 25),
        Text(
          '夜深 NIGHT SLEEP',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 10, letterSpacing: 1, color: tokens.textMuted),
        ),
      ],
    );
  }
}

class _WeatherLocationRow extends ConsumerWidget {
  const _WeatherLocationRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final location = ref.watch(weatherLocationProvider);
    final status = location.status;
    final weather = location.isResolved ? ref.watch(weatherProvider) : null;
    final city = weather?.valueOrNull?.city;
    final loading = weather?.isLoading ?? false;
    final connectedStatus = switch (weather) {
      _ when loading => '正在加载天气',
      AsyncError() => '天气不可用',
      AsyncData(:final value) when value == null => '服务未配置',
      _ when city != null => city,
      AsyncData() => '天气已更新',
      _ => status == WeatherLocationStatus.configured ? '已配置城市' : '已定位',
    };
    final VoidCallback? onTap;
    if (!loading && (weather?.hasError ?? false)) {
      onTap = () => ref.invalidate(weatherProvider);
    } else if (location.isResolved ||
        status == WeatherLocationStatus.locating) {
      onTap = null;
    } else {
      onTap = () async {
        final controller = ref.read(weatherLocationProvider.notifier);
        // 从系统设置回到应用后，先按当前权限重试。
        await controller.requestPermission();
        if (!context.mounted ||
            ref.read(weatherLocationProvider).status != status) {
          return;
        }
        if (status == WeatherLocationStatus.permissionDeniedForever) {
          await controller.openAppSettings();
        } else if (status == WeatherLocationStatus.serviceDisabled) {
          await controller.openLocationSettings();
        }
      };
    }
    return _NavRow(
      icon: FeatureIcon.weather.build(color: tokens.warn),
      title: '天气定位',
      trailing: Text(switch (status) {
        WeatherLocationStatus.idle => '未定位',
        WeatherLocationStatus.locating => '正在获取位置',
        WeatherLocationStatus.configured ||
        WeatherLocationStatus.ready =>
          connectedStatus,
        WeatherLocationStatus.permissionDenied => '未获授权',
        WeatherLocationStatus.permissionDeniedForever => '权限已关闭',
        WeatherLocationStatus.serviceDisabled => '定位已关闭',
        WeatherLocationStatus.unavailable => '定位失败',
      }),
      onTap: onTap,
    );
  }
}

/// 「清除缓存」那一行。
///
/// 有状态是因为占用大小要先读一次文件系统。读不到时**如实说读不到**，不显示
/// 一个编出来的「0 B」——那会让人以为已经清干净了。
///
/// **清之前要过二次确认**（v3.10 起）：删是不可撤销的，哪怕删的只是可再生成的临时文件。
class _ClearCacheRow extends ConsumerStatefulWidget {
  const _ClearCacheRow();

  @override
  ConsumerState<_ClearCacheRow> createState() => _ClearCacheRowState();
}

class _ClearCacheRowState extends ConsumerState<_ClearCacheRow> {
  int? _bytes;
  bool _reading = true;
  bool _failed = false;
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    try {
      final bytes = await ref.read(appCacheProvider).size();
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _failed = false;
        _reading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _reading = false;
      });
    }
  }

  Future<void> _clear() async {
    if (_clearing) return;

    // 与另外四处删除一样过二次确认（用户 2026-10-03 要求补上这道闸）。
    //
    // **文案要把范围说清**：这一行叫「清除缓存」，但用户心里那个词是「清缓存会不会
    // 把记录清了」，所以不写「数据」这种含糊词，直接点名删的是什么、不动的又是什么。
    // 破坏性取 `true`：删掉的东西本身不可撤销（哪怕它们可以再生成）。
    final confirmed = await showConfirmDialog(
      context,
      title: '清除缓存？',
      message: '只删掉导出副本这类可以再生成的临时文件，睡眠记录与录音片段都不会动。'
          '删除后无法恢复。',
      confirmLabel: '清除',
      destructive: true,
    );
    if (confirmed != true) return;
    if (!mounted) return;

    setState(() => _clearing = true);
    try {
      final freed = await ref.read(appCacheProvider).clear();
      if (!mounted) return;
      setState(() {
        _clearing = false;
        _bytes = 0;
      });
      ref.read(toastProvider.notifier).show(
            freed > 0 ? '已清除 ${formatCacheSize(freed)} 缓存。' : '没有可清除的缓存。',
            type: freed > 0 ? ToastType.success : ToastType.info,
          );
      // 清完再量一次：万一有删不掉的（正在播放的那个 WAV），读数才对得上。
      await _read();
    } on Object {
      if (!mounted) return;
      setState(() => _clearing = false);
      ref
          .read(toastProvider.notifier)
          .show('清除失败，请稍后再试。', type: ToastType.error);
    }
  }

  String get _status {
    if (_clearing) return '正在清除…';
    if (_reading) return '计算中…';
    if (_failed) return '暂时读不到占用';
    final bytes = _bytes ?? 0;
    if (bytes == 0) return '暂无缓存';
    // 列表只展示紧凑读数，清理结果仍用完整精度。
    if (bytes >= 1024 && bytes < 1024 * 1024) {
      return '${(bytes / 1024).round()} KB';
    }
    return formatCacheSize(bytes).replaceFirst('.0 MB', ' MB');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return _NavRow(
      icon:
          AppIcons.sparkle(size: 18, color: tokens.textMuted, strokeWidth: 1.8),
      title: '清除缓存',
      trailing: Text(_status),
      onTap: _clear,
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    this.trailing,
    required this.onTap,
  });

  final Widget icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return IosListItem(
      haptic: false,
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(width: 30, height: 30, child: Center(child: icon)),
          const SizedBox(width: 12),
          Expanded(
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              overflowSpacing: 2,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                    color: tokens.textPrimary,
                  ),
                ),
                if (trailing != null)
                  DefaultTextStyle.merge(
                    style: AppTheme.num(context,
                        size: 15,
                        weight: FontWeight.w400,
                        color: tokens.textSecondary),
                    child: trailing!,
                  ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            AppIcons.disclosure(tokens.textMuted),
          ],
        ],
      ),
    );
  }
}

/// 「关于」那一行右侧的版本号。
///
/// 版本号来自构建信息，而 `PackageInfo.fromPlatform()` **只在 State 首次构建时取一次**
/// （`late final` 字段初始化器，首次访问即首次 `build`）：
///
/// - 直接把它写在 `build` 里当 `FutureBuilder(future: ...)` 的实参，设置页每次
///   重建（切主题、调目标都会）就会拿到一个新 future，`FutureBuilder` 在
///   `didUpdateWidget` 里比的正是 future 实例，于是退回等待态，版本号闪掉一格。
/// - 反过来把它缓存成进程级变量也不行：`dart:async` 对**已经完成**的 future
///   补挂监听时，是用那个 future **创建时**的 zone 去 `scheduleMicrotask`
///   （`_Future._addListener`）。跨 zone 复用会让回调永远不执行——测试里一个
///   `testWidgets` 取的 future 到下一个用例就再也不回调，正是这个原因。
///
/// 跟着 State 走则两条都避开：实例随页面挂载建一次，重建复用，卸载即弃。
class _VersionLabel extends ConsumerStatefulWidget {
  const _VersionLabel();

  @override
  ConsumerState<_VersionLabel> createState() => _VersionLabelState();
}

class _VersionLabelState extends ConsumerState<_VersionLabel> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(appUpdateProvider.notifier).check());
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final update = ref.watch(appUpdateProvider);
    if (update.release != null) return const NewVersionBadge();
    return FutureBuilder<PackageInfo>(
      future: _info,
      builder: (context, snapshot) {
        final info = snapshot.data;
        // 拿不到构建信息就不编一个版本号——留空比显示错的强。平台通道不可用时
        // `fromPlatform()` 要么抛 `MissingPluginException`，要么那个 future
        // 干脆不完成，两条路都落在这里。
        if (info == null) return const SizedBox.shrink();
        return Text(
          formatAppVersion(info.version),
          style: AppTheme.num(context, size: 12, color: tokens.textMuted),
        );
      },
    );
  }
}
