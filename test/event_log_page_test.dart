import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/app_toast.dart';
import 'package:night_sleep/core/telemetry/event_log.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/widgets/ios_controls.dart';
import 'package:night_sleep/features/settings/data/export_storage.dart';
import 'package:night_sleep/features/settings/domain/sleep_export.dart';
import 'package:night_sleep/features/settings/presentation/event_log_page.dart';

/// 运行日志页的 widget 测试。
///
/// 埋点与导出通道都换成假实现：这里只断言页面把**正确的条数与内容**交给
/// 导出通道、把「没有」如实说成「没有」，不进平台文件保存。
class _FakeEventLog implements EventLog {
  _FakeEventLog([List<EventLogEntry>? initial]) : entries = [...?initial];

  final List<EventLogEntry> entries;
  final tracked = <String>[];
  int clears = 0;

  @override
  void track(String event, [Map<String, Object?> data = const {}]) {
    tracked.add(event);
  }

  @override
  Future<List<EventLogEntry>> readAll() async => List.of(entries);

  @override
  Future<String> exportContent() async => jsonEncode({
        'count': entries.length,
        'entries': [for (final entry in entries) entry.toJson()],
      });

  @override
  Future<void> clear() async {
    clears++;
    entries.clear();
  }
}

class _FakeStorage implements ExportStorage {
  ExportSaveResult result = const ExportSaveResult(savedCount: 1, fileCount: 1);
  List<ExportFile>? received;

  @override
  Future<ExportSaveResult> save(List<ExportFile> files) async {
    received = files;
    return ExportSaveResult(
      savedCount: result.savedCount,
      fileCount: files.length,
      failed: result.failed,
    );
  }

  @override
  Future<ExportLocation> location() async => const ExportLocation(
        label: '下载/夜深',
        custom: false,
        canChoose: true,
      );

  @override
  Future<ExportLocation?> chooseLocation() async => null;

  @override
  Future<ExportLocation> resetLocation() async => const ExportLocation(
        label: '下载/夜深',
        custom: false,
        canChoose: true,
      );

  @override
  Future<String?> latestBackupPath() async => null;
}

void main() {
  EventLogEntry entry(String event, [Map<String, Object?> data = const {}]) =>
      EventLogEntry(
        time: DateTime.utc(2026, 10, 25, 8),
        event: event,
        data: data,
      );

  /// 二级页由路由器推入：页面自己带 Scaffold（`Subpage`），这里补的
  /// MaterialApp 只提供主题与 Material 祖先，不额外包 Scaffold。
  Future<void> pumpRoute(
    WidgetTester tester, {
    required _FakeEventLog log,
    required _FakeStorage storage,
    Size size = const Size(390, 844),
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          eventLogProvider.overrideWithValue(log),
          exportStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: brightness == Brightness.dark
              ? AppTheme.dark()
              : AppTheme.light(),
          builder: (_, child) => ToastOverlay(child: child!),
          home: const EventLogPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (name, size, brightness) in [
    ('手机浅色', const Size(390, 844), Brightness.light),
    ('宽屏深色', const Size(1024, 768), Brightness.dark),
  ]) {
    testWidgets('$name：有记录时显示条数与操作入口', (tester) async {
      await pumpRoute(
        tester,
        log: _FakeEventLog([
          entry('app_start'),
          entry('tab_select', {'to': 'stats'}),
        ]),
        storage: _FakeStorage(),
        size: size,
        brightness: brightness,
      );

      expect(find.text('当前有 2 条记录'), findsOneWidget);
      expect(find.text('导出日志数据').hitTestable(), findsOneWidget);
      expect(find.text('清空日志').hitTestable(), findsOneWidget);
      expect(find.text('app_start'), findsNothing);
      expect(find.text('tab_select'), findsNothing);
      expect(find.text('to=stats'), findsNothing);
    });
  }

  testWidgets('导出完整记录后显示自动消失的 Toast', (tester) async {
    final storage = _FakeStorage();
    final record = entry('tab_select', {'to': 'stats'});
    await pumpRoute(
      tester,
      log: _FakeEventLog([record]),
      storage: storage,
    );

    final exportAction = find.text('导出日志数据');
    final actionPosition = tester.getTopLeft(exportAction);
    await tester.tap(exportAction);
    await tester.pumpAndSettle();

    final files = storage.received;
    expect(files, hasLength(1));
    expect(files!.single.fileName, startsWith('night_sleep_events_'));
    expect(files.single.mimeType, 'application/json');
    final content = jsonDecode(files.single.content) as Map<String, Object?>;
    expect(content['count'], 1);
    expect(content['entries'], [record.toJson()]);
    final toast = find.text('已导出 1 条记录。');
    expect(
      find.descendant(of: find.byType(ToastOverlay), matching: toast),
      findsOneWidget,
    );
    expect(tester.getTopLeft(exportAction), actionPosition);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(toast, findsNothing);
  });

  testWidgets('确认清空后刷新记录条数并显示成功提示', (tester) async {
    final log = _FakeEventLog([entry('app_start')]);
    await pumpRoute(tester, log: log, storage: _FakeStorage());

    await tester.tap(find.text('清空日志'));
    await tester.pumpAndSettle();
    expect(log.clears, 0);
    await tester.tap(find.text('清空'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(log.clears, 1);
    expect(log.tracked, ['event_log_clear']);
    expect(find.text('运行日志已清空。'), findsOneWidget);
    expect(find.text('当前没有记录'), findsOneWidget);
  });

  testWidgets('没有记录时导出不出空文件、清空禁用', (tester) async {
    final log = _FakeEventLog();
    final storage = _FakeStorage();
    await pumpRoute(tester, log: log, storage: storage);

    await tester.tap(find.text('导出日志数据'));
    await tester.pumpAndSettle();

    expect(storage.received, isNull);
    expect(find.text('还没有可导出的记录。'), findsOneWidget);

    final clearFinder = find.text('清空日志');
    expect(clearFinder, findsOneWidget);
    final item = tester.widget<IosListItem>(
      find.ancestor(of: clearFinder, matching: find.byType(IosListItem)),
    );
    expect(item.onTap, isNull);
  });
}
