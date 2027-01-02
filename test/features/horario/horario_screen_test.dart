import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:todos_app/features/horario/data/schedule_blocks_repository.dart';
import 'package:todos_app/features/horario/data/schedule_groups_repository.dart';
import 'package:todos_app/features/horario/presentation/horario_screen.dart';
import 'package:todos_app/features/settings/data/settings_repository.dart';

void main() {
  late Directory tempDir;
  late ScheduleGroupsRepository groups;
  late ScheduleBlocksRepository blocks;
  late SettingsRepository settings;

  setUp(() async {
    try {
      await Hive.close();
    } catch (_) {}
    tempDir = await Directory.systemTemp.createTemp('horario_ui_test_');
    Hive.init(tempDir.path);
    final stamp = DateTime.now().microsecondsSinceEpoch.toString();
    groups = ScheduleGroupsRepository.instance;
    blocks = ScheduleBlocksRepository.instance;
    settings = SettingsRepository.instance;
    await groups.initWithBox(
      await Hive.openBox<Map>('groups_$stamp'),
    );
    await blocks.initWithBox(
      await Hive.openBox<Map>('blocks_$stamp'),
    );
    await settings.initWithBox(
      await Hive.openBox('settings_$stamp'),
    );

    final group = groups.getAll().first;
    // Include today so compact (day) view always shows the seeded block.
    final today = DateTime.now().weekday;
    await blocks.create(
      title: 'Química',
      groupId: group.id,
      daysOfWeek: {
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
        today,
      }.toList(),
      startMinute: 9 * 60,
      endMinute: 10 * 60,
    );
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('consulta muestra Horario y bloque; edición cambia el modo',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: HorarioScreen(
          blocksRepository: blocks,
          groupsRepository: groups,
          settings: settings,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Horario'), findsWidgets);
    expect(find.text('Editar horario'), findsOneWidget);
    expect(find.text('Química'), findsWidgets);

    await tester.tap(find.text('Editar horario'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Listo'), findsOneWidget);
    expect(find.text('Grupos'), findsOneWidget);
    expect(find.text('Bloque'), findsOneWidget);

    await tester.tap(find.text('Listo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Editar horario'), findsOneWidget);
  });

  testWidgets('estado vacío indica crear desde Editar horario', (tester) async {
    await tester.runAsync(blocks.resetAll);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: HorarioScreen(
          blocksRepository: blocks,
          groupsRepository: groups,
          settings: settings,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('Editar horario'),
      findsWidgets,
    );
    expect(
      find.textContaining('Todavía no hay bloques'),
      findsOneWidget,
    );
  });

  testWidgets('semana desktop no desborda a 1280', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: HorarioScreen(
          blocksRepository: blocks,
          groupsRepository: groups,
          settings: settings,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Química'), findsWidgets);
    expect(find.text('Horario'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
