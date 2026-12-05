import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'app_icons.dart';
import 'ios_glass_view.dart';
import 'liquid_glass.dart';

/// 行内或表单里的玻璃下拉，菜单挂在根 Overlay 上以避开列表裁剪。
class AppMenuField extends StatefulWidget {
  const AppMenuField({
    super.key,
    required this.value,
    required this.options,
    required this.selected,
    required this.onPick,
    this.label,
    this.enabled = true,
    this.expand = true,
    this.minWidth = 0,
  });

  final String? label;
  final String value;
  final List<String> options;
  final String? selected;
  final ValueChanged<int> onPick;
  final bool enabled;
  final bool expand;
  final double minWidth;

  @override
  State<AppMenuField> createState() => _AppMenuFieldState();
}

class _AppMenuFieldState extends State<AppMenuField> {
  static const _radius = BorderRadius.all(Radius.circular(AppRadii.panel));
  static const _surfacePadding = 5.0;
  static const _optionPadding = 9.0;
  static const _checkSize = 15.0;
  static const _checkGap = 6.0;
  static const _minMenuWidth = 112.0;
  static const _maxFormMenuWidth = 234.0;
  static const _maxInlineMenuWidth = 170.0;
  static const _menuScreenInset = 18.0;

  final _focusNode = FocusNode();
  final _triggerKey = GlobalKey();
  bool _open = false;
  double _triggerWidth = 0;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final enabled = widget.enabled && widget.options.isNotEmpty;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasNativeGlass = IosGlassScope.of(context);
    final (menuWidth, horizontalPadding) = _menuGeometry(context);
    final field = MenuAnchor(
      childFocusNode: _focusNode,
      useRootOverlay: true,
      consumeOutsideTap: true,
      animated: !reduceMotion,
      onOpen: () {
        final width =
            _triggerKey.currentContext?.size?.width ?? widget.minWidth;
        setState(() {
          _open = true;
          _triggerWidth = width;
        });
      },
      onClose: () => setState(() => _open = false),
      alignmentOffset: Offset(widget.expand ? 0 : -menuWidth, 6),
      reservedPadding: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.none,
      style: MenuStyle(
        alignment: widget.expand
            ? AlignmentDirectional.bottomStart
            : AlignmentDirectional.bottomEnd,
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      builder: (context, controller, _) => LiquidGlass(
        key: _triggerKey,
        expandWidth: widget.expand,
        blur: enabled && !hasNativeGlass ? 10 : 0,
        rimOpacity: 0.55,
        shadow: const [],
        borderRadius: _radius,
        tint:
            enabled ? tokens.bgRaised.withValues(alpha: 0.92) : tokens.bgInput,
        child: Pressable(
          focusNode: _focusNode,
          semanticLabel: widget.value,
          feedbackRadius: _radius,
          onTap: enabled
              ? () {
                  if (controller.isOpen) {
                    controller.close();
                  } else {
                    controller.open();
                  }
                }
              : null,
          child: ExcludeSemantics(
            child: DefaultTextStyle.merge(
              style: TextStyle(
                  color: enabled ? tokens.textPrimary : tokens.textMuted),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    minWidth: widget.minWidth,
                    minHeight: appButtonTarget(context)),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: _trigger(context, tokens),
                ),
              ),
            ),
          ),
        ),
      ),
      menuChildren: [
        LiquidGlass(
          expandWidth: false,
          blur: hasNativeGlass ? 0 : 18,
          tint: tokens.sheetBg.withValues(alpha: hasNativeGlass ? 0.97 : 0.88),
          borderRadius: _radius,
          rimOpacity: 0.75,
          padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding, vertical: _surfacePadding),
          child: SizedBox(
            width: menuWidth - 2 * horizontalPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < widget.options.length; i++)
                  _option(tokens, i),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label!,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        field,
      ],
    );
  }

  (double, double) _menuGeometry(BuildContext context) {
    final media = MediaQuery.of(context);
    final availableWidth = math.max(
      0.0,
      media.size.width - media.padding.horizontal - media.viewInsets.horizontal,
    );
    if (widget.expand && _triggerWidth > 0) {
      final width = math.min(_triggerWidth, availableWidth);
      return (width, math.min(_surfacePadding, width / 2));
    }
    final contentLimit =
        widget.expand ? _maxFormMenuWidth : _maxInlineMenuWidth;
    final triggerMinimum = _triggerWidth + 2 * _surfacePadding;
    // 内容宽度上限让位于锚点，只有可用窗口宽度是硬限制。
    final maxWidth = math.min(
        availableWidth,
        math.max(triggerMinimum,
            math.min(contentLimit, availableWidth - 2 * _menuScreenInset)));
    final horizontalPadding = math.min(
      _surfacePadding,
      math.max(0.0, (maxWidth - _triggerWidth) / 2),
    );
    final minWidth =
        math.min(math.max(_minMenuWidth, triggerMinimum), maxWidth);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    );
    final labelStyle = Theme.of(context).textTheme.labelLarge;
    // 所有选项按选中时的字重测量，切换选中项不会改变弹层宽度。
    final measurementStyle =
        labelStyle?.merge(_optionTextStyle(true)) ?? _optionTextStyle(true);
    var width = minWidth;
    for (final option in widget.options) {
      painter.text = TextSpan(text: option, style: measurementStyle);
      painter.layout();
      final optionWidth = painter.width.ceilToDouble() +
          2 * (horizontalPadding + _optionPadding) +
          _checkSize +
          _checkGap;
      width = math.max(width, optionWidth);
      if (width >= maxWidth) break;
    }
    painter.dispose();
    return (math.min(width, maxWidth), horizontalPadding);
  }

  TextStyle _optionTextStyle(bool selected) => TextStyle(
        fontSize: 14,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      );

  Widget _trigger(BuildContext context, AppTokens tokens) {
    final label = Text(
      widget.value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: widget.expand ? 14 : 13,
        fontWeight: FontWeight.w600,
      ),
    );
    final minWidth = math.max(0.0, widget.minWidth - 24);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minWidth,
        maxWidth: widget.expand
            ? double.infinity
            : math.max(minWidth, MediaQuery.sizeOf(context).width * 0.45),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Flexible(child: label),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: AnimatedRotation(
              turns: _open ? 0.5 : 0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppDurations.control,
              curve: AppMotion.standardCurve,
              child:
                  AppIcons.chevronDown(size: 16, color: tokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _option(AppTokens tokens, int index) {
    final option = widget.options[index];
    final selected = option == widget.selected;
    return Semantics(
      selected: selected,
      child: MenuItemButton(
        onPressed: () => widget.onPick(index),
        style: MenuItemButton.styleFrom(
          minimumSize: Size(0, appButtonTarget(context)),
          padding: const EdgeInsets.symmetric(
            horizontal: _optionPadding,
            vertical: 8,
          ),
          foregroundColor: selected ? tokens.accent : tokens.textPrimary,
          backgroundColor: selected ? tokens.accentSoft : null,
          shape: const RoundedRectangleBorder(borderRadius: _radius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _optionTextStyle(selected),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: _checkGap),
              AppIcons.check(
                size: _checkSize,
                color: tokens.accent,
                strokeWidth: 2.1,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
