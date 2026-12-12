import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_basics.dart';

/// 统一的磨砂玻璃面板，并保留表单所需的 Material 祖先。
class QuietSurface extends StatelessWidget {
  const QuietSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.margin,
    this.tint,
    this.borderColor,
    this.borderWidth = NativeLayout.rim,
    this.blur = NativeLayout.blur,
    this.shadow,
    this.clipBehavior = Clip.antiAlias,
    this.onTap,
    this.semanticLabel,
    this.expandWidth = true,
    this.animateChanges = false,
  });

  final Widget child;
  final BorderRadiusGeometry? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// 覆盖填充色；用于带强调色的实体面板。
  final Color? tint;
  final Color? borderColor;

  final double borderWidth;
  final double blur;
  final List<BoxShadow>? shadow;
  final Clip clipBehavior;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// 铺满可用宽度而不是贴合内容。
  ///
  /// 默认开着，理由与 [GlassSurface.expandWidth] 相同：一列里的卡片是个块级元素。
  final bool expandWidth;

  /// 填充 / 描边变了要不要补一帧过渡。
  ///
  /// 默认关掉：大多数卡片的外观不随交互变化。**选中态要开**——四宫格事件卡
  /// 那种「点一下整张换底换边」如果瞬变，看起来像换了一张卡而不是按了一下。
  final bool animateChanges;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final radius = borderRadius ?? BorderRadius.circular(AppRadii.card);

    // 阴影画在裁剪**之外**：声明在同一个被 `ClipRRect` 裁掉的盒子上时，
    // `boxShadow` 会被静默丢掉（`glass_surface.dart` 里记过同一条）。
    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadow ?? tokens.quietShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        // 需要过渡时用 `AnimatedContainer`；不需要时它的 duration 是零，
        // 等价于原来的 `Container`，不会多挂一个不动的 ticker。
        child: BackdropFilter(
            enabled: blur > 0 && !MediaQuery.highContrastOf(context),
            filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: AnimatedContainer(
              duration: animateChanges ? AppDurations.control : Duration.zero,
              curve: AppMotion.standardCurve,
              decoration: BoxDecoration(
                color: tint ??
                    (MediaQuery.highContrastOf(context)
                        ? tokens.bgCardSolid
                        : tokens.quietFill),
                borderRadius: radius,
              ),
              // 描边走 `foregroundDecoration`，与 `GlassSurface` 同一个理由：
              // 画在下层会被内容压住，卡片上下缘看起来像被啃掉一截。
              foregroundDecoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: borderColor ?? tokens.cardEdge,
                  width: borderWidth,
                ),
              ),
              // 文本域与墨水效果要求一个 `Material` 祖先；给一个透明的即可，
              // 于是任何 QuietSurface 都能直接装输入框。
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: padding ?? EdgeInsets.zero,
                  child: child,
                ),
              ),
            )),
      ),
    );

    if (onTap != null) {
      surface = Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        feedbackRadius: radius.resolve(Directionality.of(context)),
        child: surface,
      );
    } else if (semanticLabel != null) {
      surface =
          Semantics(label: semanticLabel, container: true, child: surface);
    }

    if (expandWidth) {
      surface = SizedBox(width: double.infinity, child: surface);
    }

    return margin == null ? surface : Padding(padding: margin!, child: surface);
  }
}

/// 组内可点选的列表行共用短分隔线，避免和卡片外缘连成格子。
class InsetListDivider extends StatelessWidget {
  const InsetListDivider({super.key});

  @override
  Widget build(BuildContext context) => Divider(
        height: 1,
        thickness: 0.5,
        indent: 60,
        color: AppTokens.of(context).border,
      );
}
