import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

const brandActionFill = Color(0xFFF2C97A);
const brandActionInk = Color(0xFF111113);

/// 「夜深」浅色与深色主题的语义颜色、材质令牌。
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bgBase,
    required this.bgCard,
    required this.bgCardSolid,
    required this.bgRaised,
    required this.bgMuted,
    required this.bgInput,
    required this.bgNavbar,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.accentViolet,
    required this.accentBlue,
    required this.border,
    required this.borderStrong,
    required this.glassBorder,
    required this.sheetBg,
    required this.specular,
    required this.material,
    required this.materialStrong,
    required this.danger,
    required this.warn,
    required this.caution,
    required this.good,
    required this.durationBarPalette,
    required this.stageDeep,
    required this.stageLight,
    required this.stageRem,
    required this.stageAwake,
    required this.overlayScrim,
  });

  // ── Backgrounds ────────────────────────────────────────────────────────────
  final Color bgBase;
  final Color bgCard;
  final Color bgCardSolid;
  final Color bgRaised;
  final Color bgMuted;
  final Color bgInput;
  final Color bgNavbar;

  // ── Text ───────────────────────────────────────────────────────────────────
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  // ── Accents ────────────────────────────────────────────────────────────────
  final Color accent;

  /// 浅色凹槽上的小号强调文字需要更深的琥珀色以维持 4.5:1。
  Color get accentText => isDark ? accent : warn;
  final Color accentSoft;
  final Color accentViolet;
  final Color accentBlue;

  // ── Borders & material ─────────────────────────────────────────────────────
  final Color border;
  final Color borderStrong;
  final Color glassBorder;
  final Color sheetBg;

  /// Inner top highlight used by the glass material (`inset 0 1px 0`).
  final Color specular;
  final Color material;
  final Color materialStrong;

  // ── Semantic ───────────────────────────────────────────────────────────────
  final Color danger;
  final Color warn;
  final Color caution;

  /// 正向判断（达标 / 恢复良好）的文字色。
  final Color good;

  /// 从 6 到 9 小时，每半小时一个柱色锚点。
  final List<Color> durationBarPalette;

  // ── Sleep stages ───────────────────────────────────────────────────────────
  final Color stageDeep;
  final Color stageLight;
  final Color stageRem;
  final Color stageAwake;

  // ── Multi-value ────────────────────────────────────────────────────────────
  final Color overlayScrim;

  bool get isDark => this == dark;
  Color get primaryActionFill =>
      isDark ? const Color(0xFFF3CB84) : brandActionFill;
  Color get primaryActionPressed =>
      isDark ? const Color(0xFFFFBD59) : const Color(0xFFF7B44C);
  Color get navFrost => bgNavbar.withValues(alpha: isDark ? .72 : .62);
  Color get navRim => isDark ? liquidSpecular : const Color(0x24111113);
  Color get navSelection => Colors.black.withValues(alpha: isDark ? .52 : .08);
  Color get clearGlass => bgCard.withValues(alpha: isDark ? .4 : .5);

  /// 确认弹窗的磨砂底：比普通卡片略实，保证正文压在任意页面上都读得清。
  Color get dialogFill =>
      isDark ? const Color(0xDB2C2C30) : const Color(0xD1FBFBFA);

  /// 确认弹窗里非主操作胶囊的填色；主操作用 [primaryActionFill]。
  Color get dialogActionFill =>
      isDark ? const Color(0x14FFFFFF) : const Color(0x0D000000);

  /// 确认弹窗的蒙层：浅色轻压一层，深色压暗一半。
  Color get dialogScrim =>
      isDark ? const Color(0x7A0B0B0D) : const Color(0x33111113);

  Color get ink3 => isDark ? const Color(0xFF4A4A50) : const Color(0xFFB4B4B9);
  Color get mist => isDark ? const Color(0xFF141A20) : const Color(0xFFDCE5EB);
  Color get horizon => isDark ? bgBase : const Color(0xFFF3EFE8);
  static const sun = Color(0xFFFFFBF0);

  static const light = AppTokens(
    bgBase: Color(0xFFF6F6F4),
    bgCard: Color(0xB8FFFFFF),
    bgCardSolid: Color(0xFFFBFBFA),
    bgRaised: Color(0xFFFFFFFF),
    bgMuted: Color(0xFFECECE9),
    bgInput: Color(0xFFECECE9),
    bgNavbar: Color(0xB8FFFFFF),
    textPrimary: Color(0xFF111113),
    textSecondary: Color(0xFF6E6E73),
    textMuted: Color(0xFF66666B),
    accent: Color(0xFFB4791F),
    accentSoft: Color(0xFFECECE9),
    accentViolet: Color(0xFF111113),
    accentBlue: Color(0xFF6E6E73),
    border: Color(0xFFDCDCD8),
    borderStrong: Color(0xFFB4B4B9),
    glassBorder: Color(0xCCFFFFFF),
    sheetBg: Color(0xFFFBFBFA),
    specular: Color(0xF2FFFFFF),
    material: Color(0xB8FFFFFF),
    materialStrong: Color(0xFFFBFBFA),
    danger: Color(0xFFB43E28),
    warn: Color(0xFF875814),
    caution: Color(0xFF66666B),
    good: Color(0xFF376E4D),
    durationBarPalette: [
      Color(0xFFC76264),
      Color(0xFFCE7346),
      Color(0xFFB7862E),
      Color(0xFF36927F),
      Color(0xFF4A85B8),
      Color(0xFF786CC2),
      Color(0xFFA35C9B),
    ],
    stageDeep: Color(0xFF111113),
    stageLight: Color(0xFFB4B4B9),
    stageRem: Color(0xFFB4791F),
    stageAwake: Color(0xFF6E6E73),
    overlayScrim: Color(0x59111113),
  );

  static const dark = AppTokens(
    bgBase: Color(0xFF0B0B0D),
    bgCard: Color(0x992C2C30),
    bgCardSolid: Color(0xFF2C2C30),
    bgRaised: Color(0xFF2C2C30),
    bgMuted: Color(0xFF2A2A2E),
    bgInput: Color(0xFF2A2A2E),
    bgNavbar: Color(0x992C2C30),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFF98989F),
    textMuted: Color(0xFF98989F),
    accent: Color(0xFFE9B45C),
    accentSoft: Color(0xFF2A2A2E),
    accentViolet: Color(0xFFF5F5F7),
    accentBlue: Color(0xFF98989F),
    border: Color(0xFF303034),
    borderStrong: Color(0xFF4A4A50),
    glassBorder: Color(0x2EFFFFFF),
    sheetBg: Color(0xFF2C2C30),
    specular: Color(0x2EFFFFFF),
    material: Color(0x992C2C30),
    materialStrong: Color(0xFF2C2C30),
    danger: Color(0xFFFF9985),
    warn: Color(0xFFE9B45C),
    caution: Color(0xFF98989F),
    good: Color(0xFF88BE9E),
    durationBarPalette: [
      Color(0xFFF28E91),
      Color(0xFFF4A077),
      Color(0xFFE9B95D),
      Color(0xFF63C6AC),
      Color(0xFF7DB8F0),
      Color(0xFFA598F3),
      Color(0xFFDD91D3),
    ],
    stageDeep: Color(0xFFF5F5F7),
    stageLight: Color(0xFF4A4A50),
    stageRem: Color(0xFFE9B45C),
    stageAwake: Color(0xFF98989F),
    overlayScrim: Color(0x59111113),
  );

  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>() ?? light;

  List<BoxShadow> get surfaceShadow => quietShadow;
  Color get quietFill => bgCard;
  Color get cardEdge => glassBorder;
  List<BoxShadow> get quietShadow => isDark
      ? const []
      : const [
          BoxShadow(
              color: Color(0x12111113), blurRadius: 30, offset: Offset(0, 10)),
        ];

  /// 顶部内缘的镜面高光——比 [specular] 更亮、更集中。
  Color get liquidSpecular =>
      this == dark ? const Color(0x33FFFFFF) : const Color(0xE6FFFFFF);

  Color get liquidEdge => glassBorder;

  /// 内缘描边的过渡色（从顶部高光走到这里，再收到底部）。
  Color get liquidRim =>
      this == dark ? const Color(0x1FFFFFFF) : const Color(0xB3FFFFFF);

  /// 底部 / 侧边的收边，比 [liquidRim] 暗一档。
  Color get liquidRimSoft =>
      this == dark ? const Color(0x0FFFFFFF) : const Color(0x4DFFFFFF);

  /// 内缘那圈宽而模糊的柔光，模拟光在玻璃厚度里散开。
  Color get liquidGlow =>
      this == dark ? const Color(0x14FFFFFF) : const Color(0x33FFFFFF);

  Color get liquidFringeCool => mist.withValues(alpha: .1);
  Color get liquidFringeWarm => primaryActionFill.withValues(alpha: .08);

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return t < 0.5 ? this : other;
  }
}

/// CSS `color-mix(in srgb, a pA%, b)` 的等价物（`b` 的占比是 `1 - pA`）。
///
/// **不要用 `Color.alphaBlend` 顶替。** 两者只有在 `a` **完全不透明**时才相等：
/// `alphaBlend` 的语义是「把 a 盖在 b 上」，于是 b 的权重变成 `1 - pA·aA`；
/// 而 `color-mix` 是**按各自不透明度加权求平均**，b 的权重就是 `1 - pA`。
///
/// 原型大量使用 `--accent-soft`，而它恰恰**不是**不透明的（浅色 α=.12、深色 α=.20）。
/// 照 `alphaBlend` 写出来，混进去的蓝会比设计浓约 8 倍——2026-10-16 在真机上
/// 一眼看出来的「全部数据页 hero 太蓝」就是这一处。
///
/// `color-mix(in srgb, X p%, transparent)` 用 `colorMix(X, p, Colors.transparent)` 表达；
/// 把结果再叠到某个实底上时，才轮到 `Color.alphaBlend`。
Color colorMix(Color a, double percentA, Color b) {
  final p = percentA.clamp(0.0, 1.0);
  final q = 1 - p;
  final alpha = p * a.a + q * b.a;
  if (alpha <= 0) return const Color(0x00000000);
  double channel(double ca, double cb) => (p * a.a * ca + q * b.a * cb) / alpha;
  return Color.from(
    alpha: alpha,
    red: channel(a.r, b.r),
    green: channel(a.g, b.g),
    blue: channel(a.b, b.b),
  );
}

abstract final class NativeLayout {
  static const double panelWidth = 560;
  static const double heroMargin = 20;
  static const double listMargin = 16;
  static const double gap = 14;
  static const double padding = 18;
  static const double row = 54;
  static const double doubleRow = 66;
  static const double toolbar = 44;
  static const double button = 50;
  static const double saveButton = 54;
  static const double blur = 24;
  static const double rim = .5;

  /// iOS 27 确认弹窗：320 宽的浮层、16 的磨砂高斯模糊、48 高的胶囊按钮。
  static const double alertWidth = 320;
  static const double alertBlur = 16;
  static const double alertButton = 48;
}

abstract final class AppRadii {
  static const double ribbon = 8;
  static const double card = 26;
  static const double panel = 24;
  static const double group = 26;
  static const double sheet = 28;
  static const double hero = 28;
  static const double alert = 34;
  static const double wheelHighlight = 8;
  static const double pill = 999;
  static const double tabBar = pill;
}

abstract final class AppDurations {
  /// `cubic-bezier(.22, 1, .36, 1)` — the prototype's standard easing.
  static const standard = Duration(milliseconds: 340);

  /// `cubic-bezier(.34, 1.56, .64, 1)` — the springy tap/press easing.
  static const springy = Duration(milliseconds: 200);

  static const selection = Duration(milliseconds: 250);

  /// 选中态底色 / 描边的过渡。比 `standard` 短：控件状态要跟手，不能拖。
  static const control = Duration(milliseconds: 200);

  /// 底部弹层进场。比退场慢一点——进场是「升起来」，退场要「走得干脆」。
  static const sheetIn = Duration(milliseconds: 340);

  /// 底部弹层退场（点蒙层、点把手、下滑甩走都走它）。
  static const sheetOut = Duration(milliseconds: 240);

  /// 弹层被拉下一截、没够着关闭阈值后弹回原位。
  static const sheetSettle = Duration(milliseconds: 260);

  /// iOS 27 确认弹窗的进场弹簧落定时间与淡出时长。
  static const alertIn = Duration(milliseconds: 404);
  static const alertOut = Duration(milliseconds: 200);
}

abstract final class AppMotion {
  static const standardCurve = Cubic(0.22, 1, 0.36, 1);
  static const springyCurve = Cubic(0.34, 1.56, 0.64, 1);

  /// 弹层进场：起手快、落定稳（ease-out-expo 一类）。
  ///
  /// **不带回弹。** 面板下沿贴着屏幕底，任何过冲都会把它抬起一条缝，
  /// 露出后面的画面——那不是弹簧，是断片。
  static const sheetEnterCurve = Cubic(0.16, 1, 0.3, 1);

  /// 弹层退场：加速离场，不拖泥带水。
  static const sheetExitCurve = Cubic(0.4, 0, 1, 1);

  /// 确认弹窗进场：质量 1、刚度 522.35、临界阻尼的弹簧。
  static const Curve alertEnterCurve = _AlertSpringCurve();
}

class _AlertSpringCurve extends Curve {
  const _AlertSpringCurve();

  static const _settleSeconds = .404;
  static final _simulation = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 522.35),
    0,
    1,
    0,
  );

  @override
  double transformInternal(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    return _simulation.x(t * _settleSeconds).clamp(0.0, 1.0);
  }
}

/// 首页宽屏布局与导航快捷入口的断点。
const double kWideLayoutBreakpoint = 768;

const double kSubpageNavigationHeight = 44;
const double kSubpageToolbarPadding = 6;

const double kBottomNavigationHeight = 62;

/// 首页与睡眠会话共用的暮色表面。
abstract final class DuskColors {
  static const canvas = Color(0xFF0B0B0D);
  static const panel = Color(0xFF2C2C30);
  static const raised = Color(0xFF39393E);
  static const sage = Color(0xFFE9B45C);
  static const cream = Color(0xFFF5F5F7);
  static const muted = Color(0xFF98989F);
  static const photoOverlay = Color(0xAD0B0B0D);
}

/// 原生启动窗口与 Flutter 开屏共用的品牌底色。
abstract final class SplashColors {
  static const background = Color(0xFF0B1724);
}
