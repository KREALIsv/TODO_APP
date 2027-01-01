import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:todos_app/features/notes/data/attachments_repository.dart';
import 'package:todos_app/features/notes/data/day_entries_repository.dart';
import 'package:todos_app/features/notes/data/notes_repository.dart';
import 'package:todos_app/features/notes/data/tags_repository.dart';
import 'package:todos_app/features/notes/data/task_reminders_service.dart';
import 'package:todos_app/features/notes/domain/note_item.dart';
import 'package:todos_app/features/notes/presentation/note_editor_screen.dart';

void main() {
  late Directory tempDir;
  late NotesRepository notes;
  late TagsRepository tags;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TaskRemindersService.enabled = false;
    tempDir = await Directory.systemTemp.createTemp('note_editor_kb_');
    Hive.init(tempDir.path);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    notes = NotesRepository.instance;
    tags = TagsRepository.instance;
    final dayEntries = DayEntriesRepository.instance;
    await dayEntries.initWithBox(await Hive.openBox<Map>('day_$stamp'));
    await notes.initWithBox(await Hive.openBox<Map>('notes_$stamp'));
    await tags.initWithBox(await Hive.openBox<dynamic>('tags_$stamp'));
    final attachments = AttachmentsRepository.instance;
    await attachments.initWithBoxes(
      meta: await Hive.openBox<Map>('att_meta_$stamp'),
      blobs: await Hive.openBox<dynamic>('att_blob_$stamp'),
    );
    notes.dayEntriesForTests = dayEntries;
    notes.attachmentsForTests = attachments;
    await notes.clear();
    await dayEntries.clear();
    await attachments.clear();
    await tags.clear();
  });

  tearDownAll(() {
    TaskRemindersService.enabled = true;
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('shows bottom Guardar when keyboard insets are present', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          viewInsets: EdgeInsets.only(bottom: 320),
        ),
        child: MaterialApp(
          home: NoteEditorScreen(
            initialType: NoteType.task,
            repository: notes,
            tagsRepository: tags,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.widgetWithText(FilledButton, 'Guardar'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Guardar'), findsOneWidget);

    // Dispose editor and flush deferred attachment cleanup timers.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('hides bottom Guardar when keyboard is closed', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: MaterialApp(
          home: NoteEditorScreen(
            initialType: NoteType.task,
            repository: notes,
            tagsRepository: tags,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.widgetWithText(FilledButton, 'Guardar'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Guardar'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('AppBar title stays fully visible at 390 without pushing actions', (
    WidgetTester tester,
  ) async {
    const viewport = Size(390, 844);
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final existing = NoteItem(
      id: 'task-390',
      type: NoteType.task,
      title: 'Comprar pan',
      body: '',
      pinned: false,
      completed: false,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: viewport),
        child: MaterialApp(
          home: NoteEditorScreen(
            item: existing,
            repository: notes,
            tagsRepository: tags,
          ),
        ),
      ),
    );
    await tester.pump();

    final titleFinder = find.text('Editar tarea');
    final saveFinder = find.widgetWithText(TextButton, 'Guardar');
    expect(titleFinder, findsOneWidget);
    expect(saveFinder, findsOneWidget);

    final titleRect = tester.getRect(titleFinder);
    final saveRect = tester.getRect(saveFinder);
    expect(titleRect.left, greaterThanOrEqualTo(0));
    expect(titleRect.right, lessThanOrEqualTo(saveRect.left + 0.5));
    expect(saveRect.right, lessThanOrEqualTo(viewport.width + 0.5));
    expect(titleRect.width, greaterThan(40));
    // Full "Guardar" label fits (not clipped to "Guard").
    expect(find.text('Guardar'), findsOneWidget);
    expect(saveRect.width, greaterThan(56));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  });
}
