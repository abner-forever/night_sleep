import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_toast.dart';
import '../../../core/telemetry/event_log.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/app_loading_indicator.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ios_controls.dart';
import '../../../core/widgets/subpage.dart';
import '../data/export_storage.dart';
import '../domain/sleep_export.dart';

/// 运行日志 — 显示本地埋点条数，提供导出与清空操作。
class EventLogPage extends ConsumerStatefulWidget {
  const EventLogPage({super.key});

  @override
  ConsumerState<EventLogPage> createState() => _EventLogPageState();
}

class _EventLogPageState extends ConsumerState<EventLogPage> {
  late Future<List<EventLogEntry>> _entries;

  /// 导出/清空进行中，挡住重复点击。
  bool _busy = false;

  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _entries = ref.read(eventLogProvider).readAll();
  }

  Future<void> _export() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });
    try {
      final log = ref.read(eventLogProvider);
      final entries = await log.readAll();
      if (!mounted) return;
      // 没有的东西就导不出来：空记录时如实说，不生成一个空 JSON。
      if (entries.isEmpty) {
        setState(() => _success = '还没有可导出的记录。');
        return;
      }
      final content = await log.exportContent();
      if (!mounted) return;
      final stamped = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final result = await ref.read(exportStorageProvider).save([
        ExportFile(
          fileName: 'night_sleep_events_$stamped.json',
          content: content,
          mimeType: 'application/json',
        ),
      ]);
      if (!mounted) return;
      if (result.failed || result.savedCount == 0) {
        setState(() => _error = '导出失败，请稍后再试。');
        return;
      }
      log.track('event_log_export', {'count': entries.length});
      ref
          .read(toastProvider.notifier)
          .show('已导出 ${entries.length} 条记录。', type: ToastType.success);
    } on Object {
      if (!mounted) return;
      setState(() => _error = '导出失败，请稍后再试。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    if (_busy) return;
    // 删除不可撤销，与另外几处删除一样过二次确认。
    final confirmed = await showConfirmDialog(
      context,
      title: '清空运行日志？',
      message: '全部埋点记录会被永久删除，删除后无法恢复。睡眠记录与录音不受影响。',
      confirmLabel: '清空',
      destructive: true,
    );
    if (confirmed != true || !mounted || _busy) return;

    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });
    final log = ref.read(eventLogProvider);
    try {
      await log.clear();
      log.track('event_log_clear');
      if (!mounted) return;
      setState(() => _success = '运行日志已清空。');
    } on Object {
      if (!mounted) return;
      setState(() => _error = '清空失败，请稍后再试。');
    } finally {
      if (mounted) {
        final entries = log.readAll();
        setState(() {
          _busy = false;
          _entries = entries;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Subpage(
      title: '运行日志',
      children: [
        FutureBuilder<List<EventLogEntry>>(
          future: _entries,
          builder: (context, snapshot) {
            final entries = snapshot.data;
            if (entries == null) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: AppLoadingIndicator(size: 16)),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _IntroCard(count: entries.length, tokens: tokens),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                        fontSize: 12, height: 1.5, color: tokens.danger),
                  ),
                ],
                if (_success != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _success!,
                    style: TextStyle(
                        fontSize: 12, height: 1.5, color: tokens.accent),
                  ),
                ],
                const SizedBox(height: 18),
                IosListGroup(
                  children: [
                    IosListItem(
                      onTap: _busy ? null : _export,
                      child: _ActionRow(
                        label: '导出日志数据',
                        muted: entries.isEmpty,
                        tokens: tokens,
                      ),
                    ),
                    IosListItem(
                      onTap: _busy || entries.isEmpty ? null : _clear,
                      child: _ActionRow(
                        label: '清空日志',
                        danger: entries.isNotEmpty,
                        muted: entries.isEmpty,
                        tokens: tokens,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.count, required this.tokens});

  final int count;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.card),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListIconBadge(
                background: tokens.accentSoft,
                size: 40,
                child: AppIcons.clock(
                    size: 20, color: tokens.accent, strokeWidth: 1.8),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '埋点记录',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      count == 0 ? '当前没有记录' : '当前有 $count 条记录',
                      style: TextStyle(fontSize: 12, color: tokens.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '这里记录应用内的关键操作（启动、切页、开始与结束睡眠等），'
            '用来排查问题。记录只保存在这台设备上，不上传任何服务器，'
            '最多保留 500 条，超出的会自动丢弃最旧的。',
            style: TextStyle(
              fontSize: 12,
              height: 1.55,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.tokens,
    this.danger = false,
    this.muted = false,
  });

  final String label;
  final AppTokens tokens;
  final bool danger;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? tokens.danger
        : muted
            ? tokens.textMuted
            : tokens.textPrimary;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
        AppIcons.chevronRight(
          size: 15,
          color: tokens.textMuted,
          strokeWidth: 2,
        ),
      ],
    );
  }
}
