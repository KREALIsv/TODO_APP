import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:todos_app/features/horario/data/schedule_blocks_repository.dart';
import 'package:todos_app/features/horario/data/schedule_groups_repository.dart';
import 'package:todos_app/features/horario/presentation/horario_screen.dart';
import 'package:todos_app/features/horario/presentation/widgets/schedule_block_chip.dart';
import 'package:todos_app/features/horario/presentation/widgets/schedule_day_column.dart';
import 'package:todos_app/features/horario/presentation/widgets/schedule_now_line.dart';
import 'package:todos_app/features/settings/data/settings_repository.dart';
import 'package:todos_app/global/themes/theme.dart';

void main() {
  late Directory tempDir;
  late ScheduleGroupsRepository groups;
  late ScheduleBlocksRepository blocks;
  late SettingsRepository settings;

  setUp(() async {
    try {
      await Hive.close();
    } catch (_) {}
    tempDir = await Directory.systemTemp.createTemp('horario_now_');
    Hive.init(tempDir.path);
    final stamp = DateTime.now().microsecondsSinceEpoch.toString();
    groups = ScheduleGroupsRepository.instance;
    blocks = ScheduleBlocksRepository.instance;
    settings = SettingsRepository.instance;
    await groups.initWithBox(await Hive.openBox<Map>('g_$stamp'));
    await blocks.initWithBox(await Hive.openBox<Map>('b_$stamp'));
    await settings.initWithBox(await Hive.openBox('s_$stamp'));

    final today = DateTime.now().weekday;
    final now = DateTime.now();
    final start = now.hour * 60 + now.minute - 30;
    final cursos = groups.getById('default-cursos')!;
    final trabajo = groups.getById('default-trabajo')!;
    await blocks.create(
      title: 'Taller de arte',
      groupId: cursos.id,
      daysOfWeek: [today],
      startMinute: start.clamp(0, 22 * 60),
      endMinute: (start + 120).clamp(60, 23 * 60),
    );
    await blocks.create(
      title: 'Estudio',
      groupId: trabajo.id,
      daysOfWeek: [today],
      startMinute: (start + 60).clamp(0, 22 * 60),
      endMinute: (start + 180).clamp(60, 23 * 60),
    );
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('etiqueta de ahora vive en gutter y no tapa chips', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.lightTheme,
        home: HorarioScreen(
          blocksRepository: blocks,
          groupsRepository: groups,
          settings: settings,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.byKey(const ValueKey('schedule-now-remaining')), findsOneWidget);
    expect(find.byType(ScheduleNowRemainingBadge), findsOneWidget);

    // Badge is under the time gutter, not painted over day-column chips.
    final badgeCenter =
        tester.getCenter(find.byKey(const ValueKey('schedule-now-remaining')));
    final gutter = tester.getRect(find.byType(ScheduleTimeGutter).first);
    expect(gutter.contains(badgeCenter), isTrue);

    final chipRects = find
        .byType(ScheduleBlockChip)
        .evaluate()
        .map((e) => tester.getRect(find.byWidget(e.widget)))
        .toList();
    final badgeRect =
        tester.getRect(find.byKey(const ValueKey('schedule-now-remaining')));
    for (final chip in chipRects) {
      expect(
        chip.overlaps(badgeRect),
        isFalse,
        reason: 'badge $badgeRect overlaps chip $chip',
      );
    }

    // Line still present across today column(s).
    expect(find.byType(ScheduleNowLine), findsWidgets);
  });
}
