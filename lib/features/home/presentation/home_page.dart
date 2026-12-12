import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_shell.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_loading_indicator.dart';
import '../../../core/widgets/app_basics.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/feature_icon.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/quiet_surface.dart';
import '../../sleep/data/session_repository.dart';
import '../../sleep/data/sleep_repository.dart';
import '../../sleep/presentation/widgets/sleep_records_error.dart';
import '../../sleep/domain/sleep_entry.dart';
import '../../sleep/domain/sleep_math.dart';
import '../../sleep/domain/sleep_session.dart';
import '../../sleep/presentation/sheets/detail_sheet.dart';
import '../../sleep/presentation/widgets/stage_chart.dart';
import '../../sleep/presentation/widgets/sleep_summary.dart';
import '../data/weather_service.dart';
import '../domain/home_insight.dart';
import '../domain/weather_snapshot.dart';
import 'widgets/home_masthead.dart';
import 'widgets/home_weather_icon.dart';
import 'widgets/sleep_hero.dart';
import 'widgets/tonight_comfort.dart';

/// 「现在」的读取接缝。
///
/// 默认现读系统时钟；测试把它冻住，好让「已睡 3h 42m」这类读数不随运行测试的
/// 日期漂移——与 `SleepSessionPage.now` 是同一条规则，只是首页是 `ConsumerWidget`，
/// 没有 state 可以放这个字段。
///
/// 返回**函数**而不是时刻：`Provider<DateTime>` 会缓存第一次读到的值，卡片上的
/// 时长就永远停在应用启动那一刻。每次 build 现读一次才是对的。
final homeNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

const _enterSleepMode = '进入睡眠模式';
const _resumeSleepSession = '返回睡眠会话';

/// Home — sleep overview, the night just gone, and the recent history.
class HomePage extends ConsumerWidget {
  const HomePage({
    super.key,
    required this.animateRing,
    required this.onRingConsumed,
    required this.onOpenNoise,
    required this.onStartSleep,
  });

  final bool animateRing;
  final VoidCallback onRingConsumed;
  final VoidCallback onOpenNoise;

  /// 开始一个新会话：写入会话行并推入会话页。没有会话时主按钮走它。
  final VoidCallback onStartSleep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(sleepEntriesProvider);
    final session = ref.watch(activeSessionProvider).valueOrNull;
    final clock = ref.watch(homeNowProvider);
    final weather = ref.watch(weatherProvider.select(
      (state) => state.isLoading || state.hasError ? null : state.valueOrNull,
    ));

    // 外壳不再兜底留白，状态栏留白由页面自己补（见 [pageTopInset]），
    // 所以加载与错误分支也要和数据分支的 ListView 用同一套顶部与横向留白。
    final padding = MediaQuery.paddingOf(context);
    final inset = EdgeInsets.only(
      top: pageTopInset(context),
      bottom: pageBottomInset(context),
      left: pageGutter(context) + padding.left,
      right: pageGutter(context) + padding.right,
    );

    return entries.when(
      loading: () => Padding(
        padding: inset,
        child: const Center(
            child: AppLoadingIndicator(semanticsLabel: '正在读取睡眠记录')),
      ),
      error: (_, __) => ListView(
        padding: inset,
        children: [
          SleepRecordsError(
            icon: AppIcons.moon(
                size: 30, color: Theme.of(context).colorScheme.error),
          ),
        ],
      ),
      data: (records) => _HomeClock(
          clock: clock,
          builder: (now) => _HomeContent(
                records: records,
                session: session,
                now: now,
                weather: weather,
                animateRing: animateRing,
                onRingConsumed: onRingConsumed,
                onOpenNoise: onOpenNoise,
                onStartSleep: onStartSleep,
              )),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.records,
    required this.session,
    required this.now,
    required this.weather,
    required this.animateRing,
    required this.onRingConsumed,
    required this.onOpenNoise,
    required this.onStartSleep,
  });

  final List<SleepEntry> records;
  final SleepSession? session;
  final DateTime now;
  final WeatherSnapshot? weather;
  final bool animateRing;
  final VoidCallback onRingConsumed;
  final VoidCallback onOpenNoise;
  final VoidCallback onStartSleep;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final latest = records.firstOrNull;
    final activeSession = session;
    final actionLabel =
        activeSession == null ? _enterSleepMode : _resumeSleepSession;
    final onSleepAction = activeSession == null
        ? onStartSleep
        : () => context.push('/sleep/session');
    final wide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    if (animateRing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onRingConsumed());
    }
    final stages = latest == null || !latest.hasStages
        ? null
        : Padding(
            padding: const EdgeInsets.all(NativeLayout.padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('睡眠阶段', padding: EdgeInsets.zero),
                SleepStageSummary(
                  entry: latest,
                  horizontal: wide && !largeText,
                  highContrastText: true,
                ),
              ],
            ),
          );
    final conditions =
        weather == null ? null : _HomeWeather(snapshot: weather!);
    final overview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          Stack(children: [
            Positioned.fill(
                child: HomeCloudDrift(key: HomeLaunchScope.of(context)?.lake)),
            _masthead(context, wide, largeText),
          ])
        else
          _masthead(context, wide, largeText),
        const SizedBox(height: 24),
        if (latest != null)
          SleepHeroCard(
            entry: latest,
            now: now,
            animateRing: animateRing,
            weather: conditions,
            largeText: largeText,
          )
        else ...[
          if (conditions != null) ...[
            conditions,
            const SizedBox(height: NativeLayout.gap),
          ],
          QuietSurface(
            key: const ValueKey('home-first-night'),
            tint: tokens.bgCard,
            borderColor: tokens.glassBorder,
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              AppIcons.moon(size: 34, color: tokens.accent),
              const SizedBox(width: 15),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('还没有睡眠记录',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary)),
                  const SizedBox(height: 5),
                  Text('从今晚开始，了解你的睡眠',
                      style:
                          TextStyle(fontSize: 12, color: tokens.textSecondary)),
                ],
              )),
            ]),
          ),
        ],
      ],
    );
    final insight = latest == null || records.length < 2
        ? null
        : QuietSurface(
            padding: const EdgeInsets.all(NativeLayout.padding),
            onTap: () => showSleepDetailSheet(context, latest),
            semanticLabel: '查看睡眠时长变化与详情',
            child: Row(children: [
              SizedBox(
                  width: 30,
                  child: Center(
                      child: AppIcons.moon(size: 22, color: tokens.accent))),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  durationInsightSentence(
                    records.map((entry) => entry.durationMinutes),
                  ),
                  style: TextStyle(
                    fontFamily: AppTheme.sleepDigits,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              AppIcons.disclosure(tokens.textMuted),
            ]),
          );
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activeSession != null)
          _ActiveSessionCard(
            session: activeSession,
            now: now,
            onTap: onSleepAction,
          )
        else
          AppButton(
            key: const ValueKey('home-start-sleep'),
            label: _enterSleepMode,
            semanticLabel: actionLabel,
            onTap: onSleepAction,
            variant: AppButtonVariant.filled,
            minHeight: NativeLayout.button,
            leading: AppIcons.bed(size: 21, color: brandActionInk),
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: NativeLayout.gap),
        if (stages != null) ...[
          QuietSurface(
              tint: tokens.clearGlass,
              borderRadius: BorderRadius.circular(AppRadii.hero),
              child: stages),
          const SizedBox(height: NativeLayout.gap),
        ],
        if (insight != null) ...[
          insight,
          const SizedBox(height: NativeLayout.gap)
        ],
        if (weather case final snapshot?) ...[
          TonightComfortCard(
            weather: snapshot,
            largeText: largeText,
            actionLabel: actionLabel,
            onAction: onSleepAction,
          ),
          const SizedBox(height: NativeLayout.gap),
        ],
        _utilities(context, largeText),
      ],
    );
    final history = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: SectionHeader('最近记录', padding: EdgeInsets.only(left: 4)),
            ),
            if (records.isNotEmpty)
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AppButton(
                    label: '查看更多',
                    onTap: () => context.push('/stats/all'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    trailing: AppIcons.disclosure(tokens.accent),
                  ),
                ),
              ),
          ],
        ),
        QuietSurface(
          borderRadius: BorderRadius.circular(AppRadii.group),
          child: Column(children: [
            for (final (index, entry) in records.take(7).indexed) ...[
              if (index > 0) const InsetListDivider(),
              HomeRecordRow(entry: entry, largeText: largeText),
            ],
          ]),
        ),
      ],
    );
    return LayoutBuilder(builder: (context, constraints) {
      final margin = constraints.maxWidth <= 375
          ? NativeLayout.listMargin
          : NativeLayout.heroMargin;
      final twoColumns = records.isNotEmpty &&
          wide &&
          !largeText &&
          constraints.maxWidth >= 850;
      final maxWidth = twoColumns
          ? NativeLayout.panelWidth * (1 + 100 / 115) + 30
          : NativeLayout.panelWidth;
      final wideMargin =
          ((constraints.maxWidth - maxWidth) / 2).clamp(36.0, double.infinity);
      return ListView(
        padding: EdgeInsets.only(bottom: pageBottomInset(context)),
        children: [
          if (wide)
            Padding(
              padding: EdgeInsets.fromLTRB(
                  wideMargin, pageTopInset(context), wideMargin, 0),
              child: twoColumns
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Expanded(
                              flex: 115,
                              child: Column(children: [
                                overview,
                                const SizedBox(height: 20),
                                actions,
                              ])),
                          const SizedBox(width: 30),
                          Expanded(
                              flex: 100,
                              child: Padding(
                                  padding: const EdgeInsets.only(top: 56),
                                  child: history)),
                        ])
                  : Column(children: [
                      overview,
                      const SizedBox(height: 20),
                      actions,
                      if (records.isNotEmpty) ...[
                        const SizedBox(height: 27),
                        history,
                      ],
                    ]),
            )
          else ...[
            Stack(children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 34,
                child:
                    HomeLakeBackground(key: HomeLaunchScope.of(context)?.lake),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    margin + MediaQuery.paddingOf(context).left,
                    pageTopInset(context),
                    margin + MediaQuery.paddingOf(context).right,
                    0),
                child: overview,
              ),
            ]),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  margin + MediaQuery.paddingOf(context).left,
                  20,
                  margin + MediaQuery.paddingOf(context).right,
                  0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    actions,
                    if (records.isNotEmpty) ...[
                      const SizedBox(height: 27),
                      history
                    ],
                  ]),
            ),
          ],
        ],
      );
    });
  }

  Widget _masthead(
    BuildContext context,
    bool wide,
    bool largeText,
  ) {
    final tokens = AppTokens.of(context);
    final foreground = tokens.textPrimary;
    final brand = Row(mainAxisSize: MainAxisSize.min, children: [
      if (wide) ...[
        SizedBox.square(
          key: HomeLaunchScope.of(context)?.moon,
          dimension: 22,
          child: Opacity(
              opacity: HomeLaunchScope.of(context) == null ? 1 : 0,
              child: const LakeMoon()),
        ),
        const SizedBox(width: 8),
      ],
      Flexible(
          child: Opacity(
        key: HomeLaunchScope.of(context)?.title,
        opacity: HomeLaunchScope.of(context) == null ? 1 : 0,
        child: HomeBrandTitle(color: foreground),
      )),
    ]);
    final calendarAction = AppIconButton(
      label: '打开睡眠日历',
      onTap: () => context.push('/calendar'),
      size: NativeLayout.toolbar,
      backgroundColor: tokens.bgCard,
      borderColor: tokens.glassBorder,
      child: AppIcons.calendar(size: 20, color: foreground, strokeWidth: 1.7),
    );
    final date = _dateLine(context, showTime: wide || records.isEmpty);
    return Row(
      children: [
        Expanded(
          child: largeText
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  brand,
                  const SizedBox(height: 6),
                  date,
                ])
              : Row(children: [
                  brand,
                  const SizedBox(width: 14),
                  Expanded(child: date),
                ]),
        ),
        const SizedBox(width: 8),
        calendarAction,
      ],
    );
  }

  Widget _dateLine(BuildContext context, {required bool showTime}) {
    final tokens = AppTokens.of(context);
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    final weekday = const ['一', '二', '三', '四', '五', '六', '日'][now.weekday - 1];
    final date = '${now.month} 月 ${now.day} 日';
    return Semantics(
      key: const ValueKey('home-clock'),
      container: true,
      label: '当前时间 $hour:$minute，$date，星期$weekday',
      excludeSemantics: true,
      child: DefaultTextStyle(
        style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: tokens.textSecondary),
        child: Wrap(
          spacing: 8,
          runSpacing: 3,
          children: [
            Text(date),
            Text('周$weekday'),
            if (showTime) Text('$hour:$minute'),
          ],
        ),
      ),
    );
  }

  Widget _utilities(BuildContext context, bool largeText) {
    final tokens = AppTokens.of(context);
    final recent = records.take(7).toList();
    final averageMinutes = recent.isEmpty
        ? null
        : recent.fold<int>(0, (sum, entry) => sum + entry.durationMinutes) /
            recent.length;
    final averageCard = QuietSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(recent.isEmpty ? '平均时长' : '最近 ${recent.length} 条平均时长',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary)),
          const SizedBox(height: 6),
          if (averageMinutes == null)
            Text('暂无记录', style: TextStyle(color: tokens.textSecondary))
          else
            Text(
              formatDuration(Duration(minutes: averageMinutes.round())),
              style: AppTheme.num(context,
                  sleepMetric: true, size: 20, weight: FontWeight.w600),
            ),
        ],
      ),
    );
    final noiseCard = QuietSurface(
      key: const ValueKey('home-noise-card'),
      padding: const EdgeInsets.all(14),
      onTap: onOpenNoise,
      semanticLabel: '助眠音效',
      child: Row(
        children: [
          FeatureIcon.sounds.build(color: tokens.accentBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '助眠音效',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '自然之声',
                  maxLines: largeText ? null : 1,
                  overflow: largeText ? null : TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            key: const ValueKey('home-noise-chevron'),
            child: AppIcons.disclosure(tokens.textMuted),
          ),
        ],
      ),
    );
    if (largeText || MediaQuery.sizeOf(context).width < 375) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [averageCard, const SizedBox(height: 12), noiseCard],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: averageCard),
          const SizedBox(width: 12),
          Expanded(child: noiseCard),
        ],
      ),
    );
  }
}

class _HomeClock extends StatefulWidget {
  const _HomeClock({
    required this.clock,
    required this.builder,
  });

  final DateTime Function() clock;
  final Widget Function(DateTime now) builder;

  @override
  State<_HomeClock> createState() => _HomeClockState();
}

class _HomeClockState extends State<_HomeClock> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = widget.clock();
    _scheduleNextMinute();
  }

  @override
  void didUpdateWidget(covariant _HomeClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clock != oldWidget.clock) {
      _now = widget.clock();
      _scheduleNextMinute();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _scheduleNextMinute() {
    _timer?.cancel();
    final nextMinute = DateTime(
      _now.year,
      _now.month,
      _now.day,
      _now.hour,
      _now.minute + 1,
    );
    final delay = nextMinute.difference(_now);
    _timer = Timer(
      delay > Duration.zero ? delay : const Duration(minutes: 1),
      () {
        if (!mounted) return;
        setState(() => _now = widget.clock());
        _scheduleNextMinute();
      },
    );
  }

  @override
  Widget build(BuildContext context) => widget.builder(_now);
}

class _HomeWeather extends StatelessWidget {
  const _HomeWeather({
    required this.snapshot,
  });

  final WeatherSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final primary = tokens.textPrimary;
    final muted = tokens.textSecondary;
    final city = snapshot.city;
    final weatherLabel = [
      if (city != null) city,
      snapshot.weatherText,
      '${snapshot.temperature.round()} 度',
    ].join('，');
    return Semantics(
      key: const ValueKey('home-weather'),
      container: true,
      label: weatherLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 5,
            children: [
              HomeWeatherIcon(
                key: const ValueKey('home-weather-icon'),
                snapshot: snapshot,
                onImage: false,
              ),
              Text('${snapshot.temperature.round()}°',
                  style: AppTheme.num(context,
                      size: 32,
                      weight: FontWeight.w600,
                      color: primary,
                      letterSpacing: -1)),
            ],
          ),
          const SizedBox(height: 3),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            children: [
              if (city != null)
                Text(city, style: TextStyle(fontSize: 13, color: muted)),
              Text(snapshot.weatherText,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: primary)),
            ],
          ),
        ],
      ),
    );
  }
}

/// 会话进行中时占住首页主按钮位的那张卡。
///
/// 圆环显示已过时长占计划时长的比例。
class _ActiveSessionCard extends StatelessWidget {
  const _ActiveSessionCard({
    required this.session,
    required this.now,
    required this.onTap,
  });

  final SleepSession session;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final elapsed = session.elapsedLabelAt(now);

    return GlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.panel),
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      semanticLabel: '$_resumeSleepSession，已睡 $elapsed',
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: session.progressAt(now),
                  strokeWidth: 3,
                  backgroundColor: tokens.border,
                  valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
                ),
                AppIcons.moon(size: 18, color: tokens.accent, strokeWidth: 1.8),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _resumeSleepSession,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '已睡 $elapsed',
                  style: TextStyle(
                      fontFamily: AppTheme.sleepDigits,
                      fontSize: 13,
                      color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          AppIcons.disclosure(tokens.textMuted),
        ],
      ),
    );
  }
}

/// 最近记录中的一行。
class HomeRecordRow extends StatelessWidget {
  const HomeRecordRow({
    super.key,
    required this.entry,
    required this.largeText,
  });

  final SleepEntry entry;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final score = entry.score;
    final timeStyle = AppTheme.num(
      context,
      sleepMetric: true,
      size: 12,
      color: tokens.textSecondary,
    );
    final metadata = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              entry.shortDateLabel,
              style: AppTheme.num(
                context,
                size: 14,
                weight: FontWeight.w600,
              ),
            ),
            if (entry.quality != null)
              Tag(
                  label: entry.quality!.label,
                  foreground: tokens.textSecondary),
            if (entry.hasSnore)
              AppIcons.snore(
                  size: 12, color: tokens.accentBlue, strokeWidth: 1.6),
            if (entry.hasTalk)
              AppIcons.bubble(
                  size: 12, color: tokens.accentViolet, strokeWidth: 1.6),
          ],
        ),
        const SizedBox(height: 2),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcons.bed(
                    size: 11, color: tokens.textSecondary, strokeWidth: 1.8),
                const SizedBox(width: 4),
                Flexible(child: Text(entry.bedtimeLabel, style: timeStyle)),
              ],
            ),
            Text('→', style: timeStyle),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcons.sun(
                    size: 11, color: tokens.textSecondary, strokeWidth: 1.8),
                const SizedBox(width: 4),
                Flexible(child: Text(entry.wakeLabel, style: timeStyle)),
              ],
            ),
          ],
        ),
      ],
    );
    final metrics = Column(
      crossAxisAlignment:
          largeText ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(
          formatDuration(entry.duration),
          style: AppTheme.num(context,
              sleepMetric: true,
              size: 15,
              weight: FontWeight.w500,
              color: tokens.textPrimary),
        ),
        if (score != null)
          Text(
            '${entry.isEstimated ? '估算' : '评分'} $score',
            style: AppTheme.num(
              context,
              sleepMetric: true,
              size: 12,
              weight: FontWeight.w600,
              color: tokens.textSecondary,
            ),
          ),
      ],
    );
    return Pressable.listRow(
      onTap: () => showSleepDetailSheet(context, entry),
      semanticLabel: '查看 ${entry.dateLabel} 的睡眠记录',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (largeText) ...[
              metadata,
              const SizedBox(height: 6),
              metrics,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: metadata), metrics],
              ),
            if (entry.hasStages) ...[
              const SizedBox(height: 12),
              StageRibbon(stages: entry.stages),
              const SizedBox(height: 10),
              StageLegend(
                  stages: entry.stages, style: StageLegendStyle.labelled),
            ],
          ],
        ),
      ),
    );
  }
}
