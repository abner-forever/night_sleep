import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import '../core/widgets/app_icons.dart';
import '../core/widgets/app_sheet.dart' show openSheetCount;

import 'app_shell.dart' show tabBarReserve;

enum ToastType { info, success, warning, error }

@immutable
class ToastMessage {
  const ToastMessage(this.message, this.type);

  final String message;
  final ToastType type;
}

/// 应用当前显示的短消息。每次调用 [ToastController.show] 都会重新计时。
final toastProvider =
    NotifierProvider<ToastController, ToastMessage?>(ToastController.new);

class ToastController extends Notifier<ToastMessage?> {
  @override
  ToastMessage? build() => null;

  void show(String message, {ToastType type = ToastType.info}) {
    state = ToastMessage(message, type);
  }

  void clear() => state = null;
}

/// 位于路由和弹层上方的非阻塞反馈层。
class ToastOverlay extends ConsumerStatefulWidget {
  const ToastOverlay({required this.child, this.router, super.key});

  final Widget child;
  final GoRouter? router;

  @override
  ConsumerState<ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends ConsumerState<ToastOverlay> {
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    ref.listenManual(toastProvider, (_, toast) {
      _dismissTimer?.cancel();
      if (toast == null) return;
      final duration = switch (toast.type) {
        ToastType.info ||
        ToastType.success =>
          const Duration(milliseconds: 3600),
        ToastType.warning || ToastType.error => const Duration(seconds: 5),
      };
      _dismissTimer = Timer(duration, ref.read(toastProvider.notifier).clear);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toast = ref.watch(toastProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (toast != null)
          Positioned.fill(
            child: IgnorePointer(
              child: ListenableBuilder(
                listenable: Listenable.merge(
                    [widget.router?.routerDelegate, openSheetCount]),
                builder: (context, card) {
                  final hasBottomBar = widget.router?.routerDelegate
                              .currentConfiguration.last.matchedLocation ==
                          '/' &&
                      openSheetCount.value == 0 &&
                      MediaQuery.sizeOf(context).width < kWideLayoutBreakpoint;
                  final bottom = math.max(
                    MediaQuery.viewInsetsOf(context).bottom + 12,
                    hasBottomBar
                        ? tabBarReserve(context)
                        : MediaQuery.paddingOf(context).bottom + 16,
                  );
                  return SafeArea(
                      minimum: EdgeInsets.fromLTRB(16, 16, 16, bottom),
                      child: card!);
                },
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: TweenAnimationBuilder<double>(
                    key: ObjectKey(toast),
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : AppDurations.control,
                    curve: AppMotion.standardCurve,
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 6 * (1 - value)),
                        child: child,
                      ),
                    ),
                    child: _ToastCard(toast: toast),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({required this.toast});

  final ToastMessage toast;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final (label, color, icon) = switch (toast.type) {
      ToastType.info => (
          '提示',
          tokens.accentBlue,
          AppIcons.about(size: 20, color: tokens.accentBlue),
        ),
      ToastType.success => (
          '成功',
          tokens.good,
          AppIcons.check(size: 20, color: tokens.good),
        ),
      ToastType.warning => (
          '警告',
          tokens.warn,
          Icon(Icons.warning_amber_rounded, size: 20, color: tokens.warn),
        ),
      ToastType.error => (
          '错误',
          tokens.danger,
          Icon(Icons.error_outline_rounded, size: 20, color: tokens.danger),
        ),
    };

    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label: '$label，${toast.message}',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Material(
          color: tokens.bgRaised,
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.4),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.panel),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: icon),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    toast.message,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
