import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// 夜深的手绘界面图标。统一 24×24 视口、圆头圆角，并用留白控制小尺寸下的辨识度。
class AppIcons {
  const AppIcons._();

  static const _compass = '<circle cx="12" cy="12" r="8.75"/>'
      '<path d="m15.8 8.2-2.1 5.5-5.5 2.1 2.1-5.5z"/>';
  static const _home =
      '<path d="m3.5 11 7.4-6.7a1.65 1.65 0 0 1 2.2 0l7.4 6.7m-1.7-1.5v9a1.5 1.5 0 0 1-1.5 1.5H6.7a1.5 1.5 0 0 1-1.5-1.5v-9m4.5 10.5v-5.5a1 1 0 0 1 1-1h2.6a1 1 0 0 1 1 1V20"/>';
  static const _moon =
      '<path d="M10.2 4.2a7.8 7.8 0 1 0 7.9 10.9 6.7 6.7 0 0 1-7.9-10.9Z" '
      'fill="currentColor" fill-opacity=".20"/>'
      '<path d="M17.7 3.5c0 2.1 1 3.1 3.1 3.1-2.1 0-3.1 1-3.1 3.1 0-2.1-1-3.1-3.1-3.1 2.1 0 3.1-1 3.1-3.1Z" '
      'fill="currentColor" stroke="none"/>'
      '<circle cx="21" cy="11.4" r=".8" fill="currentColor" stroke="none"/>';
  static const _restlessSleep =
      '<path d="M3.5 10v10m17-5.5V20m-17-2h17m-17-2.5h17v-1a2.5 2.5 0 0 0-2.5-2.5h-7v3.5M5.5 15.5v-3h3a2 2 0 0 1 2 2v1M8.5 6h7m-2.4-2.4L15.5 6l-2.4 2.4"/>';
  static const _nightmare =
      '<path d="M10.5 3.8a8.5 8.5 0 1 0 9.8 10.6c-.7.2-1.4.3-2.2.3a7.6 7.6 0 0 1-7.6-7.6c0-1.2.2-2.3.6-3.4zM18.4 3.1l-2.6 3.8h3.9l-2.5 3.9"/>';
  static const _pen =
      '<path d="m4 20 4.6-.9 10.7-10.7a2.3 2.3 0 0 0-3.3-3.3L5.4 15.7 4 20Zm10.6-13.5 3.3 3.3M4 20h15.5"/>';
  static const _chart =
      '<path d="M4 5v13a2 2 0 0 0 2 2h14m-12-5 4.1-4.2 3 2.5 4.4-5.7"/>';
  static const _gear = '<circle cx="12" cy="12" r="3.15"/>'
      '<path d="M10.3 3.3h3.4l.7 2.3 1.8 1 2.3-.6 1.7 2.9-1.7 1.8v2.6l1.7 1.8-1.7 2.9-2.3-.6-1.8 1-.7 2.3h-3.4l-.7-2.3-1.8-1-2.3.6-1.7-2.9 1.7-1.8v-2.6L3.8 8.9 5.5 6l2.3.6 1.8-1z"/>';
  static const _music = '<path d="M9 17.5V6.1l10-2.2v11.3M9 9.6l10-2.2"/>'
      '<ellipse cx="6.4" cy="17.8" rx="2.6" ry="2.2"/>'
      '<ellipse cx="16.4" cy="15.5" rx="2.6" ry="2.2"/>';
  static const _chevronDown = '<path d="m7 9.5 5 5 5-5"/>';
  static const _chevronRight = '<path d="m9.5 6.5 5.4 5.5-5.4 5.5"/>';
  static const _chevronLeft = '<path d="m14.5 6.5-5.4 5.5 5.4 5.5"/>';
  static const _chevronUp = '<path d="m7 14.5 5-5 5 5"/>';
  static const _calendar =
      '<rect x="3.5" y="5.5" width="17" height="15" rx="3"/>'
      '<path d="M8 3.5v4m8-4v4m-12.5 3h17"/>'
      '<path d="M8 14.5h.01m4-.01h.01m4-.01h.01m-8.02 3h.01m4-.01h.01"/>';
  static const _reviewJournal =
      '<path d="M7 3h10.8A2.2 2.2 0 0 1 20 5.2v13.6a2.2 2.2 0 0 1-2.2 2.2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2Z" '
      'fill="currentColor" fill-opacity=".07"/>'
      '<path d="M8.5 3v18M3.5 7.3h3m-3 4.7h3m-3 4.7h3"/>'
      '<path d="M14.4 6.2a3.1 3.1 0 1 0 3.2 4 2.9 2.9 0 0 1-3.2-4Z" '
      'fill="currentColor" stroke="none"/>'
      '<path d="M11.5 15.2h5.6m-5.6 2.5h3.6" stroke-opacity=".62"/>';
  static const _play =
      '<path d="M7.2 5.4a.9.9 0 0 1 1.4-.8l10 6.6a.95.95 0 0 1 0 1.6l-10 6.6a.9.9 0 0 1-1.4-.8z"/>';
  static const _stop =
      '<rect x="5.5" y="5.5" width="13" height="13" rx="2.2"/>';
  static const _star =
      '<path d="m12 3.4 2.75 5.55 6.15.9-4.45 4.35 1.05 6.15L12 17.45l-5.5 2.9 1.05-6.15L3.1 9.85l6.15-.9Z"/>';
  static const _wave =
      '<path d="M2.8 12h2l2.2-4 2.6 9.2L13 5.5l2.5 10 2.2-3.5h3.5"/>';
  static const _bed =
      '<path d="M3.5 6.5v13m17-4.5v4.5m-17-2.25h17M4 14.5V10h4a2 2 0 0 1 2 2v2.5m0 0V9h7.5a3 3 0 0 1 3 3v2.5z"/>';
  static const _sun = '<circle cx="12" cy="12" r="4.1"/>'
      '<path d="M12 2.8v2m0 14.4v2m9.2-9.2h-2M4.8 12h-2m15.7-6.5-1.4 1.4M6.9 17.1l-1.4 1.4m13 0-1.4-1.4M6.9 6.9 5.5 5.5"/>';
  static const _snore =
      '<path d="M4 15.5h3a1.7 1.7 0 0 0 0-3.4m-3 6h7.1a1.7 1.7 0 1 0 0-3.4M13 5.7h5.8L13 12h5.8"/>';
  static const _bubble =
      '<path d="M7 4.5h10a3.5 3.5 0 0 1 3.5 3.5v6.3a3.5 3.5 0 0 1-3.5 3.5H9.3l-5.8 2.7V8A3.5 3.5 0 0 1 7 4.5Z"/>'
      '<path d="M8 9.4h8m-8 3.9h5.3"/>';
  static const _sparkle =
      '<path d="M12 3.8c.8 5.3 2.9 7.4 8.2 8.2-5.3.8-7.4 2.9-8.2 8.2-.8-5.3-2.9-7.4-8.2-8.2 5.3-.8 7.4-2.9 8.2-8.2Z"/>';
  static const _clock = '<circle cx="12" cy="12" r="8.65"/>'
      '<path d="M12 7.3v4.9l3.2 1.9"/>';
  static const _check = '<path d="m5 12.3 4.4 4.4L19 7.1"/>';
  static const _about = '<circle cx="12" cy="12" r="8.65"/>'
      '<path d="M12 11v5m0-8.4h.01"/>';
  static const _sleep =
      '<path d="M9.9 5a7.7 7.7 0 1 0 8.7 9.4A7 7 0 0 1 9.9 5ZM15 4.5h4.8L15 9.7h4.8"/>';
  static const _volume =
      '<path d="M4 9.4h3.5l4.4-4v13.2l-4.4-4H4zM15 9a4.25 4.25 0 0 1 0 6m2.8-8.1a7.15 7.15 0 0 1 0 10.2"/>';
  static const _timer = '<circle cx="12" cy="13.5" r="7.55"/>'
      '<path d="M9.2 2.7h5.6M12 2.7V6m4.9 1.8 1.5-1.4m-6.4 3.3v4l2.4 1.7"/>';
  static const _ai = '<rect x="5.4" y="5.4" width="13.2" height="13.2" rx="3"/>'
      '<path d="M9 3v2.4M15 3v2.4M21 9h-2.4m2.4 6h-2.4M9 21v-2.4m6 2.4v-2.4M3 9h2.4M3 15h2.4M12 8.5l.9 2.6 2.6.9-2.6.9-.9 2.6-.9-2.6-2.6-.9 2.6-.9z"/>';
  static const _forest =
      '<path fill="currentColor" fill-opacity=".32" stroke="none" '
      'd="m16 3 5.9 11.6h-4.8v3.6h-2.2v-3.6h-4.8Z"/>'
      '<path fill="currentColor" fill-opacity=".24" '
      'd="m8.7 5-4.1 6.8h2L2.8 18h11.8l-3.8-6.2h2Z"/>'
      '<path d="M8.7 18v3"/>';
  static const _fire = '<path fill="currentColor" fill-opacity=".28" '
      'd="M12.8 2.8c.8 4-2.4 5.5-1.2 8.3 1.7-.7 2.8-2.2 3.2-4.2 '
      '2.4 2.3 4 4.6 4 7.2a6.8 6.8 0 0 1-13.6 0c0-2.5 1.3-4.9 3.5-7 '
      '0 1.6.3 2.5.9 3.1-.2-3 1-5.3 3.2-7.4Z"/>'
      '<path fill="currentColor" stroke="none" '
      'd="M12.4 13c.5 1.8 2.3 2.6 2.3 4.3a2.7 2.7 0 1 1-5.4 0c0-1.6 1.8-2.7 3.1-4.3Z"/>';
  static const _ocean = '<path fill="currentColor" fill-opacity=".28" '
      'd="M2.7 16.8c3.3-.4 4.8-3.8 6.7-7.2 2.5-4.6 7.3-5.8 10.6-2.9 '
      'c-3.3-.3-5.2 2.4-4.3 5.3.7 2.6 3 4.2 5.6 4.3 '
      'q-2.5 3.4-6.1 1.1-3.5 2.9-6.7.2-3.1 2-5.8-.8Z"/>';
  static const _rain =
      '<path d="M6.6 15a4.1 4.1 0 0 1 .7-8.1 5.45 5.45 0 0 1 10.3 1 3.65 3.65 0 0 1 .8 7.1M9 15.5l-1.4 3m5.1-2.3-1.4 3m5.1-3.7-1.4 3"/>';
  static const _fan = '<circle cx="12" cy="12" r="1.8"/>'
      '<path d="M11 10.3c-2-3.4-.6-6.8 2-6.8 1.6 0 2.4 1.3 1.8 2.6l-1.6 4.2m.75 2c4-.4 6.2 2.5 5 4.7-.8 1.4-2.2 1.5-3.2.4l-3-3.5m-2-.1c-1.9 3.5-5.5 3.8-6.7 1.6-.8-1.4-.1-2.6 1.3-2.9l4.8-.6"/>';
  static const _stream = '<path fill="currentColor" fill-opacity=".28" '
      'd="M8.2 3.8c6.6 1.8 7.1 4.2 2.4 6.5-6.3 3.2-9.1 6.2-6.6 10.1h13.7 '
      'c-6.4-3-6.4-5.2-1.7-8.5 5.8-4 3.6-7.3-2.6-8.1Z"/>';
  static const _wind =
      '<path d="M2.8 8.4h8a2.5 2.5 0 1 0-2.4-3.2M4.4 12.2h13.5a2.8 2.8 0 1 0-2.7-3.6"/>'
      '<path fill="currentColor" fill-opacity=".28" '
      'd="M8.4 16.8c2.6-2.5 5.6-2 9.1.7-2 3.7-6.3 4.6-9.1-.7Z"/>';
  static const _trash =
      '<path d="M4.5 7.2h15m-10.3 0V5.8A1.4 1.4 0 0 1 10.6 4.4h2.8a1.4 1.4 0 0 1 1.4 1.4v1.4m-8.7 0 1 11.2a1.7 1.7 0 0 0 1.7 1.6h6.4a1.7 1.7 0 0 0 1.7-1.6l1-11.2m-7.7 3.5v5.6m3.6-5.6v5.6"/>';
  static const _holdEnd =
      '<path d="M9.3 12V6.4a1.45 1.45 0 0 1 2.9 0v4.4h3.7a2.1 2.1 0 0 1 2.1 2.4l-.6 3.6a4 4 0 0 1-4 3.5h-1.7a4 4 0 0 1-3.1-1.5l-3.5-4.5a1.4 1.4 0 0 1 2.1-1.8L9 14.1M5.4 7.3a5.3 5.3 0 0 1 2.2-4.1m6.5 0a5.3 5.3 0 0 1 2.1 4.1"/>';
  static const _soundOff =
      '<path d="M4 9.4h3.5l4.4-4v13.2l-4.4-4H4zM15.4 9.7l4.7 4.6m0-4.6-4.7 4.6"/>';
  static const _book =
      '<path d="M12 6.8C9.9 4.8 6.6 4.5 3.8 5.5v13c2.8-1 6.1-.7 8.2 1.3 2.1-2 5.4-2.3 8.2-1.3v-13c-2.8-1-6.1-.7-8.2 1.3Zm0 0v13M6.5 9.2h2m6.9 0h2"/>';
  static const _refresh =
      '<path d="M19.5 10a7.8 7.8 0 0 0-13.6-3.2l-2.1 2.4m0-4.2v4.2H8m-3.5 4.8a7.8 7.8 0 0 0 13.6 3.2l2.1-2.4m0 4.2v-4.2H16"/>';
  static const _rotateDevice =
      '<rect x="7.6" y="4.4" width="8.8" height="15.2" rx="2.15" transform="rotate(-28 12 12)"/>'
      '<path d="M3.4 9.4V6.2L6.5 6m11 12 3.1-.2v-3.2M3.6 6.5a9.5 9.5 0 0 1 5-3.5m11.8 14.5a9.5 9.5 0 0 1-5 3.5"/>';
  static const _tabStats =
      '<rect x="4" y="12" width="3.5" height="8" rx="1.2"/>'
      '<rect x="10.25" y="8.25" width="3.5" height="11.75" rx="1.2"/>'
      '<rect x="16.5" y="4" width="3.5" height="16" rx="1.2"/>';
  static const _starFilled = '<g fill="currentColor" stroke="none">$_star</g>';

  static String _hex(Color color) {
    final value = color.toARGB32();
    final rgb = value & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0')}';
  }

  /// `glyph` 交给 `flutter_svg` 的那份 SVG 文档，以纯字符串形式返回。
  ///
  /// 单独抽出来，是为了能直接断言颜色替换的结果。从 widget 树上读回来是做不到的：
  /// `SvgStringLoader` 把字符串留作私有字段，公开的 `provideSvg` 又标了 `@protected`。
  static String svgFor(
    String body, {
    required Color color,
    double strokeWidth = 1.6,
  }) {
    final paint = _hex(color);
    // `currentColor` is substituted textually: flutter_svg leaves the literal
    // token unresolved, which would paint these fills black in dark mode.
    final resolved = body.replaceAll('currentColor', paint);
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none" stroke="$paint" stroke-width="$strokeWidth" '
        'stroke-linecap="round" stroke-linejoin="round">$resolved</svg>';
  }

  /// 将路径按指定尺寸和主题色绘制。
  static Widget glyph(
    String body, {
    double size = 24,
    Color? color,
    double strokeWidth = 1.6,
    String? semanticLabel,
  }) {
    // 漏传 color 会在深色背景上画成黑色——记录页事件图标变黑就是这个原因，
    // 所以这里显式炸出来。下一行的 `??` 并非多余的兜底：`assert` 不参与空类型提升
    // （release 下还会被整体剥掉），把 `Color?` 交给 `Color` 形参本就编译不过，两种构建里
    // 都必须留着它。取舍是 release 下仍退回黑色、与本轮修复前行为一致，不让一条新断言把
    // 线上应用打崩；真正的护栏是这条 assert 与测试，不是这个兜底。
    assert(color != null, 'AppIcons 必须显式传 color：漏传会画成黑色');
    final svg = svgFor(
      body,
      color: color ?? const Color(0xFF000000),
      strokeWidth: strokeWidth,
    );

    final picture = SvgPicture.string(
      svg,
      width: size,
      height: size,
      // Exclude from semantics by default; callers that need a label wrap the
      // icon in a labelled control, matching the prototype's aria handling.
      excludeFromSemantics: semanticLabel == null,
      semanticsLabel: semanticLabel,
    );
    return picture;
  }

  static Widget compass(
          {double size = 24, required Color color, double strokeWidth = 1.6}) =>
      glyph(_compass, size: size, color: color, strokeWidth: strokeWidth);

  static Widget home(
          {double size = 24, required Color color, double strokeWidth = 1.6}) =>
      glyph(_home, size: size, color: color, strokeWidth: strokeWidth);

  static Widget chevronLeft(
          {double size = 24, required Color color, double strokeWidth = 1.6}) =>
      glyph(_chevronLeft, size: size, color: color, strokeWidth: strokeWidth);

  static Widget book(
          {double size = 24, required Color color, double strokeWidth = 1.6}) =>
      glyph(_book, size: size, color: color, strokeWidth: strokeWidth);

  static Widget reviewJournal({double size = 24, required Color color}) =>
      glyph(_reviewJournal, size: size, color: color, strokeWidth: 0.64);

  static Widget refresh(
          {double size = 24, required Color color, double strokeWidth = 1.6}) =>
      glyph(_refresh, size: size, color: color, strokeWidth: strokeWidth);

  static Widget rotateDevice(
          {double size = 24, required Color color, double strokeWidth = 1.6}) =>
      glyph(_rotateDevice, size: size, color: color, strokeWidth: strokeWidth);

  static Widget moon(
          {double size = 24, Color? color, double strokeWidth = 1.2}) =>
      glyph(_moon, size: size, color: color, strokeWidth: strokeWidth);

  static Widget restlessSleep({double size = 24, required Color color}) =>
      glyph(_restlessSleep, size: size, color: color);

  static Widget nightmare({double size = 24, required Color color}) =>
      glyph(_nightmare, size: size, color: color);

  static Widget pen(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_pen, size: size, color: color, strokeWidth: strokeWidth);

  static Widget chart(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_chart, size: size, color: color, strokeWidth: strokeWidth);

  static Widget gear(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_gear, size: size, color: color, strokeWidth: strokeWidth);

  static Widget music(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_music, size: size, color: color, strokeWidth: strokeWidth);

  static Widget chevronDown(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_chevronDown, size: size, color: color, strokeWidth: strokeWidth);

  /// 列表行的进入提示。24 点画布中的箭头实际高度约为画布的一半。
  static Widget disclosure(Color color) =>
      chevronRight(size: 22, color: color, strokeWidth: 2.3);

  static Widget chevronRight(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_chevronRight, size: size, color: color, strokeWidth: strokeWidth);

  static Widget chevronUp(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_chevronUp, size: size, color: color, strokeWidth: strokeWidth);

  static Widget calendar(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_calendar, size: size, color: color, strokeWidth: strokeWidth);

  static Widget play(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_play, size: size, color: color, strokeWidth: strokeWidth);

  static Widget stop(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_stop, size: size, color: color, strokeWidth: strokeWidth);

  static Widget star(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_star, size: size, color: color, strokeWidth: strokeWidth);

  static Widget filledStar(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(
        _starFilled,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
      );

  static Widget wave(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_wave, size: size, color: color, strokeWidth: strokeWidth);

  static Widget bed(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_bed, size: size, color: color, strokeWidth: strokeWidth);

  static Widget sun(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_sun, size: size, color: color, strokeWidth: strokeWidth);

  static Widget snore(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_snore, size: size, color: color, strokeWidth: strokeWidth);

  static Widget bubble(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_bubble, size: size, color: color, strokeWidth: strokeWidth);

  static Widget sparkle(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_sparkle, size: size, color: color, strokeWidth: strokeWidth);

  static Widget clock(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_clock, size: size, color: color, strokeWidth: strokeWidth);

  static Widget check(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_check, size: size, color: color, strokeWidth: strokeWidth);

  static Widget about(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_about, size: size, color: color, strokeWidth: strokeWidth);

  static Widget sleep(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_sleep, size: size, color: color, strokeWidth: strokeWidth);

  static Widget volume(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_volume, size: size, color: color, strokeWidth: strokeWidth);

  static Widget timer(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_timer, size: size, color: color, strokeWidth: strokeWidth);

  static Widget ai(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_ai, size: size, color: color, strokeWidth: strokeWidth);

  static Widget forest(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_forest, size: size, color: color, strokeWidth: strokeWidth);

  static Widget fire(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_fire, size: size, color: color, strokeWidth: strokeWidth);

  static Widget ocean(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_ocean, size: size, color: color, strokeWidth: strokeWidth);

  static Widget rain(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_rain, size: size, color: color, strokeWidth: strokeWidth);

  static Widget fan(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_fan, size: size, color: color, strokeWidth: strokeWidth);

  static Widget stream(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_stream, size: size, color: color, strokeWidth: strokeWidth);

  static Widget wind(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_wind, size: size, color: color, strokeWidth: strokeWidth);

  static Widget trash(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_trash, size: size, color: color, strokeWidth: strokeWidth);

  static Widget holdEnd(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_holdEnd, size: size, color: color, strokeWidth: strokeWidth);

  static Widget soundOff(
          {double size = 24, Color? color, double strokeWidth = 1.6}) =>
      glyph(_soundOff, size: size, color: color, strokeWidth: strokeWidth);

  /// 导航统一使用线框，选中时加粗。
  static Widget tabGlyph(
    String id, {
    required bool active,
    double size = 21,
    Color? color,
  }) {
    return glyph(
      _tabBody(id),
      size: size,
      color: color,
      strokeWidth: active ? 2.15 : 1.8,
    );
  }

  static String _tabBody(String id) => switch (id) {
        'log' => _calendar,
        'stats' => _tabStats,
        'settings' => _gear,
        _ => _home,
      };

  /// iOS 原生导航的矢量模板与 Flutter 共用路径，颜色由 UIKit 提供。
  static Map<String, String> nativeNavigationSvgs() {
    const ink = Color(0xFF000000);
    return {
      'back': svgFor(_chevronLeft, color: ink, strokeWidth: 2.25),
      for (final tab in ['home', 'log', 'stats', 'settings']) ...{
        tab: svgFor(_tabBody(tab), color: ink, strokeWidth: 1.8),
        '$tab-selected': svgFor(_tabBody(tab), color: ink, strokeWidth: 2.15),
      },
    };
  }
}
