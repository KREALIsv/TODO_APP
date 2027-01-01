import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:todos_app/app/adaptive_app_shell.dart';
import 'package:todos_app/core/layout/adaptive_breakpoints.dart';
import 'package:todos_app/features/horario/data/schedule_blocks_repository.dart';
import 'package:todos_app/features/horario/data/schedule_groups_repository.dart';
import 'package:todos_app/features/horario/presentation/horario_screen.dart';
import 'package:todos_app/features/horario/presentation/widgets/horario_entry_card.dart';
import 'package:todos_app/features/home/presentation/home_screen.dart';
import 'package:todos_app/features/notes/data/attachments_repository.dart';
import 'package:todos_app/features/notes/data/day_entries_repository.dart';
import 'package:todos_app/features/notes/data/notes_repository.dart';
import 'package:todos_app/features/notes/data/tags_repository.dart';
import 'package:todos_app/features/profile/presentation/profile_panel.dart';
import 'package:todos_app/features/profile/presentation/profile_screen.dart';
import 'package:todos_app/features/settings/data/settings_repository.dart';

Future<void> _bootRepos(Directory tempDir) async {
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
}

void main() {
  late Directory tempDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('horario_nav_test_');
    await _bootRepos(tempDir);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('móvil: inicio sin barra inferior; Horario vía menú Perfil',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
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
    while (tester.takeException() != null) {}
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(HorarioEntryCard), findsNothing);

    // Existing Perfil route (not a new menu).
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          repository: NotesRepository.instance,
          settings: SettingsRepository.instance,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(HorarioEntryCard), findsNothing);

    final horarioInMenu = find.descendant(
      of: find.byType(ProfileContentRows),
      matching: find.text('Horario'),
    );
    expect(horarioInMenu, findsOneWidget);
    await tester.scrollUntilVisible(
      horarioInMenu,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(horarioInMenu);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(HorarioScreen), findsOneWidget);
  });

  testWidgets(
      'desktop: card Horario bajo calendario + entrada en menú Perfil',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: AdaptiveBreakpoints.profileSidebarWidth,
            height: 1400,
            child: ProfilePanel(
              repository: NotesRepository.instance,
              settings: SettingsRepository.instance,
              density: ProfilePanelDensity.sidebar,
              onOpenHorario: () => opened++,
              onOpenSettings: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(HorarioEntryCard), findsOneWidget);

    final menuHorario = find.descendant(
      of: find.byType(ProfileContentRows),
      matching: find.text('Horario'),
    );
    expect(menuHorario, findsOneWidget);

    await tester.tap(find.byKey(const Key('horario-entry-card')));
    await tester.pump();
    expect(opened, 1);

    await tester.scrollUntilVisible(
      menuHorario,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(menuHorario);
    await tester.pump();
    expect(opened, 2);
  });

  testWidgets('desktop shell: card visible; sin NavigationBar ni nav primaria',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1400));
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
    while (tester.takeException() != null) {}
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(HorarioEntryCard), findsOneWidget);
    expect(find.byType(ProfileContentRows), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ProfileContentRows),
        matching: find.text('Horario'),
      ),
      findsOneWidget,
    );
  });
}
