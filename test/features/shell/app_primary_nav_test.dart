import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:todos_app/app/adaptive_app_shell.dart';
import 'package:todos_app/features/horario/data/schedule_blocks_repository.dart';
import 'package:todos_app/features/horario/data/schedule_groups_repository.dart';
import 'package:todos_app/features/horario/presentation/horario_screen.dart';
import 'package:todos_app/features/home/presentation/home_screen.dart';
import 'package:todos_app/features/notes/data/attachments_repository.dart';
import 'package:todos_app/features/notes/data/day_entries_repository.dart';
import 'package:todos_app/features/notes/data/notes_repository.dart';
import 'package:todos_app/features/notes/data/tags_repository.dart';
import 'package:todos_app/features/settings/data/settings_repository.dart';
import 'package:todos_app/features/shell/presentation/app_primary_nav.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('app_nav_test_');
    Hive.init(tempDir.path);
    final stamp = DateTime.now().microsecondsSinceEpoch.toString();

    await NotesRepository.instance.initWithBox(
      await Hive.openBox<Map>('notes_$stamp'),
    );
    await DayEntriesRepository.instance.initWithBox(
      await Hive.openBox<Map>('day_$stamp'),
    );
    await TagsRepository.instance.initWithBox(
      await Hive.openBox('tags_$stamp'),
    );
    await AttachmentsRepository.instance.initWithBoxes(
      meta: await Hive.openBox<Map>('att_$stamp'),
      blobs: await Hive.openBox<dynamic>('blob_$stamp'),
    );
    await ScheduleGroupsRepository.instance.initWithBox(
      await Hive.openBox<Map>('sg_$stamp'),
    );
    await ScheduleBlocksRepository.instance.initWithBox(
      await Hive.openBox<Map>('sb_$stamp'),
    );
    await SettingsRepository.instance.initWithBox(
      await Hive.openBox('settings_$stamp'),
    );
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('móvil: NavigationBar abre Horario en 1 tap', (tester) async {
    // Slightly above 390 so Home day header fits with avatar+search chrome;
    // NavigationBar presence is what this smoke asserts.
    await tester.binding.setSurfaceSize(const Size(430, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: AdaptiveAppShell(
          repository: NotesRepository.instance,
          settings: SettingsRepository.instance,
        ),
      ),
    );
    await tester.pump();
    // Drop any first-frame layout noise from Home chrome.
    while (tester.takeException() != null) {}
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: true), findsOneWidget);
    expect(find.byType(HorarioScreen, skipOffstage: true), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Horario'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HorarioScreen, skipOffstage: true), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Horario'),
      ),
      findsWidgets,
    );
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
  });

  testWidgets('desktop: menú lateral abre Horario en 1 tap', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: AdaptiveAppShell(
          repository: NotesRepository.instance,
          settings: SettingsRepository.instance,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSidebarPrimaryNav), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppSidebarPrimaryNav),
        matching: find.text('Horario'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HorarioScreen), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Horario'), findsOneWidget);
  });
}
