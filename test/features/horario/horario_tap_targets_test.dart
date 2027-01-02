import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:todos_app/features/horario/data/schedule_blocks_repository.dart';
import 'package:todos_app/features/horario/data/schedule_groups_repository.dart';
import 'package:todos_app/features/horario/presentation/horario_screen.dart';
import 'package:todos_app/features/horario/presentation/widgets/horario_tap_target.dart';
import 'package:todos_app/features/settings/data/settings_repository.dart';
import 'package:todos_app/global/themes/theme.dart';

Size _sizeOf(WidgetTester tester, Finder finder) {
  expect(finder, findsWidgets, reason: finder.toString());
  return tester.getSize(finder.first);
}

void _expectMinTap(Size size, {required String label}) {
  expect(
    size.width,
    greaterThanOrEqualTo(HorarioTapTarget.min),
    reason: '$label width=${size.width}',
  );
  expect(
    size.height,
    greaterThanOrEqualTo(HorarioTapTarget.min),
    reason: '$label height=${size.height}',
  );
}

void main() {
  late Directory tempDir;
  late ScheduleGroupsRepository groups;
  late ScheduleBlocksRepository blocks;
  late SettingsRepository settings;

  Future<void> pumpHorario(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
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
    await tester.pump(const Duration(milliseconds: 50));
  }

  setUp(() async {
    try {
      await Hive.close();
    } catch (_) {}
    tempDir = await Directory.systemTemp.createTemp('horario_tap_');
    Hive.init(tempDir.path);
    final stamp = DateTime.now().microsecondsSinceEpoch.toString();
    groups = ScheduleGroupsRepository.instance;
    blocks = ScheduleBlocksRepository.instance;
    settings = SettingsRepository.instance;
    await groups.initWithBox(await Hive.openBox<Map>('g_$stamp'));
    await blocks.initWithBox(await Hive.openBox<Map>('b_$stamp'));
    await settings.initWithBox(await Hive.openBox('s_$stamp'));

    final today = DateTime.now().weekday;
    await blocks.create(
      title: 'Química',
      groupId: groups.getAll().first.id,
      daysOfWeek: [today],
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

  for (final entry in {
    'desktop': const Size(1280, 800),
    'mobile': const Size(390, 844),
  }.entries) {
    testWidgets('tap targets ≥44 en ${entry.key}', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await pumpHorario(tester, entry.value);

      final backBtn = find.ancestor(
        of: find.byIcon(Icons.arrow_back),
        matching: find.byType(IconButton),
      );
      _expectMinTap(_sizeOf(tester, backBtn), label: 'Back');
      _expectMinTap(
        _sizeOf(tester, find.widgetWithText(TextButton, 'Editar horario')),
        label: 'Editar horario',
      );

      if (entry.key == 'mobile') {
        _expectMinTap(
          _sizeOf(tester, find.byType(ChoiceChip).first),
          label: 'ChoiceChip día',
        );
      }

      await tester.tap(find.text('Editar horario'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      _expectMinTap(
        _sizeOf(tester, find.widgetWithText(TextButton, 'Listo')),
        label: 'Listo',
      );
      _expectMinTap(
        _sizeOf(tester, find.widgetWithText(TextButton, 'Grupo')),
        label: '+ Grupo',
      );
      _expectMinTap(
        _sizeOf(tester, find.byTooltip('Editar')),
        label: 'Editar grupo',
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      _expectMinTap(
        _sizeOf(tester, find.byType(FilterChip).first),
        label: 'FilterChip día',
      );
      final inicioBtn = find.ancestor(
        of: find.textContaining('Inicio'),
        matching: find.byType(OutlinedButton),
      );
      _expectMinTap(_sizeOf(tester, inicioBtn), label: 'Inicio');
      final finBtn = find.ancestor(
        of: find.textContaining('Fin'),
        matching: find.byType(OutlinedButton),
      );
      _expectMinTap(_sizeOf(tester, finBtn), label: 'Fin');
      _expectMinTap(
        _sizeOf(tester, find.widgetWithText(FilledButton, 'Guardar')),
        label: 'Guardar',
      );

      // Close editor sheet.
      Navigator.of(tester.element(find.text('Guardar'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Listo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.text('Química').first);
      await tester.pumpAndSettle();

      final vincular = find.ancestor(
        of: find.text('Vincular nota o tarea'),
        matching: find.byType(OutlinedButton),
      );
      _expectMinTap(_sizeOf(tester, vincular), label: 'Vincular nota o tarea');
    });
  }
}
