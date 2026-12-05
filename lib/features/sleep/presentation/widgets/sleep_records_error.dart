import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_basics.dart';
import '../../data/sleep_repository.dart';

class SleepRecordsError extends ConsumerWidget {
  const SleepRecordsError({
    super.key,
    required this.icon,
    this.title = '无法读取记录',
  });

  final Widget icon;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) => EmptyState(
        icon: icon,
        title: title,
        body: '暂时无法读取本机睡眠记录，请重试。',
        actionLabel: '重新读取',
        onAction: () => ref.invalidate(sleepEntriesProvider),
      );
}
